# 10 — Rencana Deployment Infrastruktur Produksi

**Status:** DRAF untuk ditinjau — **belum ada deployment** · **Terkait:** seluruh dokumen 01–09
**Prinsip:** Desain diperiksa → lingkungan staging dibangun & diuji → pengerasan diverifikasi → uji kegagalan/pemulihan lulus → **baru** produksi dengan persetujuan.

---

## 1. Gerbang (tabel persetujuan)

| Gerbang | Isi | Penandatangan | Status |
|---|---|---|---|
| G-Infra-1 | Arsitektur, jaringan, sizing (01–03) | Cloud Architect + Security | **Menunggu** |
| G-Infra-2 | Keamanan, HA/backup, kontainer (04–06) | Security + DBA + SRE | **Menunggu** |
| G-Infra-3 | NGINX, CI/CD, monitoring (07–09) | DevOps + SRE | **Menunggu** |
| G-Infra-4 | Rencana ini + rencana uji | Semua peran | **Menunggu** |
| G-Infra-5 | **Persetujuan produksi** | Sponsor + Security + DBA | **TIDAK AKTIF** |

Aturan: tidak ada instalasi di server produksi sebelum G-Infra-5. Pengecualian: pemasangan di **staging** setelah G-Infra-4 disetujui.

## 2. Fase penyebaran

| Fase | Kegunaan | Keluaran | Estimasi |
|---|---|---|---|
| F0 | Peninjauan desain (paket ini) | Desain disetujui + daftar perubahan | 3–5 hari |
| F1 | Pembangunan infra dasar (staging): OS hardening, jaringan, Docker | **Diselesai (artefak desain F1): docker-compose staging, nginx.conf, monitoring stack, pgBouncer, RabbitMQ, env staging, skrip** — host staging fisik belum dipasang pada fase ini | 3 hari |
| F2 | Layanan inti: PG+PostGIS, PgBouncer, Redis, RabbitMQ, object storage | Layanan sehat + health check | 3 hari |
| F3 | Observabilitas: OTel, Prometheus, Grafana, Loki, Alertmanager | Dasbor & alert terpasang, teruji (dokumen 09 §8) | 3 hari |
| F4 | Penyebaran aplikasi staging + CI/CD aktif | Pipa 12 tahap hijau; smoke test lulus | 4 hari |
| F5 | Pengerasan & pindai keamanan | Checklist dokumen 04 terisi; Trivy/gitleaks lulus | 2 hari |
| F6 | Uji: load, stress, performance, endurance, failover, DR | Laporan uji + bukti | 5 hari |
| F7 | Tinjauan & persetujuan produksi | G-Infra-5 ditandatangani | 1–2 hari |
| F8 | Penyebaran produksi + verifikasi + masa pengawasan | Rilis live + laporan pasca-deploy | 1 hari + 14 hari hypercare |

**Total sebelum produksi: ±24–27 hari kerja.** Percepatan hanya dengan mengurangi cakupan uji — **tidak diizinkan**.

## 3. Rencana uji infrastruktur (menghasilkan bukti)

| No | Jenis uji | Skenario | Target lulus | Bukti |
|---|---|---|---|---|
| T-01 | Load | 500 pengguna bersamaan, mix baca/tulis | p95 ≤ 500 ms, 0 galat server | Laporan k6 |
| T-02 | Stress | 2× beban puncak hingga titik jenuh | Degradasi terkendali, pemulihan otomatis, 0 data hilang | Laporan k6 + metrik |
| T-03 | Performance | Kueri kunci, unggah, sinkronisasi | Kueri kunci < 100 ms; unggah 25 MB < 10 dtk | pg_stat_statements |
| T-04 | Endurance | Beban tinggi 1 jam | Memori stabil, tanpa kebocoran, tanpa galat | Metrik + log |
| T-05 | Failover DB (tahap 3) | Matikan primary | Standby promosi < 60 dtk; 0 kehilangan transaksi terkonfirmasi | Log failover + verifikasi |
| T-06 | Kegagalan API instance | Matikan 1 dari 2 instance | NGINX beralih; ketersediaan tidak turun signifikan | Metrik + log |
| T-07 | Kegagalan Redis | Matikan Redis | Aplikasi tetap berjalan (degradasi terkendali), data transaksi aman | Laporan uji |
| T-08 | Kegagalan RabbitMQ | Matikan RabbitMQ | Outbox menumpuk lalu terkirim ulang; 0 peristiwa hilang | Log outbox |
| T-09 | Pemulihan cadangan | Pulihkan ke host baru dari salinan off-site | RPO ≤ 15 mnt, RTO ≤ 4 jam, pemeriksaan integritas lulus | `system.recovery_test` + laporan |
| T-10 | Simulasi DR penuh | Skenario bencana (kehilangan host data) | RTO ≤ 4 jam | Laporan DR |
| T-11 | Keamanan | Pemindaian port, uji header, uji RBAC, uji rate limit | Hanya 443/80; 403/429 berfungsi; 0 celah kritis/tinggi | Laporan keamanan |
| T-12 | Monitoring | Suntik kegagalan | Alert terkirim & redam sesuai rancangan | Tangkapan alert |

