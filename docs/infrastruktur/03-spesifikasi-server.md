# 03 — Spesifikasi & Sizing Server

**Status:** DRAF untuk ditinjau · **Terkait:** 01 (arsitektur), 05 (backup), 06 (kontainer)
**Catatan keputusan:** Penyimpanan awal memakai **disk lokal** (permintaan pemilik proyek), dengan risiko & mitigasi yang ditulis eksplisit di §5.

---

## 1. Sistem operasi & dasar

| Butir | Nilai |
|---|---|
| OS | **Ubuntu Server 24.04 LTS** (HWE kernel) — dukungan hingga 2029 |
| Manajemen paket | apt resmi + penanda versi; pemutakhiran otomatis hanya `unattended-upgrades` keamanan |
| Zona waktu | `Asia/Jayapura` untuk log aplikasi; basis data UTC |
| Runtime kontainer | Docker Engine + Docker Compose plugin (bukan Docker Desktop di produksi) |
| Akun deploy | Non-root (`deploy`), sudo terbatas untuk layanan tertentu |

## 2. Topologi host tahap 1 (2 server)

| Host | Peran | IP | Spesifikasi |
|---|---|---|---|
| `srv-edge` | NGINX + statis React + (opsional) OTel/Grafana di awal | 10.10.1.10 | 4 vCPU, 8 GB RAM, 100 GB NVMe (sistem) + 200 GB NVMe (log & statis), 1 Gbps |
| `srv-data` | PostgreSQL PRIMARY + PgBouncer + Redis + RabbitMQ + object storage + pgBackRest | 10.10.3.10 | 8 vCPU, 32 GB RAM, 500 GB NVMe (data) + 1 TB NVMe (cadangan lokal), 1 Gbps |

> Pemisahan peran pada **satu host data** dipilih untuk biaya awal; konsekuensi: kegagalan host data = kegagalan total layanan data → RTO ≤ 4 jam dengan cadangan off-site. Pemisahan host (tahap 3) diperlukan sebelum klaim HA.

## 3. Topologi host tahap 3+ (setelah uji tahap 1–2 lulus)

| Host | Peran | Spesifikasi |
|---|---|---|
| `srv-edge-1`, `srv-edge-2` | NGINX ganda (di belakang Cloudflare) | 4 vCPU / 8 GB / 300 GB |
| `srv-app-1`, `srv-app-2` | API + Workers + RabbitMQ | 8 vCPU / 16 GB / 300 GB |
| `srv-db-1` (primary), `srv-db-2` (standby) | PostgreSQL + PgBouncer | 8–16 vCPU / 32–64 GB / 1–2 TB NVMe |
| `srv-obs` | Prometheus/Grafana/Loki/Alertmanager/OTel | 4 vCPU / 16 GB / 1 TB |

## 4. Dasar perhitungan sizing

### 4.1 Basis data (PostgreSQL + PostGIS)
| Faktor | Asumsi tahap 1 | Perhitungan |
|---|---|---|
| Koneksi aplikasi | 2 instance API × 20 + 10 workers = 50 | Pool PgBouncer `default_pool_size` = 25 per database/user → aman < 100 koneksi server |
| Shared buffers | 25% RAM | 32 GB → `shared_buffers = 8 GB` |
| Work memory | 64 MB | `work_mem = 64MB` (hati-hati dengan kueri paralel) |
| WAL | 2 GB/hari perkiraan | `wal_keep_size` + arsip ke pgBackRest |
| Pertumbuhan | ±15 GB/tahun data + 60 GB/tahun berkas (di storage) | Audit ukuran tiap kuartal |

### 4.2 Redis
| Faktor | Nilai |
|---|---|
| Peran | Cache baca (TTL 30–300 dtk), rate limit, antrean ringan |
| Perkiraan memori | 1–2 GB cukup tahap 1; `maxmemory = 4GB`, `maxmemory-policy = allkeys-lru` untuk cache **terpisah** dari rate limit (rate limit memakai namespace `rl:*` dengan `volatile-ttl`/dipisah instance bila perlu) |
| Ketahanan | RDB + AOF ringan; **kegagalan Redis tidak menghilangkan data transaksi** (aturan aplikasi) |

