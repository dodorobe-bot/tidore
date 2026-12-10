# 03 — Arsitektur Sistem

**Proyek:** TIDORE HUB
**Versi:** 1.0 · **Tanggal:** 9 Desember 2026
**Status:** Tuntas untuk Sprint 0
**Dasar:** `02-srs.md` · **Mendukung:** `04-erd.md`, `07-api-contract.md`

---

## 1. Ringkasan keputusan

TIDORE HUB dibangun sebagai **monolit termodul (modular monolith)** dengan satu basis data PostgreSQL + PostGIS, dipisah menjadi skema per modul, dengan **API sebagai satu-satunya jalur komunikasi antarmodul**. Keputusan ini dipilih agar tim kecil dapat berkembang cepat tanpa biaya mikrolayanan, tetapi tetap mempertahankan batas modul yang tegas sehingga modul dapat dipecah menjadi layanan terpisah di masa depan tanpa menulis ulang.

## 2. Konteks sistem

```mermaid
flowchart LR
    subgraph Aktor
        P[Petani & POKtan]
        U[UMKM & Penjual]
        W[Pengelola Wisata & Budaya]
        I[Investor]
        A[Admin & Verifikator]
        M[Masyarakat Umum]
        AN[AAnalisis & Auditor]
    end

    subgraph TIDORE_HUB
        MOB[Aplikasi Android]
        WEB[Web Publik]
        ADM[Dashboard Administrasi]
        API[ASP.NET Core API]
        WK[Pekerja Latar Workers]
        DB[(PostgreSQL + PostGIS)]
        RD[(Redis)]
        ST[(Penyimpanan Objek)]
    end

    EXT[Gateway Pembayaran<br/>pihak ketiga]
    GOV[Data indikator resmi<br/>pemerintah kota]

    P --> MOB
    U --> WEB
    W --> ADM
    I --> WEB
    A --> ADM
    M --> WEB
    AN --> ADM

    MOB -->|HTTPS| API
    WEB -->|HTTPS| API
    ADM -->|HTTPS| API
    API --> DB
    API --> RD
    API --> ST
    WK --> DB
    WK --> RD
    API <-->|webhook bertanda tangan| EXT
    GOV -->|impor terverifikasi| API
```

## 3. Arsitektur aplikasi (dalam backend)

```mermaid
flowchart TB
    subgraph API[TidoreHub.Api]
        MW[Middleware: autentikasi, rate limit, audit, pelacak permintaan]
        EP[Endpoint per modul]
    end

    subgraph APP[TidoreHub.Application]
        UC[Kasus penggunaan / layanan aplikasi]
        VAL[Validasi DTO & aturan]
        EVT[Pengurus peristiwa domain + outbox]
    end

    subgraph DOM[TidoreHub.Domain]
        ENT[Entitas & nilai domain per modul]
        RULE[Aturan bisnis murni]
    end

    subgraph INF[TidoreHub.Infrastructure]
        EF[Entity Framework Core]
        PG[(PostgreSQL/PostGIS)]
        RDS[Redis: cache, antrean, rate limit]
        OSS[Penyimpanan objek]
        MSG[Surel & notifikasi]
        PAY[Adaptor pembayaran]
    end

    subgraph SHARED[TidoreHub.Contracts + BuildingBlocks]
        DTO[DTO lintas modul]
        BLK[Hasil, Galat, UUID, waktu, outbox]
    end

    MW --> EP --> UC --> VAL --> RULE --> ENT
    UC --> EVT
    UC --> EF --> PG
    UC --> RDS
    UC --> OSS
    UC --> PAY
    EVT --> EF
    UC --> MSG
    UC --> DTO
```

### 3.1 Tanggung jawab lapisan

| Proyek | Tanggung jawab | Boleh |
|---|---|---|
| `TidoreHub.Domain` | Entitas, nilai domain, aturan bisnis | Tanpa dependensi EF/HTTP |
| `TidoreHub.Application` | Kasus penggunaan, orkestrasi, validasi kontrak | Memanggil Domain & abstraksi infrastruktur |
| `TidoreHub.Infrastructure` | EF Core, PostgreSQL, Redis, objek, surel, pembayaran | Implementasi abstraksi |
| `TidoreHub.Api` | HTTP, autentikasi, peta galat, OpenAPI | Tanpa logika bisnis |
| `TidoreHub.Workers` | Sinkronisasi, pemeriksaan integritas, rekonsiliasi, cadangan | Memakai Application |
| `TidoreHub.Contracts` | DTO lintas modul, konstanta, topik peristiwa | Bebas framework |
| `TidoreHub.BuildingBlocks` | Hasil/Galat, UUID, jam, outbox, pola transaksi | Bebas framework |

