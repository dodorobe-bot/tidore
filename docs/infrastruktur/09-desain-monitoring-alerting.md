# 09 — Desain Monitoring & Alerting

**Status:** DRAF untuk ditinjau · **Terkait:** 01 (arsitektur), 05 (DB), 08 (CI/CD)
**Prinsip:** Setiap layanan punya health check, metrik, log terstruktur, pelacakan galat, pemantauan kinerja, dan aturan peringatan.

---

## 1. Komponen

| Komponen | Peran | Retensi awal |
|---|---|---|
| OpenTelemetry Collector | Penerima OTLP dari API/Workers → Prometheus (metrik) & Loki (trace/log) | — |
| Prometheus | Scraping metrik (aplikasi + eksporir: node, postgres, redis, rabbitmq, nginx, blackbox) | 15 hari |
| Grafana | Dasbor terpusat | — |
| Loki + Alloy/Promtail | Log terstruktur (API JSON, NGINX JSON, log kontainer, log sistem) | 14 hari |
| Alertmanager | Rute, inhibit, eskalasi, notifikasi | — |
| Blackbox exporter | Pemeriksaan sintetis (HTTP, TCP, TLS) | — |

```mermaid
flowchart LR
    API[ASP.NET Core API<br/>OTLP] --> OT[OTel Collector]
    WK[Workers] --> OT
    NG[NGINX log JSON] --> AL[Alloy/Promtail]
    CT[Log kontainer] --> AL
    OS[Log sistem / auditd] --> AL
    OT --> PR[(Prometheus)]
    OT --> LK[(Loki)]
    AL --> LK
    PR -->|rule evaluation| AM[Alertmanager]
    BK[Blackbox exporter] --> PR
    EX[Eksporir: node/postgres/redis/rabbitmq/nginx] --> PR
    PR --> GF[Grafana]
    LK --> GF
    AM --> N[Notifikasi: surel/kanal on-call]
```

## 2. Metrik wajib per layanan

| Layanan | Metrik inti |
|---|---|
| API | `http_server_duration` (p50/p95/p99), `http_server_requests_total` (kode status), `process_*` (CPU/memori), galat unhandled |
| Workers | Pekerjaan berhasil/gagal, panjang outbox, umur pesan tertua |
| PostgreSQL | Koneksi (aktif/idle), `pg_stat_database` (tupel, blok), cache hit ratio, WAL, replikasi lag, ukuran basis data, kueri lambat (`pg_stat_statements`) |
| PgBouncer | Klien aktif, server aktif, pool menunggu, koneksi ditolak |
| Redis | Memori terpakai, hit/miss rasio, koneksi, operasi/detik, panjang antrean |
| RabbitMQ | Pesan masuk/keluar, antrian menunggu, DLQ, penggunaan disk/memori, konfirmasi publisher |
| NGINX | Permintaan/detik, status 4xx/5xx, waktu respons upstream, aktif koneksi |
| Object storage | Kapasitas terpakai, galat operasi |
| Host | CPU, memori, disk (isi% & iowait), jaringan, suhu bila tersedia |

## 3. Log terstruktur

1. Aplikasi: JSON — `timestamp`, `level`, `message`, `traceId`, `userId`, `module`, `event`.
2. NGINX: JSON (dokumen 07 §2).
3. Kontainer: driver JSON dengan rotasi (mis. 100 MB × 5).
4. Sistem: `journald` + `auditd` → Loki.
5. Setiap baris log wajib punya waktu, tingkat, dan konteks; galat wajib menyertakan `traceId` agar dapat ditelusuri.

## 4. Dasbor Grafana (wajib)

| No | Dasbor | Isi utama |
|---|---|---|
| D-01 | Ringkasan layanan | Kesehatan, versi, uptime, SLO ketersediaan |
| D-02 | API & trafik | Permintaan/detik, p95/p99, distribusi status, endpoint teratas |
| D-03 | Basis data & PgBouncer | Koneksi, cache hit, kueri lambat, replikasi, ukuran, WAL |
| D-04 | Cache (Redis) | Memori, hit ratio, kunci terhapus, rate limit aktif |
| D-05 | Antrean (RabbitMQ) | Kedalaman, umur pesan, DLQ, retry |
| D-06 | Penyimpanan objek | Kapasitas, pertumbuhan, galat |
| D-07 | Log & galat | Lonjakan error, trace galat, permintaan 5xx |
| D-08 | Keamanan | Percobaan masuk gagal, 429, permintaan diblokir, SSH gagal |
| D-09 | Cadangan & pemulihan | Jadwal pgBackRest, status verifikasi, usia salinan off-site, hasil uji restore |
| D-10 | CI/CD | Hasil build, pemindaian Trivy, deploy, rollback |

