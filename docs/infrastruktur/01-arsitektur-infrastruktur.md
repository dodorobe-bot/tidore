# 01 — Arsitektur Infrastruktur Produksi

**Status:** DRAF untuk ditinjau · **Terkait:** 02 (jaringan), 03 (sizing), 06 (kontainer)
**Prinsip:** Desain dulu, uji dulu, baru produksi. Setiap komponen punya alasan, pemilik, dan cara uji.

---

## 1. Sasaran

| Sasaran | Target | Ukuran |
|---|---|---|
| Ketersediaan layanan baca | 99,5% bulanan | Alert baku monitoring |
| Respons API | p95 ≤ 500 ms | Prometheus (http_server_duration) |
| RPO basis data | ≤ 15 menit | pgBackRest + arsip WAL |
| RTO pemulihan | ≤ 4 jam | Uji DR terjadwal |
| Keamanan | 0 celah kritis/tinggi terbuka | Trivy + tinjauan keamanan |
| Auditabilitas | Setiap perubahan infra = PR terdokumentasi | GitHub |

## 2. Lingkungan

| Lingkungan | Fungsi | Bahan |
|---|---|---|
| Pengembangan | Kode & konfigurasi lokal | **Docker Desktop** (lihat `../03-arsitektur-sistem.md` §10.1) |
| Staging | Uji otomatis, uji beban, uji DR | Salinan data teranonymisasi, konfigurasi produksi (ukuran lebih kecil) |
| Produksi | Layanan nyata | Hanya setelah gerbang G-Infra-5 |

## 3. Diagram arsitektur

```mermaid
flowchart TB
    subgraph Internet
        P[Pengguna: Web / Android]
        CF[Cloudflare<br/>DNS · CDN · WAF · DDoS · TLS]
    end

    subgraph Edge["Segmen Edge (DMZ) — 1 server awal"]
        NG[NGINX reverse proxy<br/>HTTPS · rate limit · security header]
        WEB[Static: React Web]
    end

    subgraph App["Segmen Aplikasi"]
        API1[ASP.NET Core API #1]
        API2[ASP.NET Core API #2 (tahap 2)]
        WK[Workers: outbox, pemeriksaan integritas, cadangan]
        RMQ[(RabbitMQ<br/>durable + DLQ)]
    end

    subgraph Data["Segmen Data (terisolasi)"]
        PB[PgBouncer]
        PG1[(PostgreSQL + PostGIS<br/>PRIMARY)]
        PG2[(PostgreSQL standby<br/>streaming replication)]
        RD[(Redis 7<br/>cache & rate limit)]
        OSS[(Object storage<br/>disk lokal → off-site)]
    end

    subgraph Obs["Segmen Observabilitas"]
        OT[OpenTelemetry Collector]
        PR[(Prometheus)]
        LK[(Loki)]
        AM[Alertmanager]
        GF[Grafana]
    end

    subgraph CICD
        GH[GitHub Actions]
        TR[Trivy scanner]
        REG[(Registry gambar GHCR)]
    end

    subgraph Backup["Cadangan & Pemulihan"]
        PBR[pgBackRest repo<br/>disk lokal + salinan off-site]
    end

    P --> CF --> NG
    NG --> WEB
    NG --> API1
    NG --> API2
    API1 --> PB --> PG1
    API2 --> PB
    WK --> PB
    PG1 -->|streaming replication| PG2
    API1 --> RD
    API1 --> RMQ
    WK --> RMQ
    WK --> OSS
    API1 --> OSS
    API1 -.->|OTLP| OT
    WK -.->|OTLP| OT
    NG -.->|log JSON| OT
    OT --> PR
    OT --> LK
    PR --> AM
    PR --> GF
    LK --> GF
    AM -->|notifikasi| P[Pengurus on-call]
    GH --> TR --> REG
    GH -->|deploy terkontrol| NG
    GH -->|jalankan migrasi| PG1
    PG1 -->|WAL + backup| PBR
```

## 4. Peran komponen & keputusan desain