> Uji T-05 wajib **sebelum** klaim high availability (aturan: tidak mengklaim HA sebelum failover diuji). Pada tahap 1 (primary tunggal) klaim yang sah hanya: "tahan kegagalan dengan pemulihan manual ≤ 4 jam".

## 4. Rencana pemulihan bencana (target awal)

| Butir | Nilai |
|---|---|
| RPO | ≤ 15 menit (WAL terarsip + salinan off-site ≤ 15 menit) |
| RTO | ≤ 4 jam (prosedur dokumen 05 §9) |
| Backup | Full mingguan, diferensial harian, WAL kontinu, salinan off-site |
| Pengujian restore | Mingguan (otomatis) → dicatat ke `system.recovery_test` |
| Simulasi DR | Kuartalan, dengan laporan waktu & kendala |
| Kunci pemulihan | Disimpan terpisah, diakses terbatas, diuji bisa dipakai |

## 5. Deployment runbook (ringkas — detail disusun saat F1)

1. **Pra-syarat:** G-Infra-5 aktif; cadangan terakhir lulus; perubahan sudah di staging.
2. **Cadangan otomatis** sebelum migrasi produksi (syarat mutlak).
3. **Migrasi** oleh job CI (peran `tidorehub_migrator`), gagal → batalkan.
4. **Deploy gambar** tag rilis (di-pin), tanpa `latest`.
5. **Verifikasi:** health check, sintetis, pantau 5xx 10 menit.
6. **Gagal verifikasi → rollback otomatis** ke tag sebelumnya + laporkan insiden.
7. **Catat:** waktu, versi, hasil, penyetuju → log perubahan infrastruktur (audit).

## 6. Manajemen perubahan

| Aturan | Rincian |
|---|---|
| Semua konfigurasi = kode | Repo git; perubahan lewat PR + tinjauan |
| Reproduksibel | Host baru dapat dibangun ulang dari repo tanpa langkah tersembunyi |
| Dapat diaudit | Setiap perubahan punya: siapa, kapan, mengapa, hasil uji |
| Tanpa perubahan liar | Perubahan langsung di server = pelanggaran (dibatalkan & dicatat) |
| Pembaruan keamanan | CRITICAL ≤ 48 jam, HIGH ≤ 7 hari, dengan jendela & pengujian |

## 7. Kesiapan bertahap ketersediaan (jujur)

| Tahap | Komponen | Klaim | Prasyarat uji |
|---|---|---|---|
| 1 | 1 edge + 1 data + off-site | Pemulihan ≤ 4 jam (bukan HA) | T-09, T-10 lulus |
| 2 | ≥ 2 instance API | Tahan kegagalan 1 instance | T-06 lulus |
| 3 | Primary + standby | Tahan kegagalan primary | T-05 lulus |
| 4 | Redis HA, RabbitMQ klastr, storage redundan, NGINX ganda | HA penuh | Seluruh T-05…T-08 lulus berulang |

## 8. Dokumen operasional yang dihasilkan setelah F1–F8

| Dokumen (permintaan L) | Sumber desain | Status |
|---|---|---|
| Infrastructure Architecture Diagram | 01 | Desain selesai |
| Network Topology | 02 | Desain selesai |
| Server Specification | 03 | Desain selesai |
| Docker Compose Configuration | 06 + `infra/compose/` | Desain selesai → file dibuat saat F1 |
| NGINX Configuration | 07 | Desain selesai → file dibuat saat F1 |
| Environment Variable Specification | 07/08 + `.env.example` produksi | Menyusul saat F1 (berkas env produksi terpisah, mode 600) |
| Security Hardening Checklist | 04 §5 | Checklist siap diisi saat F5 |
| Database Backup Procedure | 05 §6–8 | Desain selesai → prosedur dieksekusi F2 |
| Disaster Recovery Procedure | 05 §9 | Desain selesai → diuji T-10 |
| Monitoring Dashboard | 09 §4 | Desain selesai → dibuat F3 |
| CI/CD Pipeline | 08 | Desain selesai → berkas workflow dibuat F4 |
| Deployment Runbook | 10 §5 | Ringkas selesai → detail saat F1 |
| Infrastructure Testing Report | 10 §3 | Diisi selama F6 (bukti uji T-01…T-12) |

## 9. Kriteria NO-GO produksi

Produksi **NO-GO** bila salah satu terpenuhi:
1. Gerbang G-Infra-1…4 belum ditandatangani.
2. T-09 (restore) atau T-10 (DR) belum lulus.
3. Checklist keamanan (04 §5) belum terisi penuh.
4. Trivy/gitleaks menemukan celah kritis/tinggi terbuka.
5. Monitoring belum punya alert teruji (T-12 gagal).
6. Cadangan off-site belum terbukti (belum pernah dipulihkan).

**Status dokumen: DRAF MENUNGGU TINJAUAN — deployment produksi BELUM boleh dijalankan.**