## 5. Aturan peringatan (ambang konkret)

### 5.1 Kritis (respons ≤ 15 menit)
```yaml
- alert: ApiGalatTinggi
  expr: sum(rate(http_server_requests_total{status=~"5.."}[5m])) / sum(rate(http_server_requests_total[5m])) > 0.01
  for: 5m
  labels: {severity: kritis}
  annotations:
    summary: "Tingkat galat 5xx API > 1% selama 5 menit"
- alert: CadanganGagal
  expr: pgbackrest_backup_last_status == 0
  for: 15m
  labels: {severity: kritis}
- alert: ArsipWalGagal
  expr: pg_stat_archiver.failed_count > 0
  labels: {severity: kritis}
- alert: DiskHampirPenuh
  expr: (node_filesystem_avail_bytes / node_filesystem_size_bytes) < 0.08
  for: 10m
  labels: {severity: kritis}
- alert: ReplikasiTerhenti
  expr: pg_replication_lag_seconds > 60
  for: 5m
  labels: {severity: kritis}
```

### 5.2 Tinggi (respons ≤ 1 jam)
```yaml
- alert: LatensiTinggi
  expr: histogram_quantile(0.95, sum(rate(http_server_duration_bucket[5m])) by (le)) > 0.5
  for: 10m
  labels: {severity: tinggi}
- alert: KoneksiDbHampirPenuh
  expr: pg_stat_database_numbackends / pg_settings_max_connections > 0.8
  for: 10m
- alert: RedisMemoriTinggi
  expr: redis_memory_used_bytes / redis_memory_max_bytes > 0.8
  for: 10m
- alert: AntreanMenumpuk
  expr: rabbitmq_queue_messages > 5000
  for: 10m
- alert: DlqTidakKosong
  expr: rabbitmq_queue_messages{name=~".*dlq"} > 0
  for: 30m
- alert: SertifikatHampirKedaluwarsa
  expr: (cert_expiry_timestamp_seconds - time()) < 14*24*3600
- alert: UjiRestoreTerlewat
  expr: days_since(terakhir_uji_restore) > 7
```

### 5.3 Sedang (respons ≤ 24 jam)
```yaml
- alert: GagalPembaruanIpCloudflare
- alert: PindaiTrivyTemuanHigh
- alert: KueriLambatMeningkat
- alert: LogMenumpuk (ukuran partisi Loki > 85%)
```

> Ekspresi di atas disesuaikan dengan nama metrik sebenarnya saat implementasi; setiap aturan **diuji** dengan menyuntikkan kondisi uji (mis. menghentikan WAL archiving) dan buktinya disimpan.

## 6. SLO & sintetis

| SLO | Target | Pemeriksaan |
|---|---|---|
| Ketersediaan | 99,5% bulanan | Blackbox: `GET /healthz` tiap 30 detik dari 2 titik |
| Latensi baca | p95 ≤ 500 ms | Metrik API |
| Alur inti | Berhasil tiap 5 menit | Sintetis: masuk (uji) + baca harga + buat catatan uji |
| Kepercayaan data | 0 temuan kritis integritas terbuka > 7 hari | Ekspor temuan integritas aplikasi → Prometheus |

## 7. Rute notifikasi (Alertmanager)

| Tingkat | Kanal | Waktu |
|---|---|---|
| Kritis | Kanal on-call (SMS/telepon/chat) + surel | 24/7 |
| Tinggi | Surel + chat kerja | Jam kerja |
| Sedang | Surel | Jam kerja |
| Redam (inhibit) | Kegagalan jaringan mematikan alert turunannya agar tidak berisik | Otomatis |

Setiap alert memuat: apa yang terjadi, dampak, tindakan pertama, dan tautan ke dasbor.

## 8. Pengujian monitoring (bukti — tanpa ini monitoring dianggap belum siap)

| Uji | Cara | Lulus bila |
|---|---|---|
| Alert terpicu | Hentikan salah satu layanan / penuhi disk uji | Alert terkirim dengan benar |
| Alert redam | Simulasikan kegagalan induk | Turunan tidak berulang |
| Sintetis mati | Matikan API | Sintetis gagal → alert |
| Log terlacak | Sebabkan galat dengan `traceId` | Ditemukan di Loki dengan konteks |
| Dasbor menampilkan data nyata | Periksa tiap dasbor | Tidak ada panel kosong/simulasi |
| Notifikasi diterima | Uji jalur notifikasi | Diterima pihak berwenang |

**Status:** menunggu tinjauan gerbang G-Infra-3.
