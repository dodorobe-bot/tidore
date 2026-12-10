# 02 — Topologi Jaringan

**Status:** DRAF untuk ditinjau · **Terkait:** 01 (arsitektur), 04 (keamanan), 07 (NGINX)
**Aturan inti:** Internet hanya melihat Cloudflare dan (sementara) NGINX. Port internal aplikasi tidak pernah terbuka ke internet.

---

## 1. Segmentasi

```mermaid
flowchart LR
    subgraph Publik
        CF[Cloudflare Edge<br/>443/UDP+TCP terbuka]
    end
    subgraph Edge["Segmen Edge 10.10.1.0/24"]
        NG[NGINX<br/>enp1s0: publik + 10.10.1.10]
        WEB[arset statis React<br/>127.0.0.1:8080]
    end
    subgraph Aplikasi["Segmen Aplikasi 10.10.2.0/24"]
        API[API #1 10.10.2.11]
        API2[API #2 10.10.2.12]
        WK[Workers 10.10.2.13]
        RMQ[RabbitMQ 10.10.2.14]
        PB[PgBouncer 10.10.2.21]
    end
    subgraph Data["Segmen Data 10.10.3.0/24"]
        PG1[PG primary 10.10.3.11]
        PG2[PG standby 10.10.3.12]
        RD[Redis 10.10.3.13]
        OSS[Object storage 10.10.3.14]
    end
    subgraph Observ["Segmen Observabilitas & Manajemen 10.10.4.0/24"]
        OBS[Prometheus/Grafana/Loki/Alertmanager]
        MGMT[Pos kerja admin: hanya SSH key]
    end
    subgraph Offsite["Off-site (penyedia lain / objek jarak jauh)"]
        BAK[Salinan cadangan terenkripsi]
    end

    CF -->|Hanya IP Cloudflare| NG
    NG --> API
    NG --> API2
    API --> PB --> PG1
    API2 --> PB
    WK --> PB
    API --> RD
    API --> RMQ
    WK --> RMQ
    WK --> OSS
    PG1 -->|replication 10.10.3.0/24| PG2
    PG1 -->|WAL + backup| BAK
    OBS -.scrape/log.| API
    OBS -.scrape.| PG1
```

## 2. Rencana IP & alamat

| Segmen | CIDR | Isi | Dapat diakses dari |
|---|---|---|---|
| Edge | 10.10.1.0/24 | NGINX, statis | Hanya dari IP Cloudflare (port 80/443) + SSH manajemen |
| Aplikasi | 10.10.2.0/24 | API, Workers, RabbitMQ, PgBouncer | Hanya dari Edge & segmen Aplikasi |
| Data | 10.10.3.0/24 | PostgreSQL, Redis, object storage | Hanya dari segmen Aplikasi & Observabilitas |
| Manajemen | 10.10.4.0/24 | Prometheus, Grafana, Loki, pos kerja admin | Hanya dari jaringan internal/VPN |
| Off-site | — | Salinan cadangan | Keluar terenkripsi saja |

> Bila penyedia cloud memakai VPC/Security Group, aturan yang sama diterapkan sebagai **security group per segmen** (pengganti/pendamping UFW).

## 3. Matriks port & aturan lalu lintas

| Dari | Ke | Port/Protokol | Alasan |
|---|---|---|---|
| Internet | Cloudflare | 443, 80 | Wajib; 80 hanya pengalihan HTTPS |
| Cloudflare | NGINX | 443 (TCP) | **Hanya** blok IP Cloudflare (`set_real_ip_from`) |
| NGINX | API | 5080 (HTTP internal) | Loopback/private; tidak pernah dipublikasikan |
| NGINX | Statis React | 8080 (loopback) | Artefak lokal |
| API/Workers | PgBouncer | 6432 | Koneksi aplikasi ke DB (transaction pooling) |
| PgBouncer | PostgreSQL | 5432 | Hanya dari host PgBouncer |
| PostgreSQL | PostgreSQL | 5433 (replication) | Hanya antar host data |
| API/Workers | Redis | 6379 | Segmen data, dengan sandi & tanpa akses publik |
| API/Workers | RabbitMQ | 5672 (AMQP), 15672 (manajemen, internal saja) | Manajemen hanya dari segmen manajemen |
| API/Workers | Object storage | 9000 | Internal + TLS bila lintas host |
| Semua layanan | OTel Collector | 4317/4318 (OTLP) | Segmen observabilitas |
| Prometheus/Grafana/Loki | pos kerja | 9090/3000/3100 | **Hanya** dari segmen manajemen/VPN |
| pgBackRest | repo lokal + off-site | 22/443 ke tujuan off-site | Keluar terenkripsi |
| Admin | Semua host | 22 (SSH key) | Hanya dari IP manajemen/VPN; tanpa root |

