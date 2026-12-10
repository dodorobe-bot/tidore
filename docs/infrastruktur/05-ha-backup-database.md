# 05 — Desain HA Basis Data, Backup & Pemulihan Bencana

**Status:** DRAF untuk ditinjau · **Terkait:** 03 (sizing), 04 (backup aman), 01 (arsitektur)
**Target:** RPO ≤ 15 menit · RTO ≤ 4 jam · Backup harian · WAL archiving · PITR · verifikasi backup · simulasi DR.

---

## 1. Komponen

| Komponen | Peran |
|---|---|
| PostgreSQL 16 + PostGIS | Sumber kebenaran tunggal seluruh modul |
| PgBouncer | Pooling koneksi (transaction pooling) — aplikasi tidak pernah koneksi langsung |
| Streaming replication | Primary → standby (tahap 3; tahap 1 hanya primary + cadangan) |
| pgBackRest | Full, diferensial, arsip WAL, PITR, verifikasi, enkripsi |
| Pekerja terjadwal | Pemeriksaan cadangan → dicatat ke `system.backup_record` & `system.recovery_test` |

## 2. Pengelolaan koneksi (PgBouncer)

```ini
; /etc/pgbouncer/pgbouncer.ini (ringkas)
[databases]
tidorehub = host=127.0.0.1 port=5432 dbname=tidorehub

[pgbouncer]
pool_mode = transaction
default_pool_size = 25
max_client_conn = 500
max_db_connections = 100
reserve_pool_size = 5
server_tls_sslmode = prefer
auth_file = /etc/pgbouncer/userlist.txt
```

Aturan:
1. Aplikasi memakai `Host=PgBouncer;Port=6432` — koneksi langsung ke 5432 hanya untuk sesi superuser terbatas (migrasi/DBA) dari IP manajemen.
2. `pool_mode=transaction` agar koneksi hemat; sesi panjang (`LISTEN/NOTIFY`, `SET`) dihindari atau memakai pool terpisah.
3. Metrik `pgbouncer_pools_*` dipantau; alert bila koneksi menolak (backlog).

## 3. Migrasi basis data

1. Migrasi dijalankan sebagai **langkah deploy terpisah** (job CI), bukan otomatis saat kontainer start.
2. Peran DB khusus `tidorehub_migrator` (hak terbatas) — bukan akun aplikasi.
3. Kebijakan **expand–contract**: perubahan kolom bersifat menambah dulu (mundur kompatibel), penghapusan menunggu satu rilis.
4. Sebelum migrasi di produksi: cadangan otomatis dibuat (syarat), migrasi diuji di staging dengan salinan data.
5. Gagal migrasi → batalkan (rollback skrip yang sama) + laporkan; tidak ada perbaikan manual tanpa catatan.

## 4. Optimasi indeks & kinerja kueri

| Kegiatan | Cara | Jadwal |
|---|---|---|
| Statistik kueri lambat | `pg_stat_statements` + `auto_explain` (log > 200 ms) | Aktif permanen |
| Dasbor kinerja | postgres_exporter → Grafana (WAL, koneksi, cache hit, replikasi, ukuran) | Permanen |
| Indeks tak terpakai | Audit `pg_stat_user_indexes` (idx_scan = 0) | Bulanan |
| Bloat & vakuum | Pantau dead tuples; `autovacuum` disesuaikan | Permanen |
| Analisis | `ANALYZE` otomatis; `VACUUM (ANALYZE)` bila perlu | Mingguan (terjadwal) |

## 5. HA bertahap (jujur — tanpa klaim berlebih)

### Tahap 1 (awal): primary tunggal + cadangan
- Tidak ada HA. Kegagalan host = downtime hingga pemulihan (RTO ≤ 4 jam via cadangan off-site).
- Diterima secara tertulis dengan mitigasi §6.

### Tahap 3: primary + standby streaming
```mermaid
flowchart LR
    PB[PgBouncer] --> P[(PRIMARY<br/>wal_level=replica)]
    P -->|streaming WAL| S[(STANDBY<br/>read-only)]
    P -->|archive_command| R[Repo pgBackRest lokal]
    R -->|salin ≤15 menit| O[Off-site terenkripsi]
```
- `wal_level=replica`, `synchronous_commit=on`, replikasi asinkron (sinkron opsional untuk RPO lebih ketat).
- Failover: terkontrol (skrip/pg_rerewind) atau Patroni bila tim siap; **klaim HA hanya setelah uji failover lulus** dan bukti disimpan.
- Setelah failover: standby lama di-rebuild, bukan dipakai apa adanya.

## 6. Backup dengan pgBackRest

