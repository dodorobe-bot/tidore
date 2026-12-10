# TIDORE HUB

**Tidore Economic, Tourism & Innovation Platform** — ekosistem digital terpadu untuk pengembangan potensi ekonomi Kota Tidore Kepulauan, Maluku Utara.

| Item | Nilai |
|---|---|
| Status saat ini | **Sprint 0 — Penemuan Kebutuhan & Fondasi Dokumen** |
| Bahasa antarmuka | Bahasa Indonesia |
| Backend | ASP.NET Core Web API (.NET 8 LTS), Entity Framework Core |
| Basis data | PostgreSQL 16 + PostGIS 3.4 |
| Cache & antrean | Redis 7 |
| Penyimpanan objek | S3-kompatibel (dokumen & bukti) |
| Android | React Native + TypeScript |
| Web publik & admin | React + TypeScript |
| Arsitektur | Monolit termodul, satu basis data, skema per modul, API sebagai satu jalur komunikasi |
| Penyebaran awal | **Docker Desktop** (Compose) — lingkungan pengembangan sementara, lihat `03-arsitektur-sistem.md` §10.1 |

## Cara membaca dokumen

Seluruh dokumen fondasi berada di folder `docs/` dan **harus dibaca berurutan**:

| Dokumen | Isi | Baca jika Anda |
|---|---|---|
| [`docs/00-audit-kebutuhan.md`](docs/00-audit-kebutuhan.md) | Audit kebutuhan, pemangku kepentingan, kesenjangan, risiko awal | ingin tahu *apa yang diminta* dan apa yang belum pasti |
| [`docs/01-project-charter.md`](docs/01-project-charter.md) | Piagam proyek: tujuan, ruang lingkup, tonggak, RACI, kriteria sukses | pemilik proyek / sponsor |
| [`docs/02-srs.md`](docs/02-srs.md) | Spesifikasi kebutuhan perangkat lunak (kebutuhan fungsional per modul + non-fungsional) | menilai kelengkapan kebutuhan |
| [`docs/03-arsitektur-sistem.md`](docs/03-arsitektur-sistem.md) | Arsitektur sistem, batas modul, alur data, keputusan desain (ADR) | engineer yang akan membangun |
| [`docs/04-erd.md`](docs/04-erd.md) | ERD lengkap per skema + aturan relasi | DBA / engineer backend |
| [`docs/05-matriks-hak-akses.md`](docs/05-matriks-hak-akses.md) | Peran, izin, matriks hak akses, pembatasan wilayah & organisasi | keamanan / admin sistem |
| [`docs/06-data-dictionary.md`](docs/06-data-dictionary.md) | Kamus data: setiap tabel, kolom, tipe, batasan | developer & analis data |
| [`docs/07-api-contract.md`](docs/07-api-contract.md) | Kontrak API: konvensi, endpoint, DTO, kode galat | frontend & integrator |
| [`docs/08-design-system.md`](docs/08-design-system.md) | Sistem desain: token, komponen, aturan Bahasa Indonesia, aksesibilitas | desainer & frontend |
| [`docs/09-sprint-backlog.md`](docs/09-sprint-backlog.md) | Backlog 12 sprint, keluaran per sprint, gerbang GO/NO-GO | manajer sprint |
| [`docs/10-strategi-pengujian.md`](docs/10-strategi-pengujian.md) | Strategi & jenis pengujian, bukti, kriteria lulus | QA lead |
| [`docs/11-laporan-konsistensi-sprint0.md`](docs/11-laporan-konsistensi-sprint0.md) | Pemeriksaan konsistensi antar-dokumen + status GO/NO-GO | peninjau akhir |

### Desain infrastruktur produksi (`docs/infrastruktur/`)

Status saat ini: **DRAF MENUNGGU TINJAUAN — belum ada deployment produksi.**