## 4. Batas modul & skema basis data

| Kode | Modul | Skema | Bertanggung jawab atas |
|---|---|---|---|
| IDM | Manajemen Identitas | `identity` | Pengguna, peran, organisasi, wilayah, sesi, log audit |
| EVD | Manajemen Bukti | `evidence` | Berkas bukti, hash, tautan, akses |
| RGI | Kecerdasan Regional | `regional` | Indikator, nilai, KPI, laporan |
| GIS | Pemetaan | `gis` | Layer, fitur spasial, impor |
| FCM | Keterhubungan Petani | `farmer` | Petani, kelompok, lahan, catatan, mutu, sinkronisasi |
| SPI | Kecerdasan Komoditas | `spice` | Komoditas, harga, produksi, prakiraan, peringatan |
| SVE | Mesin Nilai Rempah | `valuechain` | Pabrik, lot, biaya, margin |
| LCM | Perdagangan Lokal | `commerce` | Penjual, produk, stok, pesanan, bayar, kirim |
| TRM | Manajemen Pariwisata | `tourism` | Destinasi, paket, reservasi, tinjauan, kunjungan |
| HCA | Arsip Warisan & Budaya | `heritage` | Situs, artefak, acara, arsip |
| INV | Peluang Investasi | `investment` | Peluang, investor, minat, proyek |
| SYS | Administrasi Sistem | `system` | Konfigurasi, pekerjaan, cadangan, kesehatan |
| INTEG | Mesin Integritas | `integrity` | Pemeriksaan, temuan, lineage, rekonsiliasi, pemulihan |

### 4.1 Aturan antarmodul

1. **Satu jalur komunikasi:** modul hanya berbicara melalui API aplikasi dalam proses (panggilan langsung ke kasus penggunaan modul tujuan melalui antarmuka di `Contracts`) atau melalui **peristiwa domain** yang dipublikasikan ke outbox. Tidak ada modul yang membaca tabel modul lain secara langsung di kode (akses silang hanya diizinkan untuk kueri baca terkontrol pada lapisan laporan, tercatat sebagai pengecualian).
2. **Tanpa duplikasi logika bisnis:** aturan seperti "stok tidak boleh negatif" hanya hidup di modul `commerce`.
3. **Kontrak stabil:** DTO lintas modul berada di `Contracts`; perubahan kontrak bersifat mundur (backward compatible) atau dinaikkan versi API.
4. **Peristiwa penting** memakai pola **outbox**: disimpan dalam transaksi yang sama dengan perubahan data, lalu diproses pekerjaan latar → menghindari peristiwa hilang atau dobel.

## 5. Alur permintaan (contoh: buat pesanan)

```mermaid
sequenceDiagram
    participant K as Klien (Web/Android)
    participant A as API (modul commerce)
    participant T as PostgreSQL
    participant R as Redis
    participant O as Pekerja Latar
    participant P as Gateway Pembayaran

    K->>A: POST /api/v1/commerce/orders (Idempotency-Key)
    A->>A: Autentikasi + cek izin & cakupan + rate limit
    A->>T: BEGIN
    A->>T: Cek kunci idempotensi (sudah ada? → kembalikan pesanan lama)
    A->>T: Kurangi stok (cek ≥ 0) + buat pesanan + item
    A->>T: Tulis baris outbox (peristiwa: pesanan.dibuat)
    A->>T: COMMIT
    A-->>K: 201 Dibuat + ETag (versi)
    O->>T: Ambil outbox tertunda
    O->>R: Teruskan peristiwa (cache invalidation, notifikasi)
    K->>A: POST /api/v1/commerce/payments
    A->>P: Minta pembayaran
    P-->>A: Webhook bertanda tangan → verifikasi
    A->>T: Perbarui status pembayaran → pesanan "Dibayar" (transaksi)
```

## 6. Arsitektur offline (Android)

```mermaid
flowchart LR
    subgraph Perangkat
        UI[Layar Catatan Lapangan]
        DBL[(Basis data lokal SQLite)]
        ANT[Antrean Sinkronisasi]
        JAR[Penjadwal Kirim]
    end
    UI -->|UUID + waktu catat| DBL
    DBL --> ANT
    JAR -->|daring| API[API /api/v1/farm/sync]
    API -->|respons per item: diterima/ konflik| ANT
    ANT --> UI
```