### 6.1 Konfigurasi
```ini
; /etc/pgbackrest/tidorehub.conf (ringkas)
[global]
repo1-path=/var/lib/pgbackrest/repo
repo1-type=local
repo1-cipher-pass=<dari manajemen rahasia>
repo1-retention-full=7
repo1-retention-diff=14
repo1-retention-archive=30
compress-type=zstd
archive-async=y
process-max=4
start-fast=y

[tidorehub]
pg1-path=/var/lib/postgresql/16/main
pg1-host-user=postgres
```

### 6.2 Jadwal & target RPO ≤ 15 menit

| Jenis | Jadwal | Isi |
|---|---|---|
| Full | Minggu 03.00 (selesai sebelum jam kerja) | Basis data penuh |
| Diferensial | Harian 03.00 | Perubahan sejak full terakhir |
| Arsip WAL | **Kontinu** (`archive_command` → pgBackRest) + pemroses async | Menjaga RPO ≤ 15 menit |
| Salinan off-site | ≤ 15 menit setelah arsip lokal (skrip terjadwal) | Tahan kegagalan host |

> RPO 15 menit dipenuhi bila: (a) WAL diarsipkan segera, (b) salinan off-site mengikuti ≤ 15 menit. Keduanya dipantau; kegagalan = alert kritis.

### 6.3 Enkripsi & isolasi
- Repo terenkripsi (cipher passphrase) — passphrase disimpan terpisah dari host.
- Salinan off-site ke penyedia/lokasi berbeda (bukan hanya disk host yang sama).
- Akses repo: hanya akun `pgbackrest`; aplikasi tidak punya akses.

## 7. Verifikasi backup (aturan: backup belum berhasil sebelum restore diuji)

| Uji | Frekuensi | Bukti |
|---|---|---|
| `pgbackrest check` (integritas repo) | Harian (otomatis) | Log + `system.backup_record.verify_status` |
| **Restore ke instance sementara** + jalankan pemeriksaan integritas aplikasi | Mingguan | `system.recovery_test` (RPO/RTO terukur, status lulus/gagal) |
| Simulasi Pemulihan Bencana (DR) penuh | Kuartalan | Laporan DR: waktu pulih, kendala, tindakan |
| Verifikasi hash salinan off-site | Mingguan | Cocok dengan salinan lokal |

Mesin **Recovery Integrity (RIE)** membaca hasil ini dan menghasilkan temuan bila: cadangan terlewat, verifikasi gagal, atau uji restore tidak pernah dijalankan.

## 8. Point-in-Time Recovery (PITR)

1. Tentukan target waktu (mis. `2026-12-09 10:23:00+07`).
2. `pgbackrest restore --target="2026-12-09T10:23:00+07" --target-timelabel=... --target-action=promote`.
3. Verifikasi: jalankan pemeriksaan integritas aplikasi (temuan = 0 kritis), cocokkan jumlah baris kunci dengan harapan.
4. Dokumentasikan: waktu mulai/selesai, RTO terukur, hasil verifikasi → `system.recovery_test`.

## 9. Prosedur pemulihan bencana (ringkas — RTO ≤ 4 jam)

| # | Langkah | Batas waktu |
|---|---|---|
| 1 | Aktifkan insiden; catat waktu mulai | 0–15 mnt |
| 2 | Siapkan host pengganti (Ubuntu + Docker + konfigurasi dari repositori) | 0–60 mnt |
| 3 | Tarik salinan off-site + kunci; verifikasi hash | 60–90 mnt |
| 4 | Restore via pgBackRest (PITR bila perlu) | 90–150 mnt |
| 5 | Jalankan aplikasi + migrasi (bila perlu) + pemeriksaan integritas | 150–200 mnt |
| 6 | Verifikasi fungsional (login, data kunci, unggah bukti) | 200–230 mnt |
| 7 | Pulihkan trafik (DNS/Cloudflare), konfirmasi monitoring sehat | 230–240 mnt |
| 8 | Tinjauan pasca-insiden + perbaikan | ≤ 7 hari |

## 10. Pengujian yang menghasilkan bukti

| Uji | Target | Bukti |
|---|---|---|
| Load testing | 500 pengguna bersamaan, p95 ≤ 500 ms | Laporan k6 |
| Stress testing | 2× beban, degradasi terkendali | Laporan k6 |
| Performance testing | Kueri kunci < 100 ms | pg_stat_statements + dasbor |
| Endurance testing | Beban puncak 1 jam, memori stabil | Laporan + metrik |
| Failover testing (tahap 3) | Standby promosi < 60 dtk, 0 kehilangan data | Log failover + verifikasi |
| Disaster recovery testing | RTO ≤ 4 jam, RPO ≤ 15 menit | `system.recovery_test` + laporan DR |

**Status:** menunggu tinjauan gerbang G-Infra-2.
