# 09 — Backlog Sprint

**Proyek:** TIDORE HUB
**Versi:** 1.0 · **Tanggal:** 9 Desember 2026
**Status:** Tuntas untuk Sprint 0
**Urutan mengikuti blueprint:** Penemuan → Fondasi Inti → Wilayah & Peta → Kecerdasan Komoditas → Petani → Nilai Rempah → Marketplace → Pariwisata → Warisan & Investasi → Kecerdasan & Integritas → Pengerasan → Rilis.
**Aturan:** Tidak ada sprint lanjutan dimulai sebelum sprint sebelumnya berstatus **GO**.

---

## Sprint 0 — Penemuan Kebutuhan (1 minggu)

**Tujuan:** Dokumen fondasi lengkap, konsisten, dan disetujui.

| ID | Pekerjaan | Keluaran |
|---|---|---|
| 0.1 | Audit kebutuhan & pemetaan pemangku kepentingan | `00-audit-kebutuhan.md` |
| 0.2 | Project Charter | `01-project-charter.md` |
| 0.3 | SRS (FR + NFR + peta menu) | `02-srs.md` |
| 0.4 | Arsitektur sistem + ADR | `03-arsitektur-sistem.md` |
| 0.5 | ERD lengkap | `04-erd.md` |
| 0.6 | Matriks hak akses | `05-matriks-hak-akses.md` |
| 0.7 | Kamus data | `06-data-dictionary.md` |
| 0.8 | Kontrak API | `07-api-contract.md` |
| 0.9 | Sistem desain | `08-design-system.md` |
| 0.10 | Backlog sprint | `09-sprint-backlog.md` |
| 0.11 | Strategi pengujian | `10-strategi-pengujian.md` |
| 0.12 | Pemeriksaan konsistensi antar-dokumen | `11-laporan-konsistensi-sprint0.md` |

**Gerbang Sprint 1:** semua dokumen ada, konsistensi terverifikasi, sponsor menyetujui → **GO/NO-GO**.

## Sprint 1 — Fondasi Inti (2 minggu)

**Tujuan:** Kerangka aplikasi berjalan, identitas + bukti + audit + RBAC siap dipakai semua sprint berikutnya.

| ID | Pekerjaan | Keluaran |
|---|---|---|
| 1.1 | **Lingkungan Docker Desktop**: `docker-compose.yml` (PostGIS, Redis, MinIO, Mailpit), berkas `.env`, healthcheck | Stack lokal satu perintah |
| 1.2 | Kerangka solusi .NET (Contracts, BuildingBlocks, Domain, Application, Infrastructure, Api, Workers) + CI dasar | Proyek terbangun & teruji |
| 1.3 | Migrasi awal: skema `identity`, `evidence`, `system` + indeks + batasan | Migrasi berjalan dari nol |
| 1.4 | Modul IDM: pengguna, peran, izin, organisasi, wilayah, sesi | API identitas |
| 1.5 | Autentikasi: masuk, segarkan, keluar, **MFA TOTP**, kunci akun, rate limit | Alur masuk aman |
| 1.6 | RBAC + cakupan wilayah/organisasi pada seluruh endpoint | Pemeriksaan izin terpusat |
| 1.7 | Log audit append-only berantai hash | Jejak audit |
| 1.8 | Modul EVD: unggah, hash SHA-256, tautan, klasifikasi, unduh tercatat | Pustaka bukti |
| 1.9 | Modul SYS: konfigurasi, definisi pekerjaan, kesehatan sistem | Administrasi dasar |
| 1.10 | Fondasi Integritas: tabel `check_definition`, `integrity_run`, `integrity_finding`, kerangka pelaksana pemeriksaan + 3 pemeriksaan awal (relasi yatim, kolom wajib, rantai hash audit) | Mesin integritas siap diperluas |
| 1.11 | Kerangka UI (design system → komponen), halaman masuk & dasbor admin | Antarmuka konsisten |
| 1.12 | Pengujian: unit, integrasi, keamanan dasar, migrasi | Laporan pengujian |

