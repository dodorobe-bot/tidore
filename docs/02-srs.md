# 02 — Spesifikasi Kebutuhan Perangkat Lunak (SRS)

**Proyek:** TIDORE HUB
**Versi:** 1.0 · **Tanggal:** 9 Desember 2026
**Status:** Tuntas untuk Sprint 0 · **Dasar:** `00-audit-kebutuhan.md`, `01-project-charter.md`
**Konvensi:** Setiap kebutuhan diberi kode (FR-xxx / NFR-xx) dan dipakai untuk penelusuran di backlog & laporan pengujian.

---

## 1. Pendahuluan

### 1.1 Ruang lingkup
SRS ini mendefinisikan seluruh kebutuhan fungsional dan non-fungsional TIDORE HUB: 12 modul bisnis, 8 mesin integritas, tiga aplikasi (Android, web publik, dashboard administrasi), dan backend API.

### 1.2 Istilah
| Istilah | Arti |
|---|---|
| Bukti (evidence) | Berkas/dokumen pendukung yang di-hash SHA-256 dan ditautkan ke entitas |
| Lineage | Jejak asal-usul data: dari laporan → turunan → sumber → bukti |
| Idempotensi | Permintaan yang sama dapat diulang tanpa menghasilkan data ganda |
| Cakupan | Batas akses pengguna: global, wilayah, atau organisasi |
| Verifikator | Peran yang menyetujui/menolak data sebelum dipakai laporan |
| Lot | Satu batch hasil olahan pada rantai nilai pala/cengkeh |
| POKtan | Kelompok tani |

### 1.3 Referensi
- `01-project-charter.md` — tujuan & ruang lingkup
- `03-arsitektur-sistem.md` — batas modul
- `04-erd.md` & `06-data-dictionary.md` — model data
- `07-api-contract.md` — kontrak API
- UU No. 27/2022 tentang Pelindungan Data Pribadi; UU No. 11/2008 (ITE) sebagaimana diubah; PP SPBE.

## 2. Peta menu & fitur (Bahasa Indonesia)

### 2.1 Aplikasi Android (pengguna lapangan)
| Menu utama | Isi | Fitur |
|---|---|---|
| Beranda | Ringkasan harga, cuaca singkat, notifikasi | Pintasan cepat, status sinkronisasi |
| Catatan Lapangan | Input panen, perawatan, pemupukan, hama | Simpan offline, antrean kirim, riwayat |
| Harga Komoditas | Harga pala & cengkeh per wilayah | Perbandingan wilayah, riwayat harga, sumber data |
| Pasar Lokal | Katalog produk UMKM | Cari produk, keranjang, pesanan, status pembayaran |
| Destinasi Wisata | Daftar destinasi & paket | Cari, detail, reservasi, kode booking |
| Peta | Peta wilayah, lahan, destinasi | Zoom, filter layer, lokasi saya |
| Data Daerah | Indikator ekonomi & laporan | Grafik, unduh laporan |
| Profil & Akun | Data diri, keamanan, perangkat | Ubah sandi, MFA, keluar dari semua perangkat |
| Notifikasi | Pemberitahuan sistem & transaksi | Tandai sudah dibaca |

### 2.2 Web publik
Beranda · Harga Komoditas · Pasar Lokal · Destinasi Wisata · Peluang Investasi · Data Daerah · Peta · Warisan Budaya · Cari & Masuk (autentikasi) · Bantuan.

### 2.3 Dashboard administrasi
| Grup menu | Submenu |
|---|---|
| Dasbor | Ringkasan Operasional, Temuan Integritas, Aktivitas Terkini |
| Identitas Pengguna | Pengguna, Peran & Izin, Organisasi, Wilayah, Sesi Aktif |
| Bukti & Dokumen | Pustaka Bukti, Tautan Bukti, Akses & Unduhan |
| Komoditas & Harga | Harga Pasar, Produksi, Prakiraan, Peringatan, Verifikasi Data |
| Rantai Nilai | Pabrik Olahan, Lot Hasil Olahan, Komponen Biaya, Analisis Margin |
| Pertanian | Petani, Kelompok Tani, Lahan, Catatan Lapangan, Sampel Mutu, Sinkronisasi Perangkat |
| Pasar Lokal | Penjual, Produk, Pesanan, Pembayaran, Pengiriman, Penyesuaian Stok |
| Pariwisata | Destinasi, Paket Wisata, Reservasi, Pembayaran, Tinjauan, Statistik Kunjungan |
| Warisan Budaya | Situs Warisan, Artefak, Acara Budaya, Arsip Dokumen |
| Investasi | Peluang Investasi, Investor, Minat Investasi, Proyek |
| Data Daerah | Indikator, Nilai Indikator, Definisi KPI, Laporan Ekonomi |
| Peta | Layer Peta, Fitur Spasial, Impor Berkas Peta |
| Integritas Data | Pemeriksaan, Temuan, Jalur Data (Lineage), Rekonsiliasi, Pemulihan |
| Administrasi Sistem | Konfigurasi Sistem, Pekerjaan Terjadwal, Cadangan & Pemulihan, Kesehatan Sistem, Log Sistem |

