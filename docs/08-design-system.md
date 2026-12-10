# 08 — Sistem Desain (Design System)

**Proyek:** TIDORE HUB
**Versi:** 1.0 · **Tanggal:** 9 Desember 2026
**Status:** Tuntas untuk Sprint 0 · **Pendamping:** `02-srs.md` §2 & §4 (peta menu, kebutuhan antarmuka)
**Prinsip:** Modern, profesional, responsif, mudah dipakai petani maupun masyarakat umum — **seluruh teks dalam Bahasa Indonesia**.

---

## 1. Prinsip desain

1. **Jelas lebih dulu** — satu layar satu tujuan; istilah teknis dihindari.
2. **Dapat dipercaya** — setiap angka menampilkan sumber & waktu; tanpa angka hiasan.
3. **Ramah jaringan lemah** — indikator status jaringan & sinkronisasi selalu terlihat di aplikasi Android.
4. **Dapat diakses semua orang** — kontras memadai, teks besar tersedia, target sentuh ≥ 44 px.
5. **Konsisten** — komponen yang sama dipakai ulang; tidak ada tombol "sebagai hiasan".

## 2. Token warna

| Token | Nilai | Pemakaian |
|---|---|---|
| `--warna-utama` | `#0F6B4F` (hijau Tidore) | Tombol utama, tautan, ikon aktif |
| `--warna-utama-gelap` | `#0A4D39` | Arahkan kursor, status tekan |
| `--warna-aksen` | `#E8A317` (kuning pala) | Sorotan, badge penting |
| `--warna-kritis` | `#C62828` | Galat, hapus, temuan kritis |
| `--warna-peringatan` | `#ED6C02` | Peringatan, temuan tinggi |
| `--warna-sukses` | `#2E7D32` | Berhasil, terverifikasi |
| `--warna-informasi` | `#0288D1` | Informasi, tautan sekunder |
| `--warna-teks` | `#1A1A1A` | Teks utama |
| `--warna-teks-redup` | `#5F6368` | Keterangan, metadata |
| `--warna-latar` | `#F7F9F8` | Latar aplikasi |
| `--warna-kartu` | `#FFFFFF` | Kartu, panel |
| `--warna-garis` | `#E0E4E2` | Pemisah, bingkai |
| `--warna-fokus` | `#0F6B4F` (outline 2 px) | Indikator fokus keyboard |

Aturan: rasio kontras teks ≥ 4,5:1 (WCAG AA); warna **tidak pernah** menjadi satu-satunya penanda status — selalu disertai ikon/teks.

## 3. Tipografi

| Elemen | Ukuran | Berat |
|---|---|---|
| Judul halaman (H1) | 28 px / 34 px | 700 |
| Subjudul (H2) | 22 px | 700 |
| Judul kartu (H3) | 17 px | 600 |
| Teks isi | 16 px | 400 |
| Teks kecil (metadata) | 13 px | 400 |
| Angka besar (metrik) | 32 px | 700, `font-variant-numeric: tabular-nums` |

- Font: **Inter** (Latin) + **Noto Sans** (fallback); angka selalu tabular agar kolom rapi.
- Baris minimum 1,5 untuk teks isi; lebar baca maksimum 70 karakter.
- Ukuran teks dapat dinaikkan hingga 125% tanpa merusak tata letak.

## 4. Jarak, bentuk, & elevasi

| Token | Nilai |
|---|---|
| Skala jarak | 4, 8, 12, 16, 24, 32, 48 px |
| Radius kartu | 12 px |
| Radius tombol | 8 px |
| Radius input | 8 px |
| Bayangan kartu | `0 1px 3px rgba(16,24,40,.08)` |
| Target sentuh minimum | 44 × 44 px |

## 5. Komponen inti

| Komponen | Varian kunci | Aturan |
|---|---|---|
| Tombol | Utama, sekunder, teks, berbahaya | Satu tombol utama per layar; label kerja (`Menyimpan…`) saat proses |
| Input | Teks, angka, tanggal, pilihan, unggah, cari | Label di atas; galat di bawah lapangan; tanda `*` untuk wajib |
| Kartu | Data, produk, destinasi, temuan | Selalu menampilkan sumber/waktu bila berisi angka |
| Tabel | Daftar data | Urut, saring, paginasi; kolom angka rata kanan |
| Lencana (badge) | Status | Warna + teks: `Terverifikasi`, `Menunggu`, `Konflik`, `Kritis` |
| Notifikasi (snackbar) | Sukses, info, peringatan, galat | Tampil 4 detik; punya tombol `Tutup` |
| Dialog konfirmasi | Aksi berisiko | Wajib menyebut akibat (mis. `Pesanan akan dibatalkan dan stok dikembalikan.`) |
| Navigasi | Bawah (Android), samping (web admin) | Maksimal 5 butir di bawah |
| Peta | Layer, penanda, gelembung info | Selalu ada daftar teks sebagai alternatif peta |
| Grafik | Garis, batang, donat | Wajib sumbu berlabel + sumber data di bawah grafik |
| Status jaringan | Daring, luring, sinkronisasi | Pita status tetap di atas layar Android |
| Kerangka muat (skeleton) | Daftar & kartu | Dipakai saat memuat; bukan layar kosong |

**Tombol tanpa fungsi tidak boleh ada.** Bila fitur belum siap, tombol tidak ditampilkan (bukan dinonaktifkan tanpa keterangan).

## 6. Tata letak & responsivitas

