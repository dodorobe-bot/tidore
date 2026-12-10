# 05 — Matriks Hak Akses (RBAC + Cakupan)

**Proyek:** TIDORE HUB
**Versi:** 1.0 · **Tanggal:** 9 Desember 2026
**Status:** Tuntas untuk Sprint 0 · **Pendamping:** `02-srs.md` §3.1, `04-erd.md` skema `identity`
**Prinsip:** Izin paling minim yang diperlukan (least privilege), cakupan tegas (global / wilayah / organisasi), setiap penolakan & perubahan akses tercatat di audit.

---

## 1. Cara kerja otorisasi

1. **Peran (role)** membawa **izin (permission)** berkode `{modul}.{aksi}`.
2. **Penugasan (user_role)** menempelkan peran ke pengguna **bersama cakupan** (`org_id` dan/atau `region_id`).
3. Pada setiap permintaan API: periksa izin modul → periksa cakupan entitas terhadap cakupan pengguna → tolak bila di luar cakupan (HTTP 403) **dan catat ke audit**.
4. Cakupan **global** berlaku untuk seluruh data; cakupan **wilayah** berlaku untuk wilayah tersebut dan seluruh wilayah turunannya; cakupan **organisasi** hanya untuk data organisasi itu.

### 1.1 Level akses

| Simbol | Nama | Arti |
|---|---|---|
| `—` | Tanpa akses | Permintaan ditolak 403 |
| `R` | Baca | Melihat daftar & detail |
| `W` | Tulis | Membuat/mengubah data (belum tentu resmi) |
| `V` | Verifikasi | Menyetujui/menolak data agar menjadi resmi |
| `M` | Kelola | Mengelola penuh termasuk penghapusan lunak & publikasi |
| `X` | Ekspor | Mengunduh/mengekspor data |

## 2. Daftar peran

| Kode peran | Nama (Bahasa Indonesia) | Cakupan bawaan | MFA | Keterangan |
|---|---|---|---|---|
| `SUPER_ADMIN` | Super Admin | Global | Wajib | Pemilik sistem; akses penuh; dipantau |
| `SYS_ADMIN` | Admin Sistem | Global | Wajib | Konfigurasi, pekerjaan, cadangan |
| `REGION_ADMIN` | Admin Wilayah | Wilayah | Wajib | Mengelola data satu wilayah |
| `DATA_VERIFIER` | Verifikator Data | Global/Wilayah | Wajib | Menyetujui harga, indikator, laporan |
| `ANALYST` | Analis Regional | Global | Disarankan | Membaca & membuat laporan |
| `AUDITOR` | Auditor | Global | Wajib | Hanya baca + menindaklanjuti temuan |
| `FARM_GROUP_LEAD` | Ketua Kelompok Tani | Organisasi | Disarankan | Mengelola anggota & data kelompok |
| `FARMER` | Petani | Organisasi/Wilayah | Opsional | Catatan lapangan milik sendiri |
| `SELLER_OPERATOR` | Operator Penjual | Organisasi | Disarankan | Kelola produk & pesanan toko |
| `TOURISM_OPERATOR` | Operator Pariwisata | Organisasi | Disarankan | Kelola destinasi/paket & reservasi |
| `INVESTOR` | Investor | Organisasi | Disarankan | Melihat peluang & menyatakan minat |
| `PUBLIC_VIEWER` | Pengguna Publik | Global (baca publik) | Opsional | Hanya data yang diterbitkan |

## 3. Katalog izin

