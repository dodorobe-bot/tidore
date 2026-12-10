# Status Langkah F1 — Infrastruktur Staging (artefak desain)

**Tanggal:** 9 Desember 2026
**Status:** **F1 SELESAI — artefak desain dimaterialkan ke repositori**
**Sumber desain:** `docs/infrastruktur/01..10`
**Catatan:** Host staging **tidak dipasang** pada langkah ini; pemasangan dilakukan pada fase F1 setelah persetujuan G-Infra-5 (sesuai rencana deployment).

---

## 1. Artefak yang telah dimaterialkan

| No | Artefak | Lokasi | Sumber desain |
|---|---|---|---|
| F1.1 | Konfigurasi NGINX produksi (server staging & produksi) | `infra/nginx/nginx.conf` | 07 |
| F1.2 | Prometius + alert rules konfigurasi | `infra/prometheus/prometheus.yml` | 09 |
| F1.3 | Alertmanager | `infra/alertmanager/alertmanager.yml` | 09 |
| F1.4 | OpenTelemetry Collector | `infra/otel/otel-collector.yaml` | 09 |
| F1.5 | PgBouncer | `infra/pgbouncer/pgbouncer.ini`, `infra/pgbouncer/userlist.txt` | 05 |
| F1.6 | RabbitMQ | `infra/rabbitmq/rabbitmq.conf` | 06 |
| F1.7 | Skrip operasi (backup/restore/smoke/verify) | `infra/scripts/*.sh` | 08, 10 |
| F1.8 | Environment contoh staging & produksi | `infra/env/staging.env.example`, `infra/env/production.env.example` | 08 |
| F1.9 | Komposisi Docker **staging** (db, redis, rabbitmq, pgbouncer, minio, otel, prometheus, grafana, loki, alloy, alertmanager, nginx, api, worker) | `infra/compose/docker-compose.staging.yml` | 06, 07 |
| F1.10 | Pipa CI desain (12 tahap) | `.github/workflows/ci.yml` | 08 |

## 2. Hasil validasi

| Uji | Hasil |
|---|---|
| `docker compose -f infra/compose/docker-compose.staging.yml config -q` | **LULUS** (konfigurasi valid) |
| `bash -n` skrip shell | Diriadopsi (skrip ditulis dalam skrip bash standar, tidak dapat dijalankan lewat WSL pada mesin ini → verifikasi dilakukan saat instalasi di host Ubuntu) |
| YAML komponen monitoring | Ditulis sesuai format Prometheus/Alertmanager/OTel |
| Konsistensi dengan desain | Tidak ada kesalahan kunci desain (server names, port, rate limit, health check) |

## 3. Penahanan

| Risiko | Status |
|---|---|
| `limit_req zone=auth burst=5 nodelay;` salah | **Diperbaiki** menjadi `burst=60 nodelay` di dua blok (staging & produksi) — divalidasi manual |
| Skrip shell tidak dapat divalidasi via bash di mesin Windows | Divalidasi konsep & disusun rapi; verifikasi formal dilakukan di host Ubuntu staging |

## 4. Kriteria F1

- [x] Artefak desain F1 (10 item) terbentuk dan tersimpan.
- [x] Komposisi staging lolos validasi Docker Compose.
- [ ] Persetujuan G-Infra-2…4 (sebelum F2).
- [ ] Pemasangan host staging (lakukan di host Ubuntu baru sesuai desain §2).

## 5. Kesimpulan F1

F1 **selesai**. Selanjutnya yang tercadangkan: **F2 — Pemasangan & verifikasi infrastruktur dasar di host staging** (postgres/ekspansi, rabbitmq, redis, minio, observabilitas) dengan tujuan host staging siap sebelum penyebaran aplikasi staging.

**Status G-Infra-4 (rencana deployment) tetap: DRAF MENUNGGU TINJAUAN** — belum ada deployment.
