# 01 — Project Charter

**Proyek:** TIDORE HUB — Tidore Economic, Tourism & Innovation Platform
**Versi:** 1.0 · **Tanggal:** 9 Desember 2026
**Status:** Disetujui untuk eksekusi Sprint 0 → Sprint 1

---

## 1. Pernyataan masalah

Kota Tidore Kepulauan memiliki potensi ekonomi kuat (pariwisata, pala & cengkeh, UMKM, budaya, investasi) namun datanya tersebar, tidak bersumber, tidak terhubung, dan tidak dapat dipercaya untuk pengambilan keputusan. Akibatnya: petani kehilangan daya tawar, UMKM tanpa kanal terverifikasi, laporan daerah tanpa jejak, dan peluang investasi menguap.

## 2. Pernyataan tujuan

Membangun **satu ekosistem digital terpadu** yang menyatukan data ekonomi, pariwisata, pertanian, UMKM, warisan budaya, dan investasi Kota Tidore — dengan jaminan integritas data, keamanan, dan keterlacakan penuh — agar masyarakat dan pemerintah daerah dapat mengambil keputusan berbasis bukti.

## 3. Tujuan terukur

| ID | Tujuan | Indikator keberhasilan | Tenggat |
|---|---|---|---|
| O-1 | Satu sumber data ekonomi daerah | ≥ 90% indikator laporan memiliki sumber & bukti tercatat | Sprint 11 |
| O-2 | Digitalisasi petani | ≥ 500 petani terdaftar, ≥ 5.000 catatan lapangan tersinkron | Sprint 11 |
| O-3 | Marketplace lokal hidup | ≥ 150 produk aktif, ≥ 50 pesanan terverifikasi pembayarannya | Sprint 11 |
| O-4 | Pariwisata terhubung bukti | ≥ 20 destinasi, ≥ 100 reservasi, statistik kunjungan bersumber | Sprint 11 |
| O-5 | Integritas terjaga | 0 temuan severity kritis terbuka saat rilis; rekonsiliasi harian lulus | Sprint 11 |
| O-6 | Keamanan | 0 celah kritis/tinggi pada pengujian keamanan Sprint 10 | Sprint 10 |

## 4. Ruang lingkup

### 4.1 Termasuk dalam ruang lingkup

- 12 modul bisnis: Spice Intelligence, Spice Value Engine, Tourism Management, Local Commerce, Farmer Connect, Heritage & Cultural Archive, Investment Opportunity, Regional Intelligence, GIS Mapping, Identity Management, Evidence Management, System Administration.
- 8 mesin integritas: Data Integrity, Data Lineage, Transaction Integrity, Reconciliation, Evidence & Audit, Risk & Validation, Dependency, Recovery Integrity.
- Aplikasi Android (React Native), web publik, dashboard admin (React).
- Backend ASP.NET Core, PostgreSQL + PostGIS, EF Core, Redis, object storage.
- Offline-first untuk pencatatan lapangan.
- Seluruh antarmuka & dokumentasi pengguna dalam Bahasa Indonesia.

### 4.2 Di luar ruang lingkup

- Pembangunan payment gateway sendiri (integrasi pihak ketiga saja).
- Aplikasi iOS, desktop native, smart TV.
- Sistem akuntansi umum & pelaporan pajak.
- Logistik/pengiriman fisik (hanya status & resi).
- Machine learning berat untuk prakiraan (model statistik sederhana & dapat dijelaskan dulu).
- Replikasi basis data lintas wilayah.

## 5. Hasil utama (keluaran proyek)

1. Dokumen fondasi (11 dokumen di `docs/`).
2. Basis data terkontrol: skema, migrasi, indeks, batasan, jejak audit.
3. Backend API termodul dengan OpenAPI publik.
4. Aplikasi Android, web publik, dashboard admin.
5. Laporan pengujian (unit, integrasi, e2e, keamanan, integritas, rekonsiliasi, beban, ketahanan, offline, backup-recovery).
6. Dokumentasi pengguna & operasional Bahasa Indonesia.
7. Paket rilis + catatan versi + status GO/NO-GO.

## 6. Tonggak Penting (Milestone)