| Komponen | Peran | Keputusan desain (ADR-Infra) |
|---|---|---|
| Cloudflare | DNS, CDN, WAF, DDoS, TLS edge | Origin hanya menerima IP Cloudflare; mode TLS Full (strict) |
| NGINX | Reverse proxy, LB, rate limit, header keamanan | **Satu-satunya** layanan dengan port publik (443/80) |
| ASP.NET Core API | Layanan REST | Berjalan sebagai service non-root, hanya di segmen aplikasi |
| React Web | Situs publik & admin | Artefak statis disajikan NGINX (bukan container terpisah di awal) |
| React Native Android | Aplikasi lapangan | Hanya menghubungi API publik melalui HTTPS |
| PostgreSQL + PostGIS | Sumber kebenaran tunggal | Satu primary, standby streaming; semua modul satu basis data |
| PgBouncer | Pooling koneksi | Transaction pooling; aplikasi tidak pernah koneksi langsung ke PG |
| Redis | Cache, rate limit, antrean ringan | **Tidak pernah** sumber data transaksi |
| RabbitMQ | Antrean peristiwa & pekerjaan | Durable, publisher confirm, DLQ, retry terbatas, konsumen idempoten |
| Object storage | Foto, dokumen, bukti, video, arsip | Versi, enkripsi, kontrol akses, backup terpisah — bukan BLOB basis data |
| Prometheus+Grafana | Metrik & dasbor | Scraping + dasbor wajib per layanan |
| Loki | Log terpusat | Log JSON dari API, NGINX, dan kontainer |
| OpenTelemetry | Telemetri seragam | OTLP dari API/Workers → Collector → Prometheus & Loki |
| Alertmanager | Peringatan | Rute, inhibit, eskalasi on-call |
| pgBackRest | Backup & PITR | Full + diferensial + WAL, terenkripsi, diverifikasi otomatis |
| GitHub Actions | CI/CD | 12 tahap wajib, produksi butuh persetujuan |
| Trivy | Pindai keamanan | Sistem berkas, gambar, dependensi; ambang gagal pada CRITICAL/HIGH |
| Disk lokal | Penyimpanan sementara | Risiko: kehilangan host = kehilangan data → wajib salinan off-site + uji restore |

## 5. Alur data penting

1. **Permintaan pengguna:** Cloudflare → NGINX (TLS, rate limit) → API → PgBouncer → PostgreSQL.
2. **Peristiwa bisnis:** API menulis baris **outbox** dalam transaksi yang sama → pekerja outbox meneruskan ke RabbitMQ → konsumen (notifikasi, prakiraan, pemeriksaan) memproses **idempoten**.
3. **Berkas:** API mengunggah ke object storage (terenkripsi, ber-versi) → baris bukti + hash di PostgreSQL.
4. **Log & metrik:** API/NGINX/Workers → OTel Collector → Prometheus (metrik) & Loki (log) → Alertmanager bila ambang terlampaui.
5. **Cadangan:** PostgreSQL → pgBackRest (disk lokal) → salinan terenkripsi off-site; berkas storage → salinan terpisah.

## 6. Ketersediaan bertahap (jujur — lihat juga `10` §7)

| Tahap | Komponen | Klaim yang boleh dibuat |
|---|---|---|
| 1 (awal) | 1 server edge+app, 1 server data, backup off-site | Tahan kegagalan host dengan **pemulihan manual (RTO ≤ 4 jam)** — BUKAN HA |
| 2 | API ≥ 2 instance di belakang NGINX | Tahan kegagalan satu instance API (diuji) |
| 3 | PostgreSQL standby + failover teruji | Tahan kegagalan primary (diuji, bukti disimpan) |
| 4 | Redis HA, RabbitMQ klastr, storage redundan, NGINX ganda | Klaim HA hanya setelah uji failover lulus |

## 7. Biaya & kompleksitas

Tahap 1 meminimalkan jumlah host (2 server) dengan konsekuensi: **tidak ada HA** pada data. Risiko diterima secara tertulis dengan mitigasi: RPO ≤ 15 menit, RTO ≤ 4 jam, uji restore mingguan. Peningkatan ke tahap 2–4 dilakukan setelah uji tahap sebelumnya lulus.

**Status:** menunggu tinjauan gerbang G-Infra-1.
