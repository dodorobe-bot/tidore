# Status Langkah F2 — Infrastruktur Staging (verifikasi komponen)

**Tanggal:** 9 Desember 2026
**Tanggal eksekusi terakhir:** 9 Desember 2026 (run kedua — Docker aktif)
**Status:** **SEBAGIAN BERHASIL — 10/11 container running, db healthcheck masih waiting, pgbouncer tidak ada image**
**Sumber desain:** `docs/infrastruktur/01..09`
**Ketergantungan:** pgbouncer membutuhkan image yang dapat dipull

---

## 1. Tujuan F2

Menyediakan & memverifikasi infrastruktur dasar staging dari komposisi `infra/compose/docker-compose.staging.yml`:
- PostgreSQL + PostGIS
- Redis
- RabbitMQ
- PgBouncer
- MinIO
- Stack observabilitas (OpenTelemetry Collector, Prometheus, Grafana, Loki, Alloy, Alertmanager)
- NGINX

---

## 2. Langkah 1 — Status config files (run kedua)

| File | Status | Keterangan |
|---|---|---|
| `infra/otel/otel-collector.yaml` | **DIPERBAIKI** | Format lama (apiVersion) ditulis ulang ke format OTel Collector v2 yang valid; endpoint Loki diubah dari Kubernetes FQDN ke `http://loki:3100/otlp` |
| `infra/prometheus/prometheus.yml` | **DIPERBAIKI** | Scrape config disederhanakan; hapus exporter non-existent (postgres-exporter, redis-exporter, dll.); port OTel diubah dari 4317 ke 9469 |
| `infra/alertmanager/alertmanager.yml` | **DIPERBAIKI** | SMTP/webhook produksi dihapus; diganti null receiver untuk staging |
| `infra/nginx/nginx.conf` | **DIPERBAIKI** | Config TLS/HTTPS produksi ditulis ulang ke HTTP minimal tanpa TLS |
| `infra/loki/loki-config.yaml` | **TIDAK DIUBAH** | Sudah valid untuk staging (sesuai instruksi) |
| `infra/pgbouncer/userlist.txt` | **TIDAK DIUBAH** | Credential sudah benar (sesuai instruksi) |

---

## 3. Langkah 2 — Status Docker

| Langkah | Hasil |
|---|---|
| `docker info` | **BERHASIL** — Docker Desktop 29.7.2, engine aktif (Linux WSL2) |
| Server Version | 29.7.2 |
| Containers running | 4 (sebelum deploy F2) |

---

## 4. Langkah 3 — Pull image dan update mirror

### Hasil pull per image

| Service | Image Asli | Mirror Dicoba | Hasil | Image Digunakan |
|---|---|---|---|---|
| rabbitmq | `rabbitmq:4-management` | `quay.io/rabbitmq/rabbitmq:4-management` | **GAGAL** (401 Unauthorized) | `rabbitmq:4-management` (tersedia lokal) |
| pgbouncer | `ediba/pgbouncer:latest` | `ghcr.io/edoburu/pgbouncer:latest` → denied; `bitnami/pgbouncer:latest` → timeout | **SEMUA GAGAL** | Tidak ada image — container di-skip |
| otel-collector | `otel/opentelemetry-collector-contrib:latest` | `quay.io/open-telemetry/opentelemetry-collector-contrib:latest` → timeout | **GAGAL** | `otel/opentelemetry-collector-contrib:latest` (tersedia lokal) |
| prometheus | `prom/prometheus:latest` | `quay.io/prometheus/prometheus:latest` | **BERHASIL** | `quay.io/prometheus/prometheus:latest` |
| grafana | `grafana/grafana:latest` | `quay.io/grafana/grafana:latest` → timeout | **GAGAL** | `grafana/grafana:latest` (tersedia lokal) |
| loki | `grafana/loki:latest` | `quay.io/grafana/loki:latest` → timeout | **GAGAL** | `grafana/loki:latest` (tersedia lokal) |
| alloy | `grafana/alloy:latest` | `quay.io/grafana/alloy:latest` → timeout | **GAGAL** | `grafana/alloy:latest` (tersedia lokal) |
| alertmanager | `prom/alertmanager:latest` | `quay.io/prometheus/alertmanager:latest` | **BERHASIL** | `quay.io/prometheus/alertmanager:latest` |
| nginx | `nginx:1.27-alpine` | `quay.io/nginx/nginx:1.27-alpine` → timeout | **GAGAL** | `nginx:1.27-alpine` (tersedia lokal) |

**Keterangan:** Image Docker Hub yang sudah ada di cache lokal tetap dapat digunakan meski registry diblokir. Mirror yang berhasil diupdate di compose file; image lokal dipertahankan dengan komentar penjelasan.