> Aturan: **setiap** label menu, tombol, judul halaman, pesan galat, notifikasi, dan konfirmasi dalam Bahasa Indonesia (lihat `08-design-system.md` §7).

---

## 3. Kebutuhan fungsional

### 3.1 Manajemen Identitas (IDM) — FR-IDM

| Kode | Kebutuhan | Kriteria penerimaan |
|---|---|---|
| FR-IDM-01 | Pendaftaran & masuk (login) pengguna dengan sandi kuat | Sandi minimal 12 karakter, ditolak bila termasuk daftar sandi lemah |
| FR-IDM-02 | Hash sandi Argon2id + garam unik | Sandi asli tidak pernah tersimpan; uji dekripsi mustahil |
| FR-IDM-03 | MFA wajib untuk peran berisiko tinggi (Super Admin, Admin Sistem, Verifikator, Auditor) | Login gagal tanpa kode TOTP yang valid |
| FR-IDM-04 | Sesi aman: token akses 15 menit, token segar 30 hari, pencabutan sesi | "Keluar dari semua perangkat" mencabut seluruh sesi |
| FR-IDM-05 | Peran & izin (RBAC) dengan cakupan global/wilayah/organisasi | Akses ditolak melebihi cakupan, dicatat di log audit |
| FR-IDM-06 | Pengelolaan pengguna: buka/tutup akun, kunci setelah 5 gagal login | Akun terkunci hanya dapat dibuka admin berwenang |
| FR-IDM-07 | Log audit setiap perubahan data penting (siapa, apa, kapan, dari mana) | Log hanya-append, tidak dapat diubah/dihapus |
| FR-IDM-08 | Pembatasan laju permintaan (rate limiting) pada login & endpoint sensitif | >10 percobaan/menit → 429 dengan pesan Bahasa Indonesia |

### 3.2 Manajemen Bukti (EVD) — FR-EVD

| Kode | Kebutuhan | Kriteria penerimaan |
|---|---|---|
| FR-EVD-01 | Unggah bukti (PDF, gambar, spreadsheet) maksimum 25 MB | Berkas disimpan di penyimpanan objek, bukan di basis data |
| FR-EVD-02 | Hash SHA-256 unik per berkas | Berkas identik tidak menggandakan baris; perubahan terdeteksi |
| FR-EVD-03 | Tautan bukti ke entitas apa pun (entitas, id, jenis hubungan) | Laporan dapat menelusuri ke buktinya |
| FR-EVD-04 | Klasifikasi sensitivitas: Publik, Internal, Terbatas, Pribadi | Unduhan sesuai klasifikasi; akses Pribadi dicatat per orang |
| FR-EVD-05 | Retensi & penghapusan terjadwal sesuai kebijakan | Penghapusan tercatat di log audit |

### 3.3 Kecerdasan Komoditas Rempah (SPI) — FR-SPI

| Kode | Kebutuhan | Kriteria penerimaan |
|---|---|---|
| FR-SPI-01 | Harga pasar pala & cengkeh per wilayah, tingkat mutu, sumber | Setiap baris harga punya sumber & waktu observasi; duplikat ditolak (unique) |
| FR-SPI-02 | Input harga oleh petugas lapangan & verifikator | Harga belum diverifikasi tidak tampil sebagai harga resmi |
| FR-SPI-03 | Data produksi per wilayah, musim, komoditas | Wajib ada sumber; dapat ditautkan ke bukti |
| FR-SPI-04 | Prakiraan penawaran & permintaan dengan versi model & data dasar | Prakiraan menyebut data sumber dan tingkat keyakinan |
| FR-SPI-05 | Peringatan komoditas (lonjakan harga, kekurangan pasokan) | Peringatan berbasis aturan nyata, dapat diakui & ditindaklanjuti |
| FR-SPI-06 | Riwayat harga & grafik perbandingan antar wilayah | Data dari tabel harga, bukan angka tetap |

