# 06 — Arsitektur Kontainer, Antrean & Penyimpanan Objek

**Status:** DRAF untuk ditinjau · **Terkait:** 01 (arsitektur), 04 (keamanan), 08 (CI/CD)
**Aturan:** Konfigurasi produksi terpisah dari pengembangan (Docker Desktop). Container restart **bukan** HA.

---

## 1. Kebijakan gambar (image)

| Aturan | Rincian |
|---|---|
| Basis | `mcr.microsoft.com/dotnet/aspnet:10.0` (runtime), `node:22-alpine` (build web) — dipin **digest** |
| Multi-stage build | Tahap build → tahap runtime tipis; tanpa SDK di produksi |
| Non-root | `USER app` (UID 10001) di setiap gambar |
| Versi | Tag = commit SHA (CI) + tag rilis stabil; tanpa `latest` di produksi |
| Pemindaian | Trivy image scan wajib lulus (0 CRITICAL/HIGH) sebelum lolos |
| SBOM | Dihasilkan per rilis, disimpan sebagai artefak |
| Registry | GitHub Container Registry (GHCR), akses terbatas |

## 2. Struktur berkas

```
infra/
├── compose/
│   ├── docker-compose.edge.yml       # host edge: NGINX + statis
│   ├── docker-compose.app.yml        # host aplikasi: API + Workers + RabbitMQ
│   ├── docker-compose.data.yml       # host data: PG + PgBouncer + Redis + storage + pgBackRest
│   └── docker-compose.obs.yml        # host observabilitas
├── nginx/nginx.conf                  # (lihat dokumen 07)
├── prometheus/prometheus.yml         # (lihat dokumen 09)
├── alertmanager/alertmanager.yml
├── otel/otel-collector.yaml
├── pgbouncer/pgbouncer.ini
├── rabbitmq/rabbitmq.conf
└── scripts/                          # skrip operasional terdokumentasi & teruji
```

Setiap berkas berada di repositori (kode), diubah lewat PR, dan **dapat direproduksi** di host baru tanpa langkah manual tersembunyi.

## 3. Redis — peran & aturan

| Peran | Detail |
|---|---|
| Cache baca | Kunci: `produk:*`, `destinasi:*`, `harga:*`, `dashboard:*`; TTL 30–300 detik |
| Invalidasi | Pola tulis → hapus kunci terkait (pada saat menulis) |
| Rate limiting | Namespace `rl:*` dengan hitungan + kedaluwarsa |
| Antrean ringan | Hanya untuk tugas non-kritis (mis. penghapusan cache) |

Konfigurasi:
```ini
maxmemory 4gb
maxmemory-policy allkeys-lru
appendonly yes
requirepass <dari manajemen rahasia>
rename-command FLUSHDB ""        # larang perintah berbahaya
```
**Aturan keras:** Redis tidak pernah menjadi sumber data transaksi. Kehilangan Redis hanya menurunkan kinerja, bukan data. Kunci yang hilang dibangun ulang dari PostgreSQL.

## 4. RabbitMQ — antrean & integritas peristiwa

### 4.1 Konfigurasi dasar
```ini
# rabbitmq.conf
listeners.tcp.default = 5672
vm_memory_high_watermark = 0.6
disk_free_limit.absolute = 5GB
management.tcp.port = 15672        # hanya segmen manajemen
```

### 4.2 Jaminan pesan

| Kebijakan | Implementasi |
|---|---|
| Durable queue | `durable=true` pada semua antrean & exchange; pesan `delivery_mode=2` |
| Publisher confirms | API menunggu `confirm` sebelum menyatakan pesan terkirim |
| Message acknowledgement | Konsumen ack setelah proses selesai; `nack` + requeue terbatas |
| Retry policy | Percobaan ulang terbatas (5×) dengan backoff; lewat ke DLQ setelahnya |
| Dead-letter queue | `*.dlq` dengan alasan; ditinjau harian oleh admin |
| Idempotent consumer | Konsumen memeriksa `messageId` yang sudah diproses (tabel pemrosesan) sebelum bertindak |
| Monitoring | `rabbitmq_exporter` → Grafana; alert kedalaman antrean & DLQ |