Prinsip:
1. **Simpan lebih dulu, kirim nanti** — catatan selalu tersimpan lokal lebih dulu.
2. **Idempoten** — `client_uuid` unique + `Idempotency-Key`; pengiriman ulang aman.
3. **Versioning** — setiap catatan membawa `version`; server menolak penimpaan bila versi server lebih baru.
4. **Konflik terbuka** — status Konflik ditampilkan ke pengguna untuk dipilih, tidak pernah ditimpa diam-diam.
5. **Pembayaran tidak pernah "sukses" dari perangkat** — hanya respons server yang menentukan status (SRS §9.6).
6. **Status terlihat** — Tertunda / Terkirim / Diterima / Ditolak / Konflik.

## 7. Penyimpanan, cache, dan antrean

| Komponen | Penggunaan | Ketentuan |
|---|---|---|
| PostgreSQL + PostGIS | Sumber kebenaran tunggal | Transaksi ACID, indeks, batasan, skema per modul |
| Redis | Cache baca (TTL 30–300 detik), antrean pekerjaan, rate limit | Tidak pernah menjadi satu-satunya sumber data |
| Penyimpanan objek | Bukti, gambar produk, arsip, cadangan | Terenkripsi at-rest; kunci di basis data; akses presigned |
| Outbox | Peristiwa lintas modul & notifikasi | Diproses maksimum 5 detik setelah transaksi |

**Aturan cache:** cache hanya untuk data yang dapat dihitung ulang; penghapusan cache setelah perubahan data (pola tulis → hapus kunci).

## 8. Keamanan (lapisan)

1. **Transport:** HTTPS/TLS 1.2+, HSTS, header keamanan (CSP, X-Content-Type-Options, frame deny).
2. **Autentikasi:** JWT akses 15 menit + token segar 30 hari tersimpan ter-hash; MFA TOTP untuk peran berisiko tinggi.
3. **Otorisasi:** RBAC + cakupan (global/wilayah/organisasi) diperiksa pada setiap endpoint; lihat `05-matriks-hak-akses.md`.
4. **Masukan:** validasi kontrak DTO + aturan domain; parameterisasi kueri; sanitisasi unggahan (jenis berkas, ukuran, nama).
5. **Laju:** rate limit per IP & per pengguna (Redis token bucket).
6. **Audit:** setiap perubahan data penting → `identity.audit_log` (append-only, berantai hash).
7. **Data pribadi:** NIK & kontak di-hash/enskripsi; unduhan bukti sensitif dicatat; retensi terjadwal.
8. **Cadangan:** terenkripsi, kunci terpisah, hash diverifikasi, uji pemulihan terjadwal.

## 9. Pekerjaan latar (Workers)

| Pekerjaan | Jadwal | Keluaran |
|---|---|---|
| Pemroses outbox | ≥ tiap 5 detik | Peristiwa terkirim, ulang bila gagal (maks 5 kali) |
| Pemeriksaan integritas | harian 01:00 + saat diminta | Temuan pada `integrity.integrity_finding` |
| Rekonsiliasi | harian 02:00 | Hasil rekonsiliasi + selisih |
| Pengeringan sesi & token kedaluwarsa | tiap jam | Pembersihan |
| Cadangan basis data & berkas | harian 03:00 | `system.backup_record` + hash |
| Uji keterbacaan cadangan | mingguan | Catatan uji pada `integrity` |
| Prakiraan komoditas | bulanan | Baris prakiraan dengan versi model |

Semua pekerjaan tercatat pada `system.job_run` (mulai, selesai, status, pesan, statistik) — tidak ada pekerjaan tanpa riwayat.

## 10. Lingkungan & penyebaran

### 10.1 Lingkungan pengembangan sementara — Docker Desktop

Sementara waktu, **seluruh aplikasi dibangun dan dijalankan lewat Docker Desktop** (Docker Engine + Compose) di mesin pengembang. Komposisi yang dipakai (disiapkan pada Sprint 1 di `docker-compose.yml`):

| Layanan | Gambar | Port | Kegunaan |
|---|---|---|---|
| `db` | `postgis/postgis:16-3.4` | 5432 | PostgreSQL + PostGIS (satu basis data, skema per modul) |
| `redis` | `redis:7-alpine` | 6379 | Cache, antrean, rate limiting |
| `storage` | `minio/minio` | 9000/9001 | Penyimpanan objek (S3-kompatibel) untuk bukti & dokumen |
| `api` | proyek `TidoreHub.Api` | 5080 (HTTPS) | Backend API |
| `worker` | proyek `TidoreHub.Workers` | — | Pekerjaan latar (outbox, pemeriksaan, cadangan) |
| `web` | proyek `web-public` | 5173 | Web publik |
| `admin` | proyek `admin-dashboard` | 5174 | Dashboard administrasi |
| `mail` | `mailpit` | 8025 | Uji pengiriman surel tanpa layanan nyata |