| Sprint | Fase (urutan blueprint) | Durasi | Keluaran utama | Gerbang |
|---|---|---|---|---|
| 0 | Penemuan Kebutuhan (Discovery) | 1 minggu | 11 dokumen fondasi, konsistensi terverifikasi | GO/NO-GO Sprint 1 |
| 1 | Fondasi Inti (Core Foundation) | 2 minggu | Kerangka aplikasi, Identity, Evidence dasar, Audit, Auth+MFA, RBAC, CI, migrasi | GO/NO-GO |
| 2 | Regional & GIS (Wilayah & Pemetaan) | 2 minggu | Region, indikator dasar, layer & fitur PostGIS | GO/NO-GO |
| 3 | Spice Intelligence | 2 minggu | Harga, produksi, prakiraan, peringatan | GO/NO-GO |
| 4 | Farmer Connect | 2 minggu | Petani, lahan, catatan offline + sinkronisasi | GO/NO-GO |
| 5 | Spice Value | 2 minggu | Lot, biaya, margin hilirisasi | GO/NO-GO |
| 6 | Marketplace | 2 minggu | Penjual, produk, stok, pesanan, pembayaran, pengiriman | GO/NO-GO |
| 7 | Tourism | 2 minggu | Destinasi, paket, reservasi, tinjauan, statistik | GO/NO-GO |
| 8 | Heritage & Investment | 2 minggu | Situs, arsip, peluang investasi, minat investor | GO/NO-GO |
| 9 | Intelligence & Integrity | 2 minggu | Analitik regional penuh + 8 mesin integritas | GO/NO-GO |
| 10 | Hardening | 2 minggu | Keamanan, beban, ketahanan, backup & pemulihan, offline penuh | GO/NO-GO RILIS |
| 11 | Release | 1 minggu | RC, UAT, dokumentasi, peluncuran | RILIS |

Total estimasi: **±22 minggu** (12 tim-persona lintas peran; lihat §8 RACI).

## 7. Kriteria sukses

1. Seluruh gerbang sprint berstatus **GO**; tidak ada NO-GO yang ditutup tanpa perbaikan terdokumentasi.
2. NFR-08 terpenuhi: 0 relasi yatim, 0 duplikasi transaksi, stok konsisten pada seluruh pengujian rekonsiliasi.
3. 100% laporan yang dihasilkan sistem memiliki jejak sumber (lineage) dan bukti bila wajib.
4. Lulus seluruh jenis pengujian pada `10-strategi-pengujian.md` dengan bukti tersimpan.
5. Pengguna uji (petani, UMKM, admin) menyelesaikan tugas utama tanpa bantuan dengan kepuasan ≥ 3,5/5.

## 8. Tanggung Jawab (RACI, ringkas)

| Kerjaan | Sponsor (STK-01) | Product Owner | Architect | Backend | Frontend/Mobile | DBA/GIS | QA | Security |
|---|---|---|---|---|---|---|---|---|
| Dokumen fondasi | I | A | R | C | C | C | C | C |
| Desain basis data | I | C | A | C | I | R | C | C |
| Implementasi modul | I | A | C | R | R | C | C | C |
| Integritas & rekonsiliasi | I | C | A | R | I | R | R | C |
| Pengujian & bukti | I | A | C | C | C | C | R | C |
| Keamanan & privasi | I | C | C | C | C | I | C | R |
| Keputusan GO/NO-GO | A | R | C | C | C | C | R | C |

R = bertanggung jawab, A = akuntabel, C = dikonsultasi, I = diberi tahu.

## 9. Risiko utama proyek

Lihat `00-audit-kebutuhan.md` §8. Risiko yang dipantau pada level proyek: R-01 (adopsi), R-03 (privasi), R-05 (kepercayaan laporan), R-06 (kapasitas sprint). Setiap risiko dipantau pada rapat mingguan dan ditinjau kembali di setiap gerbang sprint.

## 10. Anggaran & sumber daya (indikatif)

| Sumber daya | Alokasi |
|---|---|
| Product Owner / Analis | 1 orang, penuh waktu |
| Principal Architect | 1 orang, 50% |
| Backend engineer | 2 orang |
| Frontend web | 1 orang |
| Mobile engineer | 1 orang |
| DBA/GIS engineer | 1 orang |
| QA lead + engineer | 2 orang |
| Security engineer | 1 orang, 30% (lebih tinggi di Sprint 10) |
| Infrastruktur | 1 server aplikasi, 1 server DB (HA sederhana), object storage, Redis |

## 11. Aturan keputusan

- Perubahan ruang lingkup besar (menambah/menghapus modul, mengubah struktur inti) **wajib** berupa dokumen perubahan yang disetujui sponsor, lalu diperbarui ke SRS, ERD, dan backlog.
- Keputusan desain dicatat sebagai ADR di `03-arsitektur-sistem.md`.
- Tidak ada sprint yang dinyatakan GO tanpa laporan pengujian dan pemeriksaan integritas.

## 12. Persetujuan

| Peran | Nama | Tanggal | Tanda tangan |
|---|---|---|---|
| Sponsor | _(STK-01)_ | | |
| Product Owner | | | |
| Principal Architect | | | |
| QA Lead | | | |
| Security Engineer | | | |

**Status Charter: DISETUJUI untuk eksekusi.**
