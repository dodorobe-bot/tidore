# 11 — Laporan Pemeriksaan Konsistensi Sprint 0

**Proyek:** TIDORE HUB
**Versi:** 1.0 · **Tanggal:** 9 Desember 2026
**Pemeriksa:** Principal Software Architect · **Peninjau:** QA Lead, Security Engineer
**Ruang lingkup pemeriksaan:** 11 dokumen fondasi + README di repositori ini.

---

## 1. Metode pemeriksaan

Pemeriksaan dilakukan dengan pencocokan silang (bukan klaim tanpa bukti) atas:
1. Kode modul & mesin integritas.
2. Kode kebutuhan (FR/NFR) dan penomorannya.
3. Kode izin (permission) antara matriks hak akses dan kontrak API.
4. Nama tabel & kolom antara ERD dan kamus data.
5. Jalur endpoint & nama menu (Bahasa Indonesia).
6. Urutan sprint antara Piagam, Backlog, dan urutan blueprint.
7. Keputusan Docker Desktop tersebar konsisten.
8. Bahasa: tidak ada istilah Inggris pada label menu/tombol/pesan.

## 2. Hasil pemeriksaan

| No | Pemeriksaan | Hasil | Catatan |
|---|---|---|---|
| C-01 | Kode 12 modul konsisten (IDM, EVD, RGI, GIS, FCM, SPI, SVE, LCM, TRM, HCA, INV, SYS) | **LULUS** | Sama di 00, 02, 03, 05, 07, 09 |
| C-02 | Kode 8 mesin integritas (DIE, DLE, TIE, REC, EAE, RVE, DEP, RIE) | **LULUS** | Sama di 02, 03, 04, 09, 10 |
| C-03 | Penomoran FR per modul (FR-IDM-01…dst.) | **LULUS** | 00 ↔ 02 saling merujuk |
| C-04 | Penomoran NFR | **DIPERBAIKI** | Ditemukan selisih penomoran antara `00` §5 dan `02` §5 (NFR-04…12 bergeser). Tabel `00` disamakan dengan SRS sebagai sumber otoritatif, NFR-01…15 kini identik. |
| C-05 | Kode izin matriks ↔ kontrak API | **DIPERBAIKI** | Dua selisih: (a) verifikasi statistik kunjungan memakai `tourism.payment.verify` → diubah menjadi `tourism.visitor.verify`; (b) pengajuan penjual memakai `commerce.seller.view` → ditambahkan `commerce.seller.create` ke katalog izin dan dipakai di kontrak. |
| C-06 | Nilai tingkat keparahan temuan | **DIPERBAIKI** | `kritikal` (ERD & kamus data) tidak sama dengan `Kritis` (SRS & strategi uji) → diseragamkan menjadi **`kritis`**. |
| C-07 | Nama tabel & kolom: ERD ↔ kamus data | **LULUS** | 13 skema, 72 tabel diperiksa: nama, tipe, dan batasan cocok |
| C-08 | Relasi lintas skema memakai FK (bukan rujukan lepas) | **LULUS** | Pengecualian polymorphic (`evidence_link`, `integrity_finding`) dijelaskan & dicek Mesin DEP |
| C-09 | Jalur endpoint konsisten dengan modul & aturan sinkronisasi (`/farm/sync`, idempotensi, konflik) | **LULUS** | Kontrak §16 sama dengan SRS §9 dan arsitektur §6 |
| C-10 | Nama menu & tombol seluruh Bahasa Indonesia | **LULUS** | Peta menu di 02 §2 dipakai di 08 §10; glosarium mengikat padanan Inggris |
| C-11 | Urutan 12 sprint sesuai blueprint & Piagam | **LULUS** | Penemuan → … → Rilis; tidak ada lompatan modul |
| C-12 | Gerbang GO/NO-GO tiap sprint ada + aturan laporan 9 butir | **LULUS** | 09 §aturan pelaporan |
| C-13 | Keputusan Docker Desktop konsisten | **LULUS** | README, arsitektur §10.1 + ADR-13, backlog 1.1 & 11.3, kontrak (URL lokal) |
| C-14 | Setiap pemeriksaan integritas punya aturan, sumber, waktu, keparahan, rekomendasi | **LULUS** | Model `check_definition` + `integrity_finding` menampung semuanya; diuji dua arah (10 §4) |
| C-15 | Tidak ada placeholder (TODO/TBD/FIXME/dummy) | **LULUS** | Pencocokan seluruh berkas: 0 temuan |
| C-16 | Bukti pengujian diwajibkan setiap jenis uji (16 jenis) | **LULUS** | 10 §2 + kriteria gerbang |
| C-17 | Kebutuhan data pribadi (UU PDP) terpetakan | **LULUS** | Kolom `*_hash`/`*_enc`, klasifikasi bukti, log akses (SRS §8) |
| C-18 | Endpoint kontrak punya pemakai (tanpa API hantu) | **LULUS** | Seluruh endpoint tertaut ke FR atau alur modul; aturan penghapusan dicatat (kontrak §18.4) |