### 4.3 Outbox pattern (integritas event)

```mermaid
sequenceDiagram
    participant A as API
    participant DB as PostgreSQL (outbox)
    participant W as Pekerja Outbox
    participant Q as RabbitMQ
    A->>DB: BEGIN
    A->>DB: Tulis data bisnis
    A->>DB: Tulis baris outbox (topik + payload)
    A->>DB: COMMIT
    W->>DB: Ambil outbox belum diproses (FOR UPDATE SKIP LOCKED)
    W->>Q: Terbitkan + tandai diproses (retry bila gagal)
    Q-->>W: Publisher confirm
```
- Baris outbox ditulis **dalam transaksi yang sama** dengan data bisnis → tidak ada peristiwa hilang.
- Pekerja memakai `FOR UPDATE SKIP LOCKED` agar aman untuk beberapa pekerja.
- Peristiwa dobel dicegah dengan `messageId` unik + konsumen idempoten.
- Kegagalan bertahan → retry → DLQ + alert (tidak hilang diam-diam).

## 5. Penyimpanan objek (foto, dokumen, bukti, video, arsip)

| Kebutuhan | Implementasi |
|---|---|
| Foto, dokumen, bukti, video, arsip | Bucket terpisah per jenis (`tidorehub-foto`, `-dokumen`, `-bukti`, `-video`, `-arsip`) |
| Versioning | Aktif pada bucket bukti & arsip (perubahan tercatat) |
| Enkripsi | At-rest (disk/LUKS + enkripsi aplikasi untuk data sensitif); TLS saat transit |
| Kontrol akses | Bucket privat; akses lewat **presigned URL** berjangka; kunci akses terpisah per peran |
| Backup terpisah | Salinan harian ke target off-site berbeda dari cadangan basis data |
| Bukan BLOB DB | Ukuran > 1 MB wajib ke object storage; basis data hanya menyimpan `storage_key` + hash |

**Catatan produksi:** gambar resmi vendor storage harus tersedia di registry perusahaan (mirror internal) — registry Docker Hub pada lingkungan pengembangan memblokir gambar tertentu (catatan Sprint 1). Kebijakan: sediakan mirror internal sebelum produksi.

## 6. Kebijakan kontainer

| Butir | Aturan |
|---|---|
| Restart | `restart: unless-stopped` untuk ketahanan sepele — **bukan** pengganti HA |
| Batas sumber | `deploy.resources.limits` (CPU/memori) pada semua layanan |
| Healthcheck | Wajib tiap layanan; endpoint sehat harus memeriksa ketergantungan nyata (DB, Redis) |
| Jaringan | Jaringan terpisah: `edge`, `app`, `data`, `obs` (tidak semua di satu jaringan default) |
| Rahasia | Lewat file env mode 600 / Docker secrets — bukan di `docker-compose.yml` |
| Log | Driver JSON, rotasi (ukuran/maks), dikumpulkan ke Loki |
| Pembaruan | Melalui CI/CD (tag baru + deploy terkontrol), bukan `docker pull` manual di produksi |

## 7. Pengujian kontainer

| Uji | Bukti |
|---|---|
| Kontainer mati → hidup sendiri | Log docker (bukan bukti HA — hanya ketahanan sepele) |
| Batas memori memicu restart terkendali | Log OOM + alert |
| Healthcheck gagal → layanan ditandai sakit | Catatan status + alert |
| Pembaruan mundur (rollback) ke tag sebelumnya | Log deploy CI |
| Pemindaian gambar lulus | Laporan Trivy |

**Status:** menunggu tinjauan gerbang G-Infra-2.
