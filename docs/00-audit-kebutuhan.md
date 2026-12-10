# 00 — Audit Kebutuhan

**Proyek:** TIDORE HUB — Tidore Economic, Tourism & Innovation Platform
**Tanggal:** 9 Desember 2026
**Status:** Tuntas untuk Sprint 0
**Penanggung jawab:** Principal Software Architect

---

## 1. Tujuan audit

Audit ini memetakan seluruh kebutuhan bisnis menjadi kebutuhan perangkat lunak yang dapat diverifikasi, mengidentifikasi gap, asumsi, dan risiko, serta menjadi dasar bagi SRS (`02-srs.md`), ERD (`04-erd.md`), dan Sprint Backlog (`09-sprint-backlog.md`).

## 2. Pemangku kepentingan

| ID | Pemangku kepentingan | Peran | Kebutuhan utama |
|---|---|---|---|
| STK-01 | Pemerintah Kota Tidore Kepulauan | Sponsor & regulator | Data ekonomi daerah terpercaya, laporan berbasis sumber |
| STK-02 | Dinas terkait (Pariwisata, Pertanian/Perkebunan, Koperasi & UMKM, Kominfo) | Pengguna & verifikator | Input data resmi, verifikasi, ekspor laporan |
| STK-03 | Petani & kelompok tani (POKtan) | Pengguna lapangan | Pencatatan offline, riwayat panen, akses harga |
| STK-04 | UMKM & penjual lokal | Pengguna marketplace | Katalog produk, pesanan, pembayaran terverifikasi |
| STK-05 | Pengelola destinasi & pelaku budaya | Pengguna pariwisata & warisan | Kelola destinasi, paket, reservasi, arsip |
| STK-06 | Investor & calon investor | Pengguna eksternal | Peluang investasi kredibel dengan data pendukung |
| STK-07 | Analis regional | Pengguna analitik | Indikator, korelasi, laporan bersumber |
| STK-08 | Auditor internal & eksternal | Peninjau | Jejak audit tak terhapus, temuan integritas, rekonsiliasi |
| STK-09 | Admin sistem | Operator | Konfigurasi, backup, kontrol akses, pemantauan |
| STK-10 | Masyarakat umum | Pengguna publik | Informasi terbuka: harga, destinasi, peluang investasi |

## 3. Konteks bisnis

### 3.1 Masalah yang diselesaikan

| ID | Masalah | Dampak | Solusi dalam TIDORE HUB |
|---|---|---|---|
| P-01 | Data harga pala & cengkeh tersebar, tidak seragam, rawan selisih | Petani dirugikan, kebijakan sulit | Spice Intelligence + survei bersumber & bukti |
| P-02 | Rantai nilai hilirisasi tidak terukur (margin hilang tak terlihat) | Nilai tambah turun | Spice Value Engine (lot, biaya, margin nyata) |
| P-03 | Pencatatan petani manual, hilang, tidak bisa diulang | Data panen tidak konsisten | Farmer Connect + antrean offline idempoten |
| P-04 | UMKM tidak punya kanal terverifikasi | Penjualan terbatas | Local Commerce dengan penjual terverifikasi |
| P-05 | Data pariwisata tidak terhubung dengan bukti kunjungan | Laporan wisata meragukan | Tourism + visitor stat bersumber |
| P-06 | Arsip budaya fisik, tidak terdigitalisasi & tidak terlindungi | Kehilangan warisan | Heritage & Cultural Archive + evidence hash |
| P-07 | Peluang investasi tidak terdokumentasi | Minat investasi menguap | Investment Opportunity berbasis data |
| P-08 | Laporan ekonomi daerah tanpa sumber, tanpa jejak | Kepercayaan publik turun | Regional Intelligence + Data Lineage |
| P-09 | Data spasial tidak terkelola | Perencanaan wilayah lemah | GIS Mapping (PostGIS) |
| P-10 | Tidak ada pemeriksaan integritas data berkala | Kesalahan menumpuk tak terdeteksi | 8 Integrity Engine dengan aturan nyata |