### 3.4 Keterhubungan Petani (FCM) — FR-FCM

| Kode | Kebutuhan | Kriteria penerimaan |
|---|---|---|
| FR-FCM-01 | Data petani, kelompok tani, dan lahan (termasuk poligon lahan) | NIK disimpan ter-hash; hanya verifikator yang boleh melihat data terbatas |
| FR-FCM-02 | Catatan lapangan: panen, perawatan, pemupukan, hama | Dapat dibuat **tanpa jaringan**, tersimpan lokal dengan UUID |
| FR-FCM-03 | Antrean sinkronisasi idempoten berbasis `client_uuid` | Pengiriman ulang tidak menggandakan catatan |
| FR-FCM-04 | Penyelesaian konflik (versi, waktu catat, sumber) | Konflik dilaporkan ke pengguna, tidak ditimpa diam-diam |
| FR-FCM-05 | Sampel mutu (grade, kadar air, cacat) per lahan | Terhubung ke lahan & petani; dapat ditautkan bukti |
| FR-FCM-06 | Status sinkronisasi terlihat di aplikasi | Ikon status: Tertunda / Terkirim / Gagal / Konflik |

### 3.5 Mesin Nilai Rempah (SVE) — FR-SVE

| Kode | Kebutuhan | Kriteria penerimaan |
|---|---|---|
| FR-SVE-01 | Lot hasil olahan per tahap (segarkan → kering → sortir → olah → kemas) | Jumlah masuk ≥ jumlah keluar; kehilangan wajib dihitung |
| FR-SVE-02 | Komponen biaya per lot (transportasi, tenaga kerja, kemasan, energi) | Total biaya = jumlah komponen |
| FR-SVE-03 | Analisis margin per tahap dari data lot & biaya nyata | Margin dihitung, bukan ditampilkan tetap; punya jejak perhitungan |
| FR-SVE-04 | Kehilangan (susut) melebihi ambang memicu temuan integritas | Ambang dikonfigurasi; temuan masuk daftar pemeriksaan |

### 3.6 Perdagangan Lokal (LCM) — FR-LCM

| Kode | Kebutuhan | Kriteria penerimaan |
|---|---|---|
| FR-LCM-01 | Penjual terverifikasi (akta/NIB/identitas) dengan status jelas | Status verifikasi tampil ke pembeli |
| FR-LCM-02 | Katalog produk: gambar, satuan, harga, stok, status | Perubahan stok tercatat sebagai mutasi (bukan timpa angka) |
| FR-LCM-03 | Pesanan dengan nomor unik & kunci idempotensi | Pengulangan klik tidak membuat pesanan ganda |
| FR-LCM-04 | Pengurangan stok transaksional saat pesanan dibuat | Stok tidak pernah negatif; pesanan menunggu tidak menghabiskan stok lama |
| FR-LCM-05 | Pembayaran **hanya** sukses setelah verifikasi server/peluang usaha | Status dari server, bukan dari perangkat; bukti bayar ditautkan |
| FR-LCM-06 | Status pesanan: Draf → Menunggu Pembayaran → Dibayar → Dikirim → Selesai / Dibatalkan | Setiap perubahan status tercatat waktu & pelakunya |
| FR-LCM-07 | Pengiriman: kurir, nomor resi, status | Dapat ditelusuri pembeli |
| FR-LCM-08 | Penyesuaian stok oleh admin dengan alasan wajib | Tanpa alasan, penyesuaian ditolak |

### 3.7 Manajemen Pariwisata (TRM) — FR-TRM

| Kode | Kebutuhan | Kriteria penerimaan |
|---|---|---|
| FR-TRM-01 | Destinasi: kategori, lokasi (titik/polygon), biaya masuk, jam buka, status | Tampil di daftar & peta sesuai status "Aktif" |
| FR-TRM-02 | Paket wisata: harga, durasi, kapasitas | Kapasitas berkurang saat reservasi dikonfirmasi |
| FR-TRM-03 | Reservasi dengan kode booking unik & idempotensi | Kode booking dapat dicari; pembatalan mengembalikan kapasitas |
| FR-TRM-04 | Pembayaran reservasi terverifikasi server | Sama seperti FR-LCM-05 |
| FR-TRM-05 | Tinjauan hanya dari reservasi berstatus Selesai | Tanpa reservasi selesai, tinjauan ditolak |
| FR-TRM-06 | Statistik kunjungan per bulan dengan sumber data | Tanpa sumber, statistik tidak dapat disimpan |