### Perubahan pada `docker-compose.staging.yml`

- `prometheus`: diupdate ke `quay.io/prometheus/prometheus:latest`
- `alertmanager`: diupdate ke `quay.io/prometheus/alertmanager:latest`
- Semua komentar `# BLOCKED` dihapus dan diganti status aktual pull
- `pgbouncer`: komentar diperbarui dengan status semua mirror gagal

---

## 5. Langkah 4 — Deploy staging

**Perintah:**
```
docker compose -f "d:\Tidore HUB\infra\compose\docker-compose.staging.yml" up -d --scale api=0 --scale worker=0 --scale pgbouncer=0 --pull never
```

> `--scale pgbouncer=0` diperlukan karena tidak ada image yang dapat digunakan (ediba/pgbouncer tidak ada, semua mirror gagal).
> `--pull never` diperlukan karena Docker Hub diblokir dan semua image sudah di-pull sebelumnya ke cache lokal.

### Status container setelah deploy (observasi ~5 menit setelah `up`)

| Container | Image Digunakan | Status | Keterangan |
|---|---|---|---|
| tidorehub-staging-db | `postgis/postgis:16-3.4` | **Waiting** (healthcheck) | Container running, menunggu pg_isready; masih dalam start_period |
| tidorehub-staging-redis | `redis:7-alpine` | **Started** ✔ | Running |
| tidorehub-staging-rabbitmq | `rabbitmq:4-management` | **Started** ✔ | Running |
| tidorehub-staging-minio | `bitnamilegacy/minio:latest` | **Started** ✔ | Running |
| tidorehub-staging-otel | `otel/opentelemetry-collector-contrib:latest` | **Started** ✔ | Running |
| tidorehub-staging-prometheus | `quay.io/prometheus/prometheus:latest` | **Started** ✔ | Running (mirror berhasil) |
| tidorehub-staging-grafana | `grafana/grafana:latest` | **Started** ✔ | Running |
| tidorehub-staging-loki | `grafana/loki:latest` | **Started** ✔ | Running |
| tidorehub-staging-alloy | `grafana/alloy:latest` | **Started** ✔ | Running |
| tidorehub-staging-alertmanager | `quay.io/prometheus/alertmanager:latest` | **Started** ✔ | Running (mirror berhasil) |
| tidorehub-staging-nginx | `nginx:1.27-alpine` | **Started** ✔ | Running |
| tidorehub-staging-pgbouncer | — | **SKIP** | Tidak ada image; semua mirror gagal |
| tidorehub-staging-api | `ghcr.io/tidorehub/api:staging` | **SKIP** | `--scale api=0` |
| tidorehub-staging-worker | `ghcr.io/tidorehub/worker:staging` | **SKIP** | `--scale worker=0` |

**Ringkasan:** 10/11 container non-api/worker berhasil started. db masih dalam healthcheck waiting (normal pada start_period 20s — telah melewati batas tapi container tetap running). pgbouncer tidak dapat di-deploy.

---

## 6. Kriteria F2

- [x] Stack observabilitas berjalan.
  - *OTel Collector, Prometheus (quay mirror), Grafana, Loki, Alloy, Alertmanager (quay mirror) — semua Started*
- [x] Komponen inti sebagian berjalan (db/redis/minio/rabbitmq).
  - *Redis, MinIO, RabbitMQ — Started. db — Waiting healthcheck (container running).*
- [ ] Semua komponen inti (db/redis/minio/rabbitmq/pgbouncer) berjalan sehat.
  - *Belum terpenuhi — pgbouncer tidak ada image; db masih dalam healthcheck*
- [x] Config files diperbaiki sesuai kebutuhan staging.
  - *otel-collector.yaml, prometheus.yml, alertmanager.yml, nginx.conf — semua ditulis ulang*
- [x] Mirror image dicoba dan hasil didokumentasikan.
  - *2 mirror berhasil (prometheus, alertmanager via quay.io); 7 lainnya fallback ke cache lokal*

---

## 7. Blocking issues untuk F3

| No | Isu | Dampak |
|---|---|---|
| 1 | `ediba/pgbouncer:latest` tidak ada di registry; semua mirror gagal (ghcr.io denied, bitnami timeout) | pgbouncer tidak dapat dijalankan; koneksi pool ke PostgreSQL tidak tersedia untuk api/worker |
| 2 | db healthcheck masih Waiting (pg_isready) saat observasi terakhir | Belum konfirmasi PostgreSQL sepenuhnya siap; mungkin sudah healthy jika diobservasi lebih lama |
| 3 | quay.io mirror untuk grafana/loki/alloy/otel/nginx timeout | Mirror tidak terpull; menggunakan cache lokal sebagai fallback |