### 3.2 Di luar ruang lingkup

- Sistem pembayaran milik bank (payment gateway pihak ketiga hanya diintegrasikan, tidak dibangun ulang).
- Pengiriman fisik/logistik (hanya pencatatan status & nomor resi).
- Aplikasi iOS pada rilis pertama (Android + Web lebih dulu).
- Sistem akuntansi penuh (hanya jejak keuangan internal modul).
- Replikasi basis data multi-region.

## 4. Kebutuhan fungsional (ringkas — detail di SRS)

| Kode | Modul | Kebutuhan inti | Prioritas |
|---|---|---|---|
| FR-IDM | Identity Management | Akun, peran, cakupan wilayah/organisasi, MFA, sesi, jejak audit | Wajib |
| FR-EVD | Evidence Management | Unggah bukti, hash SHA-256, tautan ke entitas, kontrol sensitivitas | Wajib |
| FR-RGI | Regional Intelligence | Indikator, nilai indikator bersumber, laporan berbasis snapshot | Wajib |
| FR-GIS | GIS Mapping | Layer, fitur spasial, impor berkas, cakupan wilayah | Wajib |
| FR-SPI | Spice Intelligence | Harga, produksi, prakiraan, peringatan komoditas | Wajib |
| FR-FCM | Farmer Connect | Petani, kelompok, lahan, catatan lapangan offline, sampel mutu | Wajib |
| FR-SVE | Spice Value Engine | Lot hilirisasi, komponen biaya, margin per tahap | Wajib |
| FR-LCM | Local Commerce | Penjual, produk, stok, pesanan, pembayaran terverifikasi, pengiriman | Wajib |
| FR-TRM | Tourism Management | Destinasi, paket, reservasi, pembayaran, tinjauan, statistik | Wajib |
| FR-HCA | Heritage & Cultural Archive | Situs, artefak, acara budaya, dokumen arsip | Wajib |
| FR-INV | Investment Opportunity | Peluang, investor, minat, proyek investasi | Wajib |
| FR-SYS | System Administration | Konfigurasi, pekerjaan terjadwal, backup, kesehatan sistem | Wajib |
| FR-INTEG | Integrity Engine | 8 mesin pemeriksaan dengan aturan, temuan, severity, rekomendasi | Wajib |

## 5. Kebutuhan non-fungsional (ringkas — detail di SRS §7)

| Kode | Kebutuhan | Target |
|---|---|---|
| NFR-01 | Ketersediaan | 99,5% bulanan untuk jalur baca publik |
| NFR-02 | Waktu respons API | p95 ≤ 500 ms (baca), ≤ 1,2 s (tulis berat) |
| NFR-03 | Beban | 500 pengguna aktif bersamaan, 50 permintaan/detik pada beban puncak uji |
| NFR-04 | Skalabilitas | Mampu menambah 1 instance API tanpa perubahan kode |
| NFR-05 | Penyimpanan offline | ≥ 30 hari catatan lapangan tanpa jaringan |
| NFR-06 | Sinkronisasi | ≥ 99% catatan tersinkron dalam 60 detik setelah daring; idempoten |
| NFR-07 | Ketahanan | Bertahan 1 jam beban puncak tanpa kegagalan data |
| NFR-08 | Integritas data | 0 relasi yatim, 0 duplikasi transaksi, stok selalu dapat direkonsiliasi |
| NFR-09 | Penelusuran | 100% baris laporan memiliki sumber (lineage) dan bukti bila wajib |
| NFR-10 | Keamanan | RBAC + cakupan wilayah/organisasi, MFA wajib peran berisiko tinggi, hash Argon2id |
| NFR-11 | Privasi | Kepatuhan UU No. 27/2022 (PDP): klasifikasi, enkripsi, pencatatan akses |
| NFR-12 | Pemulihan | RPO ≤ 24 jam, RTO ≤ 4 jam, uji pemulihan terjadwal |
| NFR-13 | Aksesibilitas | WCAG 2.1 AA, kontras ≥ 4,5:1, navigasi keyboard |
| NFR-14 | Bahasa | Seluruh antarmuka, pesan, dan validasi dalam Bahasa Indonesia |
| NFR-15 | Kompatibilitas | Android 8+; Chrome/Edge/Firefox/Safari versi 2 tahun terakhir |