**Keluaran wajib:** daftar pekerjaan, perubahan database, perubahan API, perubahan UI, hasil pengujian, daftar bug, hasil pemeriksaan integritas, dokumentasi, status **GO/NO-GO**.
**Gerbang:** autentikasi + RBAC + audit lulus uji; 0 relasi yatim; dokumentasi API terbit.

## Sprint 2 — Wilayah & Peta (2 minggu)

**Tujuan:** Wilayah administratif dan data spasial menjadi dasar semua modul lain.

| ID | Pekerjaan |
|---|---|
| 2.1 | Migrasi skema `regional` (indikator, nilai indikator, KPI) & `gis` |
| 2.2 | Pengelolaan wilayah (hierarki, kode, batas) + impor geometri |
| 2.3 | Manajemen layer & fitur spasial, validasi geometri, indeks GiST |
| 2.4 | Impor GeoJSON/CSV dengan laporan sukses/gagal nyata |
| 2.5 | Katalog indikator + pencatatan nilai **wajib bukti** |
| 2.6 | Tampilan peta di web & Android (layer, penanda, filter wilayah) |
| 2.7 | Pemeriksaan integritas: geometri tidak valid, nilai indikator tanpa bukti |
| 2.8 | Pengujian spasial, integrasi, UI |

**Gerbang:** impor peta lulus; 0 nilai indikator tanpa bukti; peta tampil responsif.

## Sprint 3 — Kecerdasan Komoditas Rempah (2 minggu)

**Tujuan:** Harga & produksi pala-cengkeh resmi, bersumber, dapat dipercaya.

| ID | Pekerjaan |
|---|---|
| 3.1 | Migrasi skema `spice` |
| 3.2 | Komoditas, tingkat mutu, spesifikasi |
| 3.3 | Pencatatan harga + verifikator + anti-duplikat (unique gabungan) |
| 3.4 | Riwayat & perbandingan harga antar wilayah (grafik bersumber) |
| 3.5 | Data produksi + verifikasi + tautan bukti |
| 3.6 | Prakiraan (versi model, data dasar, tingkat keyakinan) |
| 3.7 | Peringatan berbasis aturan nyata (lonjakan > 30% median wilayah) |
| 3.8 | Halaman Android "Harga Komoditas" (riwayat, banding wilayah, sumber) |
| 3.9 | Pemeriksaan integritas: harga ganda, harga > 30% median, produksi tanpa sumber |
| 3.10 | Pengujian unit, integrasi, integritas |

**Gerbang:** 0 harga ganda; seluruh harga tampil bersumber & waktu; peringatan dari data nyata.

## Sprint 4 — Keterhubungan Petani (2 minggu)

**Tujuan:** Pencatatan lapangan luring yang andal dan idempoten.

| ID | Pekerjaan |
|---|---|
| 4.1 | Migrasi skema `farmer` |
| 4.2 | Petani, kelompok tani, lahan (termasuk poligon) |
| 4.3 | API `/farm/sync` idempoten + `sync_batch` + resolusi konflik terbuka |
| 4.4 | Aplikasi Android: basis data lokal, antrean, indikator status (Tertunda/Terkirim/Konflik) |
| 4.5 | Sampel mutu + tautan bukti |
| 4.6 | Halaman admin: daftar petani, catatan, riwayat sinkronisasi perangkat |
| 4.7 | Pemeriksaan integritas: `client_uuid` ganda, `sync_batch` tidak cocok jumlahnya |
| 4.8 | **Pengujian sinkronisasi offline** (luring → daring, ulang kirim, konflik, jaringan terputus) |

**Gerbang:** 0 catatan ganda setelah pengiriman ulang; konflik tidak pernah tertimpa diam-diam; laporan uji luring lulus.

## Sprint 5 — Mesin Nilai Rempah (2 minggu)

**Tujuan:** Hilirisasi terukur: lot, biaya, dan margin dari data nyata.