### 3.8 Arsip Warisan & Budaya (HCA) — FR-HCA

| Kode | Kebutuhan | Kriteria penerimaan |
|---|---|---|
| FR-HCA-01 | Situs warisan: kategori, tingkat penetapan, lokasi, status | Dapat ditampilkan di peta |
| FR-HCA-02 | Artefak: nama, era, kondisi, lembaga penjaga | Terhubung ke situs |
| FR-HCA-03 | Acara budaya: nama, tanggal, deskripsi, situs | Dapat ditautkan bukti (foto/dokumen) |
| FR-HCA-04 | Dokumen arsip: diunggah, di-hash, ditautkan | Identik dengan FR-EVD-02/03 |

### 3.9 Peluang Investasi (INV) — FR-INV

| Kode | Kebutuhan | Kriteria penerimaan |
|---|---|---|
| FR-INV-01 | Peluang investasi: sektor, wilayah, kebutuhan modal, proyeksi, status | Hanya status "Terbit" yang tampil publik |
| FR-INV-02 | Penulisan & verifikasi peluang sebelum terbit | Tanpa verifikasi, tidak dapat diterbitkan |
| FR-INV-03 | Investor terdaftar & menyatakan minat | Satu minat per peluang per investor (unique) |
| FR-INV-04 | Proyek investasi terhubung ke peluang, anggaran, status | Anggaran berupa desimal, bukan teks |

### 3.10 Kecerdasan Regional (RGI) — FR-RGI

| Kode | Kebutuhan | Kriteria penerimaan |
|---|---|---|
| FR-RGI-01 | Indikator ekonomi (definisi, satuan, frekuensi, sumber) | Kode indikator unik |
| FR-RGI-02 | Nilai indikator per wilayah per periode **wajib** sumber/bukti | Tanpa sumber, penyimpanan ditolak |
| FR-RGI-03 | Definisi KPI daerah dengan rumus & sasaran | Rumus merujuk indikator yang ada |
| FR-RGI-04 | Laporan ekonomi dibuat dari cuplikan (snapshot) indikator | Laporan menyimpan daftar sumbernya; dapat ditelusuri |
| FR-RGI-05 | Ekspor laporan (CSV/PDF) menyertakan metadata sumber | Ekspor tanpa sumber ditolak |

### 3.11 Pemetaan GIS (GIS) — FR-GIS

| Kode | Kebutuhan | Kriteria penerimaan |
|---|---|---|
| FR-GIS-01 | Layer peta: kategori, tipe geometri, gaya, visibilitas | Layer dapat diaktifkan/nonaktifkan |
| FR-GIS-02 | Fitur spasial dengan atribut JSON & geometri (SRID 4326) | Validasi geometri PostGIS sebelum simpan |
| FR-GIS-03 | Impor berkas GeoJSON/CSV koordinat dengan laporan sukses/gagal | Jumlah baris sukses & gagal dilaporkan nyata |
| FR-GIS-04 | Hubungan fitur → wilayah (region) | Fitur dapat difilter per wilayah |

### 3.12 Administrasi Sistem (SYS) — FR-SYS

| Kode | Kebutuhan | Kriteria penerimaan |
|---|---|---|
| FR-SYS-01 | Konfigurasi sistem (kunci-nilai) berperingkat akses | Perubahan tercatat di audit |
| FR-SYS-02 | Pekerjaan terjadwal (sinkronisasi, pemeriksaan integritas, cadangan) | Riwayat eksekusi: mulai, selesai, status, pesan |
| FR-SYS-03 | Cadangan basis data & berkas: terenkripsi, ber-hash, teruji | Hasil uji pemulihan tercatat |
| FR-SYS-04 | Kesehatan sistem (basis data, Redis, penyimpanan, pekerjaan) | Pemeriksaan nyata, bukan angka tetap |

### 3.13 Mesin Integritas (INTEG) — FR-INTEG

Setiap mesin menghasilkan **temuan** dengan: kode pemeriksaan, aturan pemeriksaan, hasil (lulus/gagal), tingkat keparahan (Informasi/Rendah/Sedang/Tinggi/Kritis), sumber kesalahan (tabel & baris), waktu pemeriksaan, dan rekomendasi perbaikan.