> Penomoran NFR di atas **identik** dengan `02-srs.md` §5 (SRS adalah sumber otoritatif).

## 6. Asumsi (dugaan yang perlu dikonfirmasi)

| ID | Asumsi | Dampak bila salah |
|---|---|---|
| A-01 | Pengguna target memiliki perangkat Android 8+ dan jaringan seluler tidak stabil | Desain offline wajib, bukan fitur tambahan |
| A-02 | Pemerintah kota menyediakan data indikator resmi secara berkala | Sumber laporan berkurang, perlu sumber alternatif |
| A-03 | Payment gateway tersedia (midtrans/QRIS/sejenis) untuk rilis awal | Mode manual verifikasi (bukti transfer) harus disiapkan |
| A-04 | Satu instance server utama + 1 pendamping di awal | Arsitektur harus mudah dipecah nanti |
| A-05 | Seluruh dokumen & komunikasi resmi menggunakan Bahasa Indonesia | Terminologi harus distandarisasi sejak awal |
| A-06 | Object storage (S3/MinIO) tersedia untuk dokumen | Evidence tidak dapat di-hash & disimpan aman |

## 7. Gap & ketidakpastian

| ID | Kesenjangan | Status | Rencana |
|---|---|---|---|
| G-01 | Kebijakan retur marketplace belum ditetapkan | Terbuka | Sprint 6, putuskan bersama Dinas Koperasi |
| G-02 | Standar data pariwisata nasional (VRI/destinasi) | Terbuka | Sprint 7, selaraskan dengan Kemenparekraf |
| G-03 | Klasifikasi mutu pala/cengkeh resmi daerah | Terbuka | Sprint 3, validasi bersama Dinas Pertanian |
| G-04 | Ketentuan MFA untuk peran publik/investor | Terbuka | Sprint 1, keputusan security review |
| G-05 | Retensi dokumen bukti & data pribadi | Terbuka | Sprint 1, tetapkan bersama pejabat data |

## 8. Risiko awal

| ID | Risiko | Probabilitas | Dampak | Mitigasi |
|---|---|---|---|---|
| R-01 | Adopsi petani rendah karena kendala jaringan | Sedang | Tinggi | Offline-first, UI sederhana, pendampingan |
| R-02 | Data harga tidak konsisten antar sumber | Tinggi | Sedang | Sumber & bukti wajib, engine validasi risiko |
| R-03 | Pelanggaran data pribadi | Rendah | Sangat tinggi | Enkripsi, minimisasi, audit akses, uji keamanan |
| R-04 | Stok tidak konsisten karena pesanan bersamaan | Sedang | Tinggi | Gerbang stok transaksional + rekonsiliasi harian |
| R-05 | Laporan tidak dipercaya karena tanpa jejak | Sedang | Tinggi | Lineage & evidence wajib, engine pemeriksaan |
| R-06 | Cakupan sprint melebihi kapasitas | Sedang | Sedang | Gerbang GO/NO-GO per sprint, backlog terstruktur |

## 9. Kesimpulan audit

Kebutuhan terpetakan lengkap ke 12 modul bisnis dan 8 mesin integritas. Tidak ada kebutuhan wajib yang tidak dapat diwujudkan dalam batas platform yang ditetapkan. Tujuh ketidakpastian (G-01…G-07 → lihat §6–7) ditutup pada sprint yang ditentukan dan **tidak menghalangi Sprint 1**.

**Status audit: LULUS.** Lanjut ke Project Charter.