| Lebar | Perilaku |
|---|---|
| 360–767 px (Android) | Satu kolom, navigasi bawah, tabel menjadi kartu |
| 768–1023 px (tablet) | Dua kolom, navigasi samping dapat dilipat |
| 1024–1439 px (desktop) | Konten maksimum 1200 px, samping terbuka |
| ≥ 1440 px | Konten tetap 1200 px (jangan terlalu lebar) |

Prinsip: tidak ada halaman yang perlu digeser ke samping pada lebar 360 px.

## 7. Aturan Bahasa Indonesia

### 7.1 Suara (tone)
Sopan, jelas, membumi, tanpa jargon. Sapa pengguna dengan `Anda`. Hindari kata Inggris bila ada padanannya.

### 7.2 Papan nama (glosarium) — wajib konsisten

| Inggris | Indonesia (wajib) |
|---|---|
| Dashboard | Dasbor |
| Login / Sign in | Masuk |
| Logout | Keluar |
| Username / Password | Nama pengguna / Sandi |
| Save / Submit | Simpan / Kirim |
| Cancel | Batal |
| Delete | Hapus |
| Edit | Ubah |
| Search | Cari |
| Filter | Saring |
| Export | Ekspor / Unduh |
| Loading | Memuat… |
| No data | Belum ada data |
| Error | Galat |
| Success | Berhasil |
| Pending | Menunggu |
| Verified | Terverifikasi |
| Order | Pesanan |
| Payment | Pembayaran |
| Booking | Reservasi |
| Product | Produk |
| Farmer | Petani |
| Destination | Destinasi |
| Finding (integrity) | Temuan |
| Reconciliation | Rekonsiliasi |
| Backup | Cadangan |
| Sync | Sinkronisasi |
| Offline / Online | Luring / Daring |

### 7.3 Pola kalimat

| Situasi | Pola | Contoh |
|---|---|---|
| Galat validasi | `{Nama lapangan} {aturan}.` | `Harga harus lebih dari nol.` |
| Galat jaringan | `Tidak dapat terhubung. Periksa koneksi Anda lalu coba lagi.` | |
| Berhasil menyimpan | `Data berhasil disimpan.` | |
| Berhasil sinkron | `3 catatan berhasil dikirim.` | |
| Konflik | `1 catatan bentrok dengan versi terbaru. Pilih tindakan Anda.` | |
| Konfirmasi hapus | `Hapus {objek}? Tindakan ini tidak dapat dibatalkan.` | |
| Kosong | `Belum ada {objek}. Tekan {tombol} untuk menambah.` | |
| Memproses | `Menyimpan…` | |
| Sumber data | `Sumber: {nama sumber} · {waktu}` | |
| Tanpa izin | `Anda tidak memiliki izin untuk melihat halaman ini.` | |
| Sesi berakhir | `Sesi Anda telah berakhir. Silakan masuk kembali.` | |

### 7.4 Angka, tanggal, & mata uang
- Mata uang: `Rp12.500` (titik ribuan, tanpa desimal kecuali perlu).
- Tanggal: `9 Desember 2026`; waktu: `09 Desember 2026, 08.30 WIT`.
- Persentase: `12,5%` (koma desimal).
- Satuan mengikuti data: `kg`, `ha`, `liter`.

## 8. Aksesibilitas

1. Navigasi keyboard penuh di web; urutan fokus logis; penanda fokus terlihat.
2. Semua gambar punya teks alternatif; ikon aksi punya label.
3. Formulir: `<label>` terhubung, galat diumumkan pembaca layar (`aria-live`).
4. Tabel data memakai header semantik; grafik punya ringkasan teks.
5. Dukungan mode gelap menyusul (token siap, bukan prioritas rilis awal).
6. Uji aksesibilitas otomatis (axe) + pemeriksaan manual pada Sprint 10.

## 9. Ikon & citra

- Set ikon: **Material Symbols** (bentuk sederhana, konsisten), ukuran 20/24 px.
- Gambar produk/destinasi: rasio 4:3, kompresi terjaga kualitas, tanpa teks menempel.
- Ilustrasi kosong: gaya garis sederhana dengan warna utama; tanpa klaim berlebihan.
- **Larangan:** ikon tanpa label pada aksi penting; gambar stok yang menyesatkan.

## 10. Penerapan per aplikasi

| Aplikasi | Navigasi utama | Layar kunci |
|---|---|---|
| Android | Beranda, Catatan Lapangan, Harga, Pasar, Lainnya | Masuk, catatan (formulir + status sinkron), detail harga, pesanan, profil |
| Web publik | Beranda, Harga Komoditas, Pasar Lokal, Destinasi, Investasi, Data Daerah, Peta | Daftar, detail, masuk/daftar, bantuan |
| Dashboard admin | 14 grup menu (lihat `02-srs.md` §2.3) | Dasbor, tabel data + formulir, halaman temuan integritas, konfigurasi |

Setiap halaman admin wajib memiliki: judul, sumber data (bila menampilkan angka), waktu terakhir diperbarui, dan status izin pengguna.

## 11. Pengujian desain

- Pemeriksaan konsistensi token & glosarium pada tinjauan antarmuka.
- Uji 360 px tanpa geser samping.
- Uji kontras otomatis.
- Uji tugas pengguna: petani membuat catatan luring → sinkron; admin memverifikasi harga; pembeli menyelesaikan pesanan.

**Status sistem desain: TUNTAS.** Dasar implementasi antarmuka Sprint 1 dan tinjauan kualitas tiap sprint.