| Kode | Mesin | Contoh aturan nyata |
|---|---|---|
| FR-INTEG-01 | Integritas Data (DIE) | Relasi yatim: `order_item` tanpa `product`; kolom wajib kosong |
| FR-INTEG-02 | Integritas Jalur Data (DLE) | Setiap baris laporan punya rantai ke indikator sumber → bukti |
| FR-INTEG-03 | Integritas Transaksi (TIE) | Total pesanan = Σ item; pembayaran sukses tetapi pesanan belum "Dibayar" |
| FR-INTEG-04 | Rekonsiliasi (REC) | Saldo stok terhitung = Σ mutasi; kunjungan destinasi vs reservasi |
| FR-INTEG-05 | Bukti & Audit (EAE) | Log audit berantai hash; laporan tanpa bukti |
| FR-INTEG-06 | Risiko & Validasi (RVE) | Harga > 30% dari median wilayah → temuan "Tinggi" |
| FR-INTEG-07 | Dependensi (DEP) | Entitas terbit bergantung pada data induk yang valid & terverifikasi |
| FR-INTEG-08 | Pemulihan (RIE) | Cadangan terakhir dapat diverifikasi hash & pernah diuji pulih |

**FR-INTEG-09:** Semua temuan dapat dilihat, difilter (mesin, keparahan, status, periode), ditindaklanjuti (diselesaikan dengan catatan), dan diekspor.
**FR-INTEG-10:** Tidak ada angka pada dashboard integritas yang berasal dari simulasi — setiap angka berasal dari pemeriksaan yang dijalankan pada data nyata.

## 4. Kebutuhan antarmuka (ringkas)

- **FR-UI-01:** Seluruh teks dalam Bahasa Indonesia (lihat §2 peta menu).
- **FR-UI-02:** Tampilan responsif: 360 px (Android) hingga 1440 px (desktop).
- **FR-UI-03:** Mode aksesibilitas: kontras memadai, ukuran teks dapat dinaikkan 125%, navigasi keyboard penuh di web.
- **FR-UI-04:** Status muat, kosong, galat, dan offline selalu memiliki pesan jelas dalam Bahasa Indonesia.
- **FR-UI-05:** Formulir menampilkan validasi per lapangan (di bawah lapangan) dan mencegah pengiriman saat tidak valid.

## 5. Kebutuhan non-fungsional

| Kode | Kebutuhan | Target |
|---|---|---|
| NFR-01 | Ketersediaan | 99,5% per bulan (jalur baca publik) |
| NFR-02 | Waktu respons | p95 ≤ 500 ms baca; ≤ 1,2 s tulis berat |
| NFR-03 | Beban | 500 pengguna bersamaan; 50 req/detik pada puncak uji |
| NFR-04 | Skalabilitas | Mampu menambah 1 instance API tanpa perubahan kode |
| NFR-05 | Penyimpanan offline | ≥ 30 hari catatan lapangan |
| NFR-06 | Sinkronisasi | ≥ 99% catatan tersinkron ≤ 60 detik setelah daring; idempoten |
| NFR-07 | Ketahanan | Bertahan 1 jam beban puncak tanpa kegagalan data |
| NFR-08 | Integritas | 0 relasi yatim, 0 transaksi ganda, stok konsisten pada seluruh pengujian |
| NFR-09 | Keterlacakan | 100% baris laporan punya sumber; 100% bukti punya hash |
| NFR-10 | Keamanan | RBAC + cakupan; MFA peran berisiko tinggi; Argon2id; HTTPS; rate limiting |
| NFR-11 | Privasi | UU PDP: minimisasi, klasifikasi, enkripsi saat diam & transit, pencatatan akses |
| NFR-12 | Pemulihan | RPO ≤ 24 jam; RTO ≤ 4 jam; uji pemulihan tiap sprint hardening |
| NFR-13 | Aksesibilitas | WCAG 2.1 AA |
| NFR-14 | Bahasa | 100% antarmuka, notifikasi, validasi, dan pesan galat Bahasa Indonesia |
| NFR-15 | Kompatibilitas | Android 8+; Chrome/Edge/Firefox/Safari versi 2 tahun terakhir |

## 6. Kebutuhan data