| Dokumen | Isi |
|---|---|
| [`00-indeks-infrastruktur.md`](docs/infrastruktur/00-indeks-infrastruktur.md) | Indeks, pemetaan kebutuhan, gerbang tinjauan |
| [`01-arsitektur-infrastruktur.md`](docs/infrastruktur/01-arsitektur-infrastruktur.md) | Arsitektur + diagram + keputusan komponen |
| [`02-topologi-jaringan.md`](docs/infrastruktur/02-topologi-jaringan.md) | Segmentasi, matriks port, Cloudflare, firewall |
| [`03-spesifikasi-server.md`](docs/infrastruktur/03-spesifikasi-server.md) | Sizing host, dasar perhitungan, disk lokal |
| [`04-arsitektur-keamanan.md`](docs/infrastruktur/04-arsitektur-keamanan.md) | Keamanan berlapis + checklist pengerasan |
| [`05-ha-backup-database.md`](docs/infrastruktur/05-ha-backup-database.md) | PgBouncer, replikasi, pgBackRest, PITR, DR |
| [`06-arsitektur-container.md`](docs/infrastruktur/06-arsitektur-container.md) | Kebijakan gambar, Redis, RabbitMQ + outbox, storage |
| [`07-konfigurasi-nginx-produksi.md`](docs/infrastruktur/07-konfigurasi-nginx-produksi.md) | Konfigurasi NGINX lengkap + rencana uji |
| [`08-desain-ci-cd.md`](docs/infrastruktur/08-desain-ci-cd.md) | Pipa GitHub Actions 12 tahap + Trivy + rollback |
| [`09-desain-monitoring-alerting.md`](docs/infrastruktur/09-desain-monitoring-alerting.md) | Prometheus/Grafana/Loki/OTel/Alertmanager + aturan alert |
| [`10-rencana-deployment-infrastruktur.md`](docs/infrastruktur/10-rencana-deployment-infrastruktur.md) | Fase, uji T-01…T-12, gerbang GO/NO-GO |
| [`11-status-langkah-F1.md`](docs/infrastruktur/11-status-langkah-F1.md) | Status langkah F1: artefak infrastruktur selesai dimaterialkan |

## Struktur repositori (target setelah Sprint 1)

```
Tidore HUB/
├── docs/                     # Dokumen fondasi (Sprint 0)
├── database/
│   ├── migrations/           # Migrasi EF Core (terkontrol, berurutan)
│   └── erd/                  # Gambar ERD
├── src/
│   ├── TidoreHub.Contracts/      # Kontrak bersama: DTO lintas modul, konstanta
│   ├── TidoreHub.BuildingBlocks/ # Blok dasar: Hasil, Galat, UUID, waktu, pesan keluar (outbox)
│   ├── TidoreHub.Domain/         # Entitas, nilai domain, aturan bisnis per modul
│   ├── TidoreHub.Application/    # Kasus penggunaan, validasi, orkestrasi
│   ├── TidoreHub.Infrastructure/ # EF Core, PostgreSQL, Redis, penyimpanan, surel
│   ├── TidoreHub.Api/            # Endpoint HTTP, autentikasi, middleware, OpenAPI
│   └── TidoreHub.Workers/        # Pekerja latar: sinkronisasi, pemeriksaan integritas
├── apps/
│   ├── mobile/                # React Native (Android)
│   ├── web-public/            # React — situs publik
│   └── admin-dashboard/       # React — dashboard administrasi
└── tests/
    ├── unit/  integrasi/  e2e/  keamanan/  kinerja/  ketahanan/
```

## Aturan emas proyek

1. Tidak ada fitur palsu, tombol tanpa fungsi, atau data simulasi yang diperlakukan sebagai data produksi.
2. Setiap angka laporan harus dapat ditelusuri ke sumber data (lineage) dan, bila wajib, ke bukti dokumen (evidence).
3. Tidak ada API yang dibuat tanpa pemakai, tidak ada tabel ganda, tidak ada logika bisnis terduplikasi.
4. Migrasi database selalu terkontrol dan tidak pernah dilewati.
5. Fitur dinyatakan selesai **hanya setelah pengujian menghasilkan bukti**.
6. Bug tidak ditutupi solusi sementara (workaround) tanpa dokumentasi.