| Kelompok | Izin |
|---|---|
| Identitas | `identity.user.view/create/update/manage`, `identity.role.manage`, `identity.org.manage`, `identity.region.manage`, `identity.session.revoke`, `identity.audit.view` |
| Bukti | `evidence.item.view/create/download`, `evidence.link.manage`, `evidence.sensitive.view` |
| Komoditas | `spice.price.view/create/verify`, `spice.production.view/create/verify`, `spice.forecast.view/create`, `spice.alert.view/acknowledge` |
| Rantai nilai | `valuechain.lot.view/create`, `valuechain.cost.view/create`, `valuechain.margin.view`, `valuechain.plant.manage` |
| Petani | `farmer.profile.view/create/update`, `farmer.group.manage`, `farmer.plantation.manage`, `farmer.record.view/create`, `farmer.record.verify`, `farmer.sample.view/create`, `farmer.sync.view` |
| Perdagangan | `commerce.seller.view/create/verify`, `commerce.product.view/create/update`, `commerce.inventory.adjust`, `commerce.order.view/create/update`, `commerce.payment.view/verify`, `commerce.shipment.update`, `commerce.report.view` |
| Pariwisata | `tourism.destination.view/create/update`, `tourism.package.view/create/update`, `tourism.booking.view/create/cancel`, `tourism.payment.verify`, `tourism.review.moderate`, `tourism.visitor.create/verify` |
| Warisan | `heritage.site.view/create/update`, `heritage.artifact.view/create/update`, `heritage.event.view/create`, `heritage.archive.view/create` |
| Investasi | `investment.opportunity.view/create/update/verify/publish`, `investment.investor.view/verify`, `investment.interest.view/create/update`, `investment.project.view/create` |
| Regional | `regional.indicator.view/create`, `regional.value.view/create/verify`, `regional.kpi.view/create`, `regional.report.view/create/publish`, `regional.report.export` |
| Peta | `gis.layer.view/create/update`, `gis.feature.view/create/update`, `gis.import.run` |
| Integritas | `integrity.check.view/run`, `integrity.finding.view/resolve`, `integrity.reconciliation.view/resolve`, `integrity.lineage.view`, `integrity.recovery.view` |
| Sistem | `system.config.view/update`, `system.job.view/run`, `system.backup.view/run/verify`, `system.health.view`, `system.log.view` |

## 4. Matriks hak akses per modul

### 4.1 Administratif & data resmi

| Modul / aksi | SUPER_ADMIN | SYS_ADMIN | REGION_ADMIN | DATA_VERIFIER | ANALYST | AUDITOR |
|---|---|---|---|---|---|---|
| identity.user (kelola) | M | M | R/W (cakupan) | — | — | R |
| identity.role & izin | M | R | — | — | — | R |
| identity.org & region | M | R | R/W (cakupan) | — | R | R |
| identity.audit.view | M | R | R (cakupan) | R | R | R |
| evidence.item | M | R | R | R | R | R |
| evidence.sensitive.view | M | R | R | R | — | R |
| spice.price | M | — | R/W/V | V | R | R |
| spice.production | M | — | R/W/V | V | R | R |
| spice.forecast | M | — | R | W | R/W | R |
| spice.alert | M | — | R/akui | R/akui | R | R |
| valuechain.* | M | — | R/W | V | R | R |
| commerce.seller.verify | M | — | R/V (cakupan) | V | R | R |
| commerce.product | M | — | R | R | R | R |
| commerce.inventory.adjust | M | — | R/W | — | R | R |
| commerce.order/payment | M | — | R | R | R | R |
| commerce.payment.verify | M | — | V (cakupan) | V | R | R |
| tourism.destination/package | M | — | R/W/V | V | R | R |
| tourism.booking/payment | M | — | R | R | R | R |
| tourism.visitor_stat | M | — | R/W | V | R | R |
| heritage.* | M | — | R/W/V | V | R | R |
| investment.opportunity (terbit) | M | — | R/W | V | R | R |
| investment.interest | M | — | R/W | R | R | R |
| regional.indicator/value | M | — | R/W (cakupan) | V | R/W | R |
| regional.report | M | — | R/W | V | R/W/publish | R |
| regional.report.export | X | — | X | X | X | X |
| gis.* | M | — | R/W (cakupan) | R | R/W | R |
| integrity.check/finding | M | R | R | R | R | R/W (tindak lanjut) |
| integrity.reconciliation | M | R | R | R | R | R/W (tindak lanjut) |
| system.config/job/backup | M | M | — | — | — | R |

### 4.2 Pengguna lapangan & eksternal