1. Kunci utama selalu UUID (v4) — lihat `04-erd.md` §1.
2. Keuangan: `decimal(18,2)` mata uang IDR; kuantitas: `decimal(15,3)`; koordinat: `geometry` SRID 4326.
3. Waktu selalu `timestamptz` (zona waktu ISO 8601, disimpan UTC).
4. Data master mendukung penghapusan lunak (`deleted_at`); data transaksi tidak dihapus, melainkan dibatalkan dengan status.
5. Setiap tabel penting punya kolom `created_at`, `updated_at`, dan penanggung jawab bila relevan (`created_by`).
6. Audit trail hanya-append; tidak ada `UPDATE`/`DELETE` pada tabel log audit.

## 7. Kebutuhan integrasi

| Integrasi | Cara | Kebutuhan |
|---|---|---|
| Payment gateway | HTTPS, webhook bertanda tangan | Status pembayaran hanya dari verifikasi server (FR-LCM-05) |
| Penyimpanan objek | SDK S3-kompatibel | Unggah presigned, enkripsi at-rest |
| Redis | StackExchange.Redis | Cache baca, antrean pekerjaan, rate limit |
| Surel/SMS notifikasi | SMTP / penyedia SMS | Pengiriman async via outbox |
| Ekspor data | CSV/PDF | Selalu menyertakan metadata sumber |

## 8. Kebutuhan keamanan & kepatuhan

- RBAC dengan cakupan wilayah/organisasi (detail `05-matriks-hak-akses.md`).
- HTTPS wajib, HSTS, cookie `HttpOnly`/`Secure`/`SameSite`.
- Validasi masukan di dua lapis (kontrak DTO + aturan domain); parameterisasi kueri (anti SQL injection).
- Batas laju permintaan pada autentikasi & endpoint publik.
- Enkripsi cadangan; kunci cadangan terpisah dan disimpan terpisah.
- Perlindungan data pribadi: NIK & kontak di-hash/enskripsi, akses dicatat, retensi terjadwal.
- Pengujian keamanan wajib sebelum gerbang Sprint 10.

## 9. Kebutuhan offline & sinkronisasi

1. Seluruh catatan lapangan dibuat dengan UUID di perangkat.
2. Antrean kirim dengan status: Tertunda → Terkirim → Diterima / Ditolak / Konflik.
3. Header `Idempotency-Key` + kolom `client_uuid` (unique) mencegah duplikasi.
4. Setiap catatan membawa `version` dan `recorded_at` (waktu catat di perangkat).
5. Resolusi konflik: bila server memiliki versi lebih baru → status **Konflik** dan pengguna memilih; tidak ada penimpaan diam-diam.
6. **Aturan keras:** keberhasilan pembayaran tidak pernah disimpulkan dari penyimpanan di perangkat — hanya dari respons server.

## 10. Asumsi & dependensi

Lihat `00-audit-kebutuhan.md` §6–7 (A-01…A-06, G-01…G-05). Dependensi: ketersediaan payment gateway, data indikator resmi dari pemerintah kota, dan object storage.

## 11. Penelusuran kebutuhan

| Kebutuhan | Dokumen desain | Sprint | Pengujian |
|---|---|---|---|
| FR-IDM-* | 03, 04, 05, 07 | 1 | Unit, integrasi, keamanan |
| FR-EVD-* | 04, 07 | 1 | Unit, integrasi, integritas |
| FR-SPI-* | 04, 07 | 3 | Unit, integrasi, integritas |
| FR-FCM-* | 03 (sinkronisasi), 07 | 4 | Unit, integrasi, **sinkronisasi offline** |
| FR-SVE-* | 04, 07 | 5 | Unit, integrasi, rekonsiliasi |
| FR-LCM-* | 04, 07 | 6 | Unit, integrasi, rekonsiliasi, beban |
| FR-TRM-* | 04, 07 | 7 | Unit, integrasi, rekonsiliasi |
| FR-HCA-* | 04, 07 | 8 | Unit, integrasi |
| FR-INV-* | 04, 07 | 8 | Unit, integrasi |
| FR-RGI-* | 04, 07 | 9 | Unit, integrasi, integritas (lineage) |
| FR-GIS-* | 04, 07 | 2 | Unit, integrasi, spasial |
| FR-SYS-* | 03, 07 | 1 & 10 | Integrasi, **backup & pemulihan** |
| FR-INTEG-* | 03, 04, 07 | 1 (fondasi) & 9 (penuh) | Unit, integrasi, integritas, rekonsiliasi |
| NFR-* | 03, 08, 10 | 10 | Beban, ketahanan, skalabilitas, keamanan |

**Status SRS: TUNTAS.** Siap dipakai sebagai dasar backlog Sprint 0–11.
