# Indeks — Dokumen Desain Infrastruktur Produksi TIDORE HUB

**Tanggal:** 9 Desember 2026 · **Status: DRAF MENUNGGU TINJAUAN — BELUM ADA DEPLOYMENT PRODUKSI**
**Peran penyusun:** Senior DevOps / Cloud Architect / DBA / SRE / Security Engineer
**Aturan main:** Setiap perubahan infrastruktur wajib terdokumentasi, dapat direproduksi, dapat diaudit. Tidak ada instalasi sebelum desain disetujui (`10-rencana-deployment-infrastruktur.md` §1 gerbang).

## 1. Ruang lingkup paket ini

| No | Dokumen | Isi | Memenuhi permintaan |
|---|---|---|---|
| 00 | `00-indeks-infrastruktur.md` | Indeks & status tinjauan | — |
| 01 | `01-arsitektur-infrastruktur.md` | Arsitektur infrastruktur + diagram | A, L (Infrastructure Architecture Diagram) |
| 02 | `02-topologi-jaringan.md` | Topologi jaringan, segmentasi, aturan port | A (Cloudflare, firewall), L (Network Topology) |
| 03 | `03-spesifikasi-server.md` | Spesifikasi & sizing server | A (Ubuntu Server LTS), L (Server Specification) |
| 04 | `04-arsitektur-keamanan.md` | Arsitektur keamanan + checklist pengerasan | G, L (Security Hardening Checklist) |
| 05 | `05-ha-backup-database.md` | HA, PgBouncer, WAL, PITR, pgBackRest, DR | C, I, J, L (Backup & DR Procedure) |
| 06 | `06-arsitektur-container.md` | Arsitektur kontainer, RabbitMQ, objek, Redis | A (Docker, RabbitMQ, storage), L (Docker Compose Configuration) |
| 07 | `07-konfigurasi-nginx-produksi.md` | Konfigurasi NGINX produksi (lengkap) | B, L (NGINX Configuration) |
| 08 | `08-desain-ci-cd.md` | Pipa GitHub Actions 12 tahap + rollback | K, L (CI/CD Pipeline) |
| 09 | `09-desain-monitoring-alerting.md` | Prometheus, Grafana, Loki, OTel, Alertmanager | H, L (Monitoring Dashboard) |
| 10 | `10-rencana-deployment-infrastruktur.md` | Rencana penyebaran, uji, gerbang | M, L (Deployment Runbook, Infrastructure Testing Report) |
| 11 | `11-status-langkah-F1.md` | Status langkah F1 (artefak desain dimaterialkan; host staging belum dipasang) | F1 |
| 12 | `12-status-langkah-F2.md` | Status langkah F2 (verifikasi infrastruktur staging) | F2 |

## 2. Pemetaan komponen wajib (permintaan A)

| Komponen | Dokumen desain | Catatan |
|---|---|---|
| Ubuntu Server LTS | 03 | 24.04 LTS |
| NGINX Reverse Proxy | 07 | Satu-satunya port publik |
| Cloudflare DNS/CDN/WAF/DDoS | 02 | Origin terkunci ke IP Cloudflare |
| ASP.NET Core Web API | 01, 06 | .NET 10 LTS (lihat catatan perubahan) |
| React Web Frontend | 01, 06, 07 | Statis di balik NGINX |
| React Native Android | 01 | Komunikasi hanya ke API publik |
| PostgreSQL + PostGIS | 05 | Sumber data utama |
| PgBouncer | 05 | Pooling transaksi |
| Redis | 06 (§3) | Cache & rate limiting — bukan sumber data |
| RabbitMQ | 06 (§4) | Antrean durable + outbox |
| Disk lokal (sementara) | 03, 05 | Dengan pembatasan risiko & rencana off-site |
| Prometheus/Grafana/Loki/OTel/Alertmanager | 09 | Observabilitas terpusat |
| pgBackRest | 05 | Backup + PITR + verifikasi |
| GitHub Actions CI/CD | 08 | 12 tahap wajib |
| Trivy Security Scanner | 08 | Pindai dependensi, gambar, sistem berkas |

## 3. Status tinjauan

| Gerbang | Isi | Status |
|---|---|---|
| G-Infra-1 | Desain arsitektur, jaringan, sizing (01–03) | **Menunggu tinjauan** |
| G-Infra-2 | Desain keamanan, HA/backup, kontainer (04–06) | **Menunggu tinjauan** |
| G-Infra-3 | Konfigurasi NGINX, CI/CD, monitoring (07–09) | **Menunggu tinjauan** |
| G-Infra-4 | Rencana deployment & rencana uji (10) | **Menunggu tinjauan** |
| G-Infra-5 | Persetujuan produksi | **TIDAK AKTIF — belum boleh dijalankan** |

| Langkah | Isi | Status |
|---|---|---|
| F1 | Materialisasi artefak desain infrastruktur | **SELESAI** |
| F2 | Verifikasi infrastruktur staging | **GAGAL** — Docker tidak aktif; blocking issues terdokumentasi di `12-status-langkah-F2.md` |

## 4. Prinsip yang tidak boleh dilanggar

1. Tidak ada konfigurasi contoh dipakai produksi tanpa penyesuaian keamanan.
2. Container restart **bukan** mekanisme high availability.
3. Backup **bukan** berhasil sebelum restore diuji.
4. HTTPS aktif **bukan** berarti aplikasi aman.
5. High availability **tidak** diklaim sebelum failover diuji dan buktinya disimpan.
6. Tidak ada sandi/API key di kode, gambar kontainer, atau repositori.
7. Port internal aplikasi tidak pernah terbuka ke internet.

## 5. Hubungan dengan dokumen aplikasi

- `03-arsitektur-sistem.md` (aplikasi) → arsitektur logis; dokumen ini adalah lapisan fisik/operasional.
- `05-matriks-hak-akses.md` → berlaku juga untuk akses basis data & panel (peran OS/DB terpisah, prinsip sama).
- `10-strategi-pengujian.md` → jenis uji diperluas dengan uji infrastruktur (beban, failover, DR) di dokumen ini §10.
- Hasil pemulihan dicatat ke tabel `system.recovery_test` agar **Mesin Integritas Pemulihan (RIE)** memiliki data nyata.