| ID | Pekerjaan |
|---|---|
| 5.1 | Migrasi skema `valuechain` |
| 5.2 | Pabrik olahan & tahap nilai |
| 5.3 | Lot dengan aturan `qtyKeluar ≤ qtyMasuk` + susut |
| 5.4 | Komponen biaya per lot + bukti nota |
| 5.5 | Perhitungan margin (versi metode, jejak perhitungan) |
| 5.6 | Tampilan rantai nilai di admin (tahap → lot → biaya → margin) |
| 5.7 | Pemeriksaan integritas: susut > ambang, biaya tanpa bukti, margin tidak terhitung |
| 5.8 | Pengujian rekonsiliasi biaya (Σ komponen = total biaya lot) |

**Gerbang:** margin dihitung dari data; seluruh lot lulus pemeriksaan susut atau punya temuan terbuka yang ditindak.

## Sprint 6 — Marketplace (2 minggu)

**Tujuan:** Perdagangan lokal berjalan: stok konsisten, pembayaran terverifikasi.

| ID | Pekerjaan |
|---|---|
| 6.1 | Migrasi skema `commerce` |
| 6.2 | Penjual + alur verifikasi |
| 6.3 | Katalog produk + gambar + kategori |
| 6.4 | Stok: gerbang transaksional + `inventory_movement` wajib |
| 6.5 | Pesanan idempoten + status berurutan + pembatalan mengembalikan stok |
| 6.6 | Pembayaran: integrasi gateway + webhook bertanda tangan + **verifikasi server** |
| 6.7 | Pengiriman (kurir, resi, status) |
| 6.8 | UI: katalog, keranjang, pesanan (Android & web), halaman admin pesanan |
| 6.9 | Pemeriksaan integritas: stok ≠ Σ mutasi, total ≠ Σ item, pembayaran sukses tanpa status pesanan |
| 6.10 | Pengujian: integrasi, rekonsiliasi harian, beban (50 req/detik) |

**Gerbang:** 0 selisih stok pada uji; 0 pesanan ganda pada klik ulang; pembayaran hanya dari server.

## Sprint 7 — Pariwisata (2 minggu)

**Tujuan:** Destinasi, reservasi, dan statistik kunjungan bersumber.

| ID | Pekerjaan |
|---|---|
| 7.1 | Migrasi skema `tourism` |
| 7.2 | Destinasi (lokasi, biaya masuk, jam buka) + verifikasi |
| 7.3 | Paket wisata + kapasitas |
| 7.4 | Reservasi idempoten + pembayaran terverifikasi + pembatalan mengembalikan kapasitas |
| 7.5 | Tinjauan hanya dari reservasi selesai |
| 7.6 | Statistik kunjungan **wajib bukti** |
| 7.7 | UI: daftar destinasi, detail, reservasi, kode booking (Android & web) |
| 7.8 | Pemeriksaan integritas: kapasitas minus, tinjauan tanpa reservasi, kunjungan tanpa bukti |
| 7.9 | Pengujian integrasi, rekonsiliasi kapasitas |

**Gerbang:** kapasitas selalu cocok; seluruh kunjungan bersumber; tinjauan sah.

## Sprint 8 — Warisan & Investasi (2 minggu)

**Tujuan:** Arsip budaya terlindungi & peluang investasi kredibel.

| ID | Pekerjaan |
|---|---|
| 8.1 | Migrasi skema `heritage` & `investment` |
| 8.2 | Situs, artefak, acara budaya + tampilan peta |
| 8.3 | Arsip dokumen (hash + bukti + retensi) |
| 8.4 | Peluang investasi: draf → verifikasi → terbit |
| 8.5 | Investor + pernyataan minat (1 per peluang) |
| 8.6 | Proyek investasi + anggaran |
| 8.7 | UI publik: Warisan Budaya & Peluang Investasi |
| 8.8 | Pemeriksaan integritas: peluang terbit tanpa verifikasi, arsip tanpa hash, minat ganda |
| 8.9 | Pengujian integrasi & keamanan (akses data terbatas) |

**Gerbang:** hanya peluang terverifikasi yang tampil; seluruh arsip ber-hash.

## Sprint 9 — Kecerdasan & Integritas (2 minggu)

**Tujuan:** Analitik regional penuh + 8 mesin integritas berjalan pada data nyata.