| Modul / aksi | FARM_GROUP_LEAD | FARMER | SELLER_OPERATOR | TOURISM_OPERATOR | INVESTOR | PUBLIC_VIEWER |
|---|---|---|---|---|---|---|
| farmer.profile | R/W (anggota) | R/W (milik sendiri) | — | — | — | — |
| farmer.group | R/W (kelompok) | R | — | — | — | — |
| farmer.plantation | R/W (anggota) | R/W (milik sendiri) | — | — | — | — |
| farmer.record | R/W (kelompok) | R/W (milik sendiri) | — | — | — | — |
| farmer.sample | R | R (milik sendiri) | — | — | — | — |
| spice.price | R | R | R | R | R | R (terverifikasi) |
| valuechain.lot/margin | R | R | — | — | R | R |
| commerce.product | — | R | R/W (tokonya) | — | R | R (aktif) |
| commerce.inventory | — | — | R/W (tokonya) | — | — | — |
| commerce.order | — | R (miliknya) | R/W (toko) | — | R (miliknya) | — |
| commerce.payment | — | R (miliknya) | R (toko) | — | R (miliknya) | — |
| tourism.destination/package | R | R | R (miliknya) | R/W (tanggung jawabnya) | R | R |
| tourism.booking | R | R (miliknya) | — | R/W (tanggung jawabnya) | R (miliknya) | — |
| tourism.review | R | R | — | R (moderasi) | R | R |
| heritage.* | R | R | — | R/W (acaranya) | R | R (terbit) |
| investment.opportunity | R | R | R | R | R (terbit) | R (terbit) |
| investment.interest | — | — | — | — | W (miliknya) | — |
| regional.* | R | R | R | R | R | R (terbit) |
| gis.feature (baca) | R | R | R | R | R | R |
| integrity.* | — | — | — | — | — | — |
| evidence.item | R (miliknya) | R (miliknya) | R (miliknya) | R (miliknya) | — | — |

### 4.3 Aturan pengecualian

1. `SUPER_ADMIN` tetap wajib MFA dan seluruh aksinya masuk audit khusus (dipantau `AUDITOR`).
2. `AUDITOR` **tidak pernah** punya izin `W/V/M` atas data bisnis — membaca dan menindaklanjuti temuan integritas saja.
3. `PUBLIC_VIEWER` hanya melihat data berstatus terbit/terverifikasi (filter server, bukan penyamaran di sisi klien).
4. `FARMER` hanya dapat melihat/mengubah catatan miliknya sendiri (diperiksa lewat `farmer_id` yang terikat akunnya).
5. `SELLER_OPERATOR` hanya dapat melihat pesanan yang berisi produk tokonya.

## 5. Pembatasan wilayah & organisasi

| Cakupan | Berlaku untuk | Contoh |
|---|---|---|
| Global | Data seluruh wilayah | Admin sistem, analis pusat |
| Wilayah + turunan | Kota → kecamatan → kelurahan | Admin Kecamatan Tidore melihat seluruh kelurahan di bawahnya |
| Organisasi | Satu kelompok tani / satu UMKM | Ketua POKtan Haya melihat anggotanya saja |

Pelaksanaan:
- Pemeriksaan **di server** pada setiap endpoint (tidak mengandalkan penyembunyian menu di antarmuka).
- Data lintas cakupan tidak pernah dikirim ke klien (filter pada kueri, bukan setelah respons).
- Pelanggaran dicatat di `identity.audit_log` dengan akses `ditolak_cakupan`.

## 6. MFA, sesi, & akun berisiko tinggi

| Hal | Ketentuan |
|---|---|
| MFA wajib | `SUPER_ADMIN`, `SYS_ADMIN`, `REGION_ADMIN`, `DATA_VERIFIER`, `AUDITOR` |
| MFA disarankan | Seluruh peran operasional lainnya |
| Mekanisme | TOTP (RFC 6238); kode cadangan 8 buah disimpan ter-hash |
| Kunci akun | 5 gagal berturut-turut → kunci 15 menit; dicatat di `login_attempt` |
| Sesi | Akses 15 menit; segar 30 hari; pencabutan seketika saat "Keluar dari semua perangkat" |
| Perubahan izin | Perubahan peran/izin wajib lewat `identity.role.manage` + audit + notifikasi ke pengguna terdampak |
| Pintu darurat (break-glass) | Akun `SUPER_ADMIN darurat` disimpan terenkripsi, hanya dipecahkan dengan persetujuan tertulis sponsor, selalu memicu peringatan ke `AUDITOR` |

## 7. Bukti kepatuhan pengujian

- Pengujian otomatis **matriks peran × endpoint** (setiap pasangan peran-endpoint yang `—` wajib menghasilkan 403).
- Pengujian cakupan: pengguna wilayah A membaca data wilayah B → 403 + baris audit.
- Pengujian MFA: login peran wajib tanpa TOTP → ditolak.
- Laporan kepatuhan diekspor sebagai bukti pada Sprint 10.

**Status matriks: TUNTAS.** Dipakai sebagai dasar implementasi RBAC Sprint 1 dan pengujian keamanan Sprint 10.