**Dilarang:** membuka 5432, 6379, 5672, 9000, 5080, 15672 ke publik; port forwarding port dinamis; SSH password.

## 4. Konfigurasi Cloudflare

| Butir | Nilai |
|---|---|
| Mode TLS | Full (strict) — sertifikat origin valid (origin certificate Cloudflare atau Let's Encrypt) |
| DNS | `A tidorehub.id → proxy ON` (CDN), `A api.tidorehub.id → proxy ON`, `A *.tidorehub.id` bila perlu |
| WAF | Aturan dasar Cloudflare + blokir negara/tidak diinginkan bila disetujui |
| DDoS | Proteksi bawaan Cloudflare (aktif pada paket standar) |
| Origin protection | **IP Cloudflare saja** yang boleh menyentuh NGINX (lihat §3) |
| HSTS | Aktif di sisi Cloudflare **dan** NGINX (setelah uji) |
| Cache | Hanya aset statis (`/static/*`, `/assets/*`); API tidak pernah di-cache |
| Rate limit | Cloudflare rate limiting sebagai lapisan pertama (mis. `/auth/masuk` 10/menit/IP) + NGINX sebagai lapis kedua |
| Bot management | Blokir permintaan tanpa User-Agent wajar; challenge halaman masuk bila perlu |
| Audit | Ubah DNS/WAF = tiket + catatan perubahan |

## 5. Aturan firewall host (UFW / nftables)

Diimplementasikan pada tiap host (`ufw` sebagai lapis dasar):

```bash
# Contoh aturan (host edge)
ufw default deny incoming
ufw default allow outgoing
ufw allow from 173.245.48.0/20 to any port 443 proto tcp   # IP Cloudflare (diperbarui dari feed resmi)
ufw allow from 173.245.48.0/20 to any port 80  proto tcp
ufw allow from 10.10.4.0/24 to any port 22 proto tcp        # pos kerja admin
ufw enable
```

```bash
# Contoh aturan (host data) — tidak ada port publik sama sekali
ufw default deny incoming
ufw allow from 10.10.2.0/24 to any port 5432,5433,6432 proto tcp
ufw allow from 10.10.2.0/24 to any port 6379 proto tcp
ufw allow from 10.10.4.0/24 to any port 22 proto tcp
ufw enable
```

Daftar IP Cloudflare diperbarui otomatis (skrip terjadwal, hasil pembaruan dicatat di log) dan menjadi bagian daftar periksa keamanan.

## 6. Aturan DNS

| Nama | Tipe | Nilai | Catatan |
|---|---|---|---|
| `tidorehub.id` | A (proxied) | IP edge | Web publik |
| `api.tidorehub.id` | A (proxied) | IP edge | API |
| `admin.tidorehub.id` | A (proxied) | IP edge | Dashboard admin |
| `_acme-challenge.*` | TXT | — | Bila memakai Let's Encrypt di NGINX |
| `staging.tidorehub.id` | A (proxied) | IP staging | Uji |

## 7. Segmentasi akses administratif

1. Akses SSH **hanya** dengan kunci, tanpa root, dari IP manajemen; port SSH dipindahkan dari 22 (bila diizinkan kebijakan) atau dibatasi allowlist.
2. Panel monitoring hanya diakses melalui VPN/allowlist IP manajemen.
3. Tidak ada alat manajemen yang menghadap publik.
4. Setiap sesi admin dicatat (auditd + log SSH → Loki).

## 8. Pengujian topologi (bukti wajib sebelum produksi)

| Uji | Cara | Lulus bila |
|---|---|---|
| Pemindaian port dari internet | nmap dari mesin eksternal | Hanya 443/80 terlihat |
| Akses langsung ke port internal | `curl`/`nc` dari publik & segmen lain | Ditolak semua |
| Kebocoran IP origin | `dig` + uji langsung ke IP | Hanya IP Cloudflare yang menjawab |
| Kebocoran SSH | `nmap -p 22` | Hanya dari IP manajemen |
| Aturan firewall | `ufw status verbose` + uji lalu lintas | Sesuai matriks §3 |

**Status:** menunggu tinjauan gerbang G-Infra-1.