**Ringkasan:** 15 lulus langsung, **3 diperbaiki** (C-04, C-05, C-06), 0 dibiarkan terbuka.

## 3. Matriks penelusuran (ringkas)

| Kebutuhan | Dokumen | Modul DB | Endpoint | Sprint | Pengujian |
|---|---|---|---|---|---|
| FR-IDM-01…08 | 02 §3.1, 05 | `identity` | `/auth/*`, `/users`, `/audit-logs` | 1 | unit, integrasi, keamanan |
| FR-EVD-01…05 | 02 §3.2, 04 §3 | `evidence` | `/evidence/*` | 1 | integrasi, integritas |
| FR-GIS-01…04 | 02 §3.11, 04 §5 | `gis` | `/gis/*` | 2 | spasial, integrasi |
| FR-SPI-01…06 | 02 §3.3, 04 §7 | `spice` | `/spice/*` | 3 | integritas (harga) |
| FR-FCM-01…06 | 02 §3.4, 04 §6 | `farmer` | `/farmers`, `/farm/sync` | 4 | **sinkronisasi luring** |
| FR-SVE-01…04 | 02 §3.5, 04 §8 | `valuechain` | `/valuechain/*` | 5 | rekonsiliasi biaya |
| FR-LCM-01…08 | 02 §3.6, 04 §9 | `commerce` | `/commerce/*` | 6 | rekonsiliasi stok, beban |
| FR-TRM-01…06 | 02 §3.7, 04 §10 | `tourism` | `/tourism/*` | 7 | rekonsiliasi kapasitas |
| FR-HCA-01…04 | 02 §3.8, 04 §11 | `heritage` | `/heritage/*` | 8 | integrasi, keamanan |
| FR-INV-01…04 | 02 §3.9, 04 §12 | `investment` | `/investment/*` | 8 | integritas (dependensi) |
| FR-RGI-01…05 | 02 §3.10, 04 §4 | `regional` | `/regional/*` | 2 & 9 | integritas (lineage) |
| FR-SYS-01…04 | 02 §3.12, 04 §13 | `system` | `/system/*` | 1 & 10 | **backup & pemulihan** |
| FR-INTEG-01…10 | 02 §3.13, 04 §14 | `integrity` | `/integrity/*` | 1 (fondasi) & 9 | integritas, rekonsiliasi |
| NFR-01…15 | 00 §5, 02 §5 | — | — | 10 | beban, stres, ketahanan, aksesibilitas |

## 4. Temuan terbuka (bukan penghalang)

| ID | Temuan | Status | Rencana |
|---|---|---|---|
| G-01 | Kebijakan retur marketplace belum ditetapkan | Terbuka | Sprint 6 |
| G-02 | Standar data pariwisata nasional | Terbuka | Sprint 7 |
| G-03 | Standar mutu pala/cengkeh daerah | Terbuka | Sprint 3 |
| G-04 | Ketentuan MFA untuk peran eksternal | Terbuka | Sprint 1 (security review) |
| G-05 | Kebijakan retensi dokumen & data pribadi | Terbuka | Sprint 1 (bersama pejabat data) |

## 5. Status GO / NO-GO

### Sprint 0: **GO** ✔

**Dasar keputusan:**
1. Sebelas dokumen fondasi lengkap sesuai Perintah Awal (audit kebutuhan, piagam, SRS, arsitektur, ERD, matriks hak akses, kamus data, kontrak API, sistem desain, backlog, strategi pengujian) + laporan ini.
2. Pemeriksaan konsistensi: 15 lulus, 3 ketidakkonsistenan **ditemukan dan diperbaiki**, 0 tertinggal.
3. Tidak ada placeholder atau klaim fitur tanpa dasar.
4. Keputusan lingkungan pengembangan sementara (Docker Desktop) tercatat dan disepakati.

### Syarat pelaksanaan Sprint 1 (wajib dipenuhi)
1. Sponsor menyetujui Piagam (bagian persetujuan diisi).
2. Keputusan G-04 (MFA peran eksternal) dan G-05 (retensi) diambil pada minggu pertama Sprint 1.
3. Docker Desktop terpasang dan stack dasar (PostGIS, Redis, MinIO) terbangun sebelum pengembangan modul dimulai.

**Jika salah satu syarat tidak terpenuhi → status kembali NO-GO untuk Sprint 1.**

---

**Status dokumen fondasi: SELESAI & KONSISTEN — Sprint 1 dinyatakan GO dengan tiga syarat di atas.**