Aturan selama memakai Docker Desktop:
1. **Konfigurasi lewat berkas `.env`** — tidak ada rahasia di dalam gambar (image) atau kode.
2. **Volume untuk data** (`db_data`, `minio_data`, `redis_data`) agar data bertahan saat kontainer dibuat ulang.
3. **Migrasi dijalankan sebagai langkah terpisah** (`dotnet ef database update` atau kontainer migrasi) sebelum aplikasi dinyatakan sehat.
4. **Kesehatan layanan** memakai `healthcheck` (Postgres `pg_isready`, Redis `redis-cli ping`, MinIO `mc ready`).
5. **Jangan pernah** memakai data Docker Desktop sebagai data produksi — lingkungan produksi ditetapkan pada Sprint 11 dengan penyebaran yang diremehkan (hardening).
6. Lingkungan ini **dapat diganti** dengan mesin virtual atau layanan terkelola tanpa mengubah kode aplikasi (lihat ADR-13).

### 10.2 Lingkungan pengujian & produksi

| Lingkungan | Kegunaan | Data |
|---|---|---|
| Pengembangan | Kode lokal | Dataset contoh **berlabel jelas** (tidak pernah dipakai produksi) |
| Uji (staging) | Pengujian otomatis & manual | Salinan teranonymisasi |
| Produksi | Layanan nyata | Data nyata |

Penyebaran: kontainer (Docker) untuk API, Workers, dan web; basis data terkelola/terpasang sendiri; pembaruan basis data melalui **migrasi terkontrol** (tidak pernah dijalankan manual di produksi). Prasyarat: `database/migrations/` berurutan & dapat diulang.

## 11. Keputusan desain (ADR)

| ID | Keputusan | Alasan | Konsekuensi |
|---|---|---|---|
| ADR-01 | Monolit termodul, bukan mikrolayanan | Tim kecil, kebutuhan transaksi lintas modul | Perlu disiplin batas modul |
| ADR-02 | Satu basis data, skema per modul | Konsistensi transaksi + isolasi logis | Migrasi harus hati-hati antar skema |
| ADR-03 | API sebagai satu jalur komunikasi | Satu sumber kebenaran, mudah diaudit | Query laporan perlu jalur khusus |
| ADR-04 | Outbox untuk peristiwa | Hindari peristiwa hilang/dobel | Sedikit keterlambatan (≤5 detik) |
| ADR-05 | UUID v4 sebagai kunci utama | Aman untuk data offline & tersebar | Indeks lebih lebar; urutan tidak alami |
| ADR-06 | Penghapusan lunak untuk data master | Kebutuhan audit & relasi lama | Kueri wajib menyaring `deleted_at` |
| ADR-07 | Hash Argon2id untuk sandi | Standar kuat, tahan serangan massal | Perlu parameter terkurasi |
| ADR-08 | Log audit append-only + berantai hash | Anti-pengubahan | Perawatan rantai hash |
| ADR-09 | Pembayaran diverifikasi server | Cegah penipuan status di perangkat | Bergantung webhook andal |
| ADR-10 | Redis hanya pelengkap, bukan sumber data | Kehilangan Redis tidak menghilangkan data | Cache dapat dibangun ulang |
| ADR-11 | Bahasa Indonesia sebagai bahasa antarmuka | Kebutuhan pengguna akhir | Kamus istilah disusun di design system |
| ADR-12 | Prakiraan sederhana & dapat dijelaskan | Kebutuhan kepercayaan & audit | Akurasi awal terbatas, ditingkatkan bertahap |
| ADR-13 | Docker Desktop sebagai lingkungan pengembangan sementara | Instalasi seragam, mudah dibongkar-pasang, tanpa ketergantungan mesin | Perlu penyesuaian volume & jaringan; dipindah ke lingkungan produksi terpisah pada Sprint 11 |

## 12. Risiko arsitektur & mitigasi

| Risiko | Mitigasi |
|---|---|
| Modul saling "bocor" membaca tabel | Aturan antarmodul §4.1 + pengujian arsitektur (uji referensi skema) |
| Migrasi merusak data | Migrasi terkontrol, uji pada salinan, pencadangan sebelum migrasi |
| Beban puncak (harga, pesanan) | Cache baca, indeks, batas laju, uji beban Sprint 10 |
| Kegagalan Redis | Aplikasi tetap jalan (degradasi terkendali), rate limit beralih ke penyimpanan |
| Kehilangan data | Cadangan terenkripsi + RPO/RTO + uji pemulihan |

**Status arsitektur: TUNTAS.** Menjadi dasar ERD dan kontrak API.