| ID | Pekerjaan |
|---|---|
| 9.1 | KPI daerah + laporan dari snapshot indikator + ekspor bersumber |
| 9.2 | Laporan & grafik data daerah (web + admin) |
| 9.3 | **DLE**: pencatatan `lineage_edge` pada setiap turunan data + penelusuran |
| 9.4 | **TIE**: total pesanan, status pembayaran, kapasitas paket |
| 9.5 | **REC**: rekonsiliasi harian stok, pembayaran vs pesanan, kunjungan vs reservasi |
| 9.6 | **EAE**: rantai hash audit, laporan tanpa bukti |
| 9.7 | **RVE**: aturan risiko (harga liar, mutu rendah, rentang biaya) |
| 9.8 | **DEP**: rujukan polymorphic, entitas terbit bergantung data induk |
| 9.9 | **RIE**: verifikasi cadangan + uji pemulihan terjadwal |
| 9.10 | Dasbor Integritas: temuan, filter, tindak lanjut, ekspor (semua angka dari pemeriksaan nyata) |
| 9.11 | Pengujian integritas & rekonsiliasi penuh + laporan |

**Gerbang:** 8 mesin aktif; setiap temuan punya aturan, sumber, waktu, rekomendasi; 0 temuan kritis terbuka tanpa rencana.

## Sprint 10 — Pengerasan (2 minggu)

**Tujuan:** Keamanan, kinerja, ketahanan, dan pemulihan lulus uji.

| ID | Pekerjaan |
|---|---|
| 10.1 | Penguji keamanan: OWASP Top 10, RBAC & cakupan, MFA, rate limit, unggahan |
| 10.2 | Privasi: enkripsi data pribadi, pencatatan akses, retensi |
| 10.3 | Uji beban (500 pengguna bersamaan), stres, skalabilitas, ketahanan 1 jam |
| 10.4 | Uji backup & pemulihan (RPO ≤ 24 jam, RTO ≤ 4 jam) terdokumentasi |
| 10.5 | Uji sinkronisasi luring skenario berat (30 hari antrean) |
| 10.6 | Perbaikan temuan + verifikasi ulang |
| 10.7 | Aksesibilitas & uji pengguna (petani, UMKM, admin) |
| 10.8 | Dokumentasi pengguna & operasional Bahasa Indonesia |

**Gerbang RILIS:** 0 celah kritis/tinggi; NFR lulus; uji pemulihan lulus; dokumentasi lengkap.

## Sprint 11 — Rilis (1 minggu)

**Tujuan:** Kandidat rilis final, uji terima pengguna, peluncuran.

| ID | Pekerjaan |
|---|---|
| 11.1 | Pembersihan kode & tinjauan akhir (tidak ada API tanpa pemakai) |
| 11.2 | Uji terima pengguna (UAT) + perbaikan |
| 11.3 | Penyebaran produksi (di luar Docker Desktop) + migrasi terkontrol |
| 11.4 | Pemantauan, peringatan, dan jadwal operasional |
| 11.5 | Catatan rilis + status GO/NO-GO akhir |
| 11.6 | Serah terima & pelatihan pengguna |

**Gerbang akhir:** seluruh kriteria sukses Charter terpenuhi → **RILIS**.

---

## Aturan pelaporan sprint (wajib tiap sprint)

Setiap sprint menghasilkan satu laporan berisi:
1. Daftar pekerjaan (selesai / tertunda / dibatalkan + alasan).
2. Perubahan database (migrasi, tabel, indeks, batasan).
3. Perubahan API (endpoint baru/berubah + kontrak).
4. Perubahan UI (halaman & komponen).
5. Hasil pengujian (jenis, jumlah kasus, lulus/gagal + bukti).
6. Daftar bug (severity, status, apakah ditutup dengan dokumentasi).
7. Hasil pemeriksaan integritas (pemeriksaan dijalankan, temuan, tindak lanjut).
8. Dokumentasi (yang diperbarui).
9. Status **GO / NO-GO** beserta alasannya.

**Status backlog: TUNTAS.** Siap dieksekusi mulai Sprint 1 setelah gerbang Sprint 0 GO.