### 4.3 RabbitMQ
| Faktor | Nilai |
|---|---|
| Perkiraan antrean | < 10.000 pesan/jam tahap 1 → 1 node 2 vCPU / 4 GB |
| Disk | 20 GB (data + log) |
| HA tahap 3 | Klastr 3 node, quorum queue untuk antrean kritis |

### 4.4 Object storage (disk lokal)
| Faktor | Nilai |
|---|---|
| Pertumbuhan | foto produk/destinasi ± 300 KB, bukti ± 1 MB, video ± 30 MB |
| Perkiraan | 50 GB bulan pertama, +100 GB/tahun |
| Disk | 1 TB terpisah (mount khusus `/var/lib/tidorehub-storage`) |
| Versi & enkripsi | Aktif; enkripsi at-rest (LUKS bila tersedia, minimal enkripsi aplikasi untuk data sensitif) |

### 4.5 Log & observabilitas
| Faktor | Nilai |
|---|---|
| Log | ± 50 GB/bulan (retensi 14 hari di Loki) |
| Metrik | ± 2 GB/bulan (retensi 15 hari Prometheus) |
| Disk | 300 GB khusus di `srv-obs`/`srv-edge` |

## 5. Keputusan disk lokal — risiko & mitigasi

| Risiko | Dampak | Mitigasi (wajib) |
|---|---|---|
| Kehilangan host = kehilangan data | Pelanggaran RPO | (1) pgBackRest WAL diarsipkan **segera** ke disk lokal **dan** disalin off-site ≤ 15 menit; (2) object storage disalin harian off-site; (3) uji restore mingguan |
| Disk penuh | Layanan berhenti | Alert < 85% & < 92%; rotasi log otomatis; kuota per kontainer |
| Kegagalan disk | Data tidak terbaca | SMART monitoring + alert; RAID1 opsional untuk volume sistem; cadangan off-site sebagai sumber pemulihan |
| Tahan lama rendah | Bit rot | `pgBackRest verify` + uji restore berkala (membuktikan keterbacaan) |

**Persetujuan risiko:** penggunaan disk lokal hanya sah **bersama** mitigasi di atas; tanpa salinan off-site teruji, penyimpanan lokal tidak boleh menyimpan satu-satunya salinan.

## 6. Kebutuhan jaringan & daya (indikatif)

| Butir | Nilai |
|---|---|
| Bandwidth | 100 Mbps–1 Gbps; Cloudflare menyerap trafik publik (penghematan bandwidth) |
| Latensi antar host | < 1 ms dalam satu zona |
| Daya/UPS | UPS untuk `srv-edge` & `srv-data` (hindari kegagalan tidak terencana) |

## 7. Pemicu peningkatan (skalabilitas)

| Pemicu | Tindakan |
|---|---|
| CPU API > 70% selama jam sibuk 7 hari | Tambah instance API (tahap 2) |
| Koneksi PgBouncer > 80% pool | Naikkan pool / pisahkan pool per peran |
| Disk data > 75% | Kompresi/VACUUM, perluas disk, audit pertumbuhan |
| Memori Redis > 80% | Naikkan `maxmemory` atau pisahkan namespace |
| Panjang antrean RabbitMQ > 5.000 | Tambah konsumen / investigasi kemacetan |
| p95 API > 500 ms terus-meneres | Profiling kueri (pg_stat_statements), optimasi indeks |

## 8. Daftar periksa pra-pemasangan (tahap 1)

- [ ] Ubuntu 24.04 LTS terpasang, patch keamanan terbaru
- [ ] Waktu sinkron (chrony/NTP)
- [ ] Disk dipartisi sesuai §2 (volume data terpisah dari sistem)
- [ ] Akun `deploy` non-root + SSH key-only + fail2ban aktif
- [ ] UFW aktif sesuai matriks `02-topologi-jaringan.md` §5
- [ ] Docker Engine terpasang (bukan Docker Desktop)
- [ ] Monitoring host (node_exporter) & agent log terpasang
- [ ] Konfigurasi dicatat sebagai kode (repositori) — dapat direproduksi

**Status:** menunggu tinjauan gerbang G-Infra-1.
