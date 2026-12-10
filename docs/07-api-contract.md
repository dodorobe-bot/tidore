# 07 — Kontrak API

**Proyek:** TIDORE HUB
**Versi:** 1.0 · **Tanggal:** 9 Desember 2026
**Status:** Tuntas untuk Sprint 0 · **Pendamping:** `03-arsitektur-sistem.md`, `02-srs.md`, `06-data-dictionary.md`
**Basis URL:** `https://api.tidorehub.id/api/v1` (lokal via Docker Desktop: `https://localhost:5080/api/v1`)

---

## 1. Konvensi umum

### 1.1 Permintaan
| Hal | Ketentuan |
|---|---|
| Format | JSON (`Content-Type: application/json`) kecuali unggah berkas (`multipart/form-data`) |
| Autentikasi | `Authorization: Bearer <token_akses>` |
| Idempotensi | `Idempotency-Key: <uuid>` wajib untuk pembuatan pesanan/reservasi/catatan |
| Versi baris | `If-Match: "<versi>"` (ETag) untuk perubahan data yang punya `version` |
| Pelacak | `X-Request-Id: <uuid>` (opsional; bila kosong, server membuat) |
| Waktu | Selalu ISO 8601 UTC, mis. `2026-12-09T08:30:00Z` |
| Mata uang | ISO 4217 (`IDR`); angka sebagai desimal tanpa pembulatan diam-diam |

### 1.2 Pagination & pengurutan
`GET /api/v1/{modul}/{sumber}?halaman=1&ukuran=20&urut=createdAt:desc`

```json
{
  "data": [ { "id": "…", "nama": "…" } ],
  "meta": { "halaman": 1, "ukuran": 20, "total": 137, "totalHalaman": 7 }
}
```

### 1.3 Respons galat (Bahasa Indonesia)
```json
{
  "type": "https://tidorehub.id/galat/validasi",
  "title": "Validasi gagal",
  "status": 400,
  "detail": "Field 'harga' harus lebih dari nol.",
  "instance": "/api/v1/spice/prices",
  "traceId": "01HW…",
  "errors": [ { "field": "harga", "message": "Harga harus lebih dari nol." } ]
}
```

| Status | Arti | Contoh `type` |
|---|---|---|
| 400 | Validasi gagal | `…/validasi` |
| 401 | Belum masuk / token kedaluwarsa | `…/tidak-otentik` |
| 402/409 | Pembayaran diperlukan / bentrok data | `…/konflik` |
| 403 | Izin atau cakupan tidak cukup | `…/terlarang` |
| 404 | Tidak ditemukan | `…/tidak-ditemukan` |
| 409 | Bentrok (konflik versi, stok habis) | `…/konflik` |
| 422 | Aturan bisnis terlanggar | `…/aturan-bisnis` |
| 429 | Terlalu banyak permintaan | `…/batas-laju` |
| 500 | Galat server (tanpa membocorkan detail internal) | `…/server` |

### 1.4 Status standar sumber daya
`draf`, `menunggu`, `aktif`, `terbit`, `dibatalkan`, `selesai` — selalu ditampilkan dalam Bahasa Indonesia pada antarmuka.

## 2. Autentikasi & identitas (`identity`)

| Metode | Jalur | Keterangan | Izin |
|---|---|---|---|
| POST | `/auth/masuk` | Masuk: `{ username, sandi }` → token; bila MFA: `{ mfaWajib: true, tantangan }` | Publik |
| POST | `/auth/mfa/verifikasi` | Kode TOTP → token lengkap | Publik |
| POST | `/auth/segarkan` | Tukar token segar | Pemegang token segar |
| POST | `/auth/keluar` | Cabut sesi ini | Masuk |
| POST | `/auth/keluar-semua` | Cabut semua sesi | Masuk |
| POST | `/auth/pulihkan` | Kirim tautan pemulihan ke surel | Publik |
| POST | `/auth/ganti-sandi` | Ganti sandi (MFA bila wajib) | Masuk |
| GET | `/users` | Daftar pengguna (filter: status, peran, wilayah) | `identity.user.view` |
| POST | `/users` | Buat pengguna | `identity.user.create` |
| PATCH | `/users/{id}` | Ubah pengguna | `identity.user.update` |
| POST | `/users/{id}/peran` | Tugaskan peran + cakupan | `identity.role.manage` |
| POST | `/users/{id}/kunci` / `/buka` | Kunci/buka akun | `identity.user.manage` |
| GET | `/roles`, `/permissions` | Daftar peran & izin | `identity.role.manage` |
| GET | `/organizations`, `/regions` | Daftar organisasi & wilayah | `identity.org.manage` |
| GET | `/sessions` | Sesi aktif milik saya | Masuk |
| GET | `/audit-logs` | Jejak audit (filter entitas, pelaku, waktu) | `identity.audit.view` |

Contoh masuk:
```http
POST /api/v1/auth/masuk
{ "username": "admin.tidore", "sandi": "••••••••••••" }
→ 200 { "tokenAkses": "…", "berlakuHingga": "2026-12-09T09:00:00Z", "mfaWajib": false, "pengguna": { "id": "…", "nama": "…", "peran": ["SYS_ADMIN"] } }
```

## 3. Bukti (`evidence`)

| Metode | Jalur | Keterangan | Izin |
|---|---|---|---|
| POST | `/evidence/items` | Unggah (multipart): judul, jenis, klasifikasi | `evidence.item.create` |
| GET | `/evidence/items` | Daftar (filter: klasifikasi, jenis, waktu) | `evidence.item.view` |
| GET | `/evidence/items/{id}` | Metadata + hash | `evidence.item.view` |
| GET | `/evidence/items/{id}/unduh` | Unduh berkas (mencatat akses) | `evidence.item.download` |
| POST | `/evidence/items/{id}/tautan` | Tautkan ke entitas | `evidence.link.manage` |
| GET | `/evidence/items/{id}/tautan` | Daftar rujukan (jejak siapa memakai bukti) | `evidence.item.view` |

## 4. Komoditas rempah (`spice`)

| Metode | Jalur | Keterangan | Izin |
|---|---|---|---|
| GET | `/spice/commodities` | Daftar komoditas | Publik |
| GET | `/spice/commodities/{kode}/harga` | Riwayat & harga terkini (filter wilayah, mutu, rentang waktu) | Publik |
| POST | `/spice/prices` | Catat harga (`{ komoditasId, gradeId, wilayahId, harga, sumberTipe, sumberNama, observasiPada, buktiId }`) | `spice.price.create` |
| POST | `/spice/prices/{id}/verifikasi` | Setujui/tolak + catatan | `spice.price.verify` |
| GET | `/spice/production` | Data produksi | `spice.production.view` |
| POST | `/spice/production` | Catat produksi (wajib sumber) | `spice.production.create` |
| GET | `/spice/forecasts` | Prakiraan (menyertakan versi model & sumber data) | `spice.forecast.view` |
| POST | `/spice/forecasts` | Jalankan prakiraan | `spice.forecast.create` |
| GET | `/spice/alerts` | Peringatan aktif | `spice.alert.view` |
| POST | `/spice/alerts/{id}/akui` | Akui peringatan | `spice.alert.acknowledge` |

## 5. Petani (`farmer`)

| Metode | Jalur | Keterangan | Izin |
|---|---|---|---|
| GET | `/farmers` | Daftar petani (filter wilayah, kelompok) | `farmer.profile.view` |
| POST | `/farmers` | Daftarkan petani (NIK di-hash) | `farmer.profile.create` |
| GET/POST | `/farmer-groups` | Kelompok tani | `farmer.group.manage` |
| GET/POST | `/plantations` | Lahan (menerima poligon) | `farmer.plantation.manage` |
| GET/POST | `/field-records` | Catatan lapangan (daring) | `farmer.record.view/create` |
| POST | `/farm/sync` | **Sinkronisasi offline** — lihat §11 | Masuk + `farmer.record.create` |
| GET | `/crop-samples` | Sampel mutu | `farmer.sample.view` |
| POST | `/crop-samples` | Catat sampel | `farmer.sample.create` |
| GET | `/sync-batches` | Riwayat sinkronisasi perangkat | `farmer.sync.view` |

## 6. Rantai nilai (`valuechain`)

| Metode | Jalur | Keterangan | Izin |
|---|---|---|---|
| GET/POST | `/valuechain/plants` | Pabrik olahan | `valuechain.plant.manage` |
| GET/POST | `/valuechain/lots` | Lot hasil olahan (wajib `qtyKeluar ≤ qtyMasuk`) | `valuechain.lot.view/create` |
| GET/POST | `/valuechain/lots/{id}/costs` | Komponen biaya | `valuechain.cost.view/create` |
| GET | `/valuechain/margins` | Margin per tahap (dihitung dari lot & biaya) | `valuechain.margin.view` |
| POST | `/valuechain/margins/hitung` | Hitung ulang margin terdampak | `valuechain.margin.view` |

## 7. Perdagangan lokal (`commerce`)

| Metode | Jalur | Keterangan | Izin |
|---|---|---|---|
| GET | `/commerce/products` | Katalog (publik hanya status `aktif`) | Publik |
| POST | `/commerce/sellers` | Ajukan penjual | `commerce.seller.create` |
| POST | `/commerce/sellers/{id}/verifikasi` | Setujui/tolak penjual | `commerce.seller.verify` |
| POST | `/commerce/products` | Buat produk | `commerce.product.create` |
| PATCH | `/commerce/products/{id}` | Ubah (wajib `If-Match`) | `commerce.product.update` |
| POST | `/commerce/products/{id}/stok` | Penyesuaian stok (wajib alasan) | `commerce.inventory.adjust` |
| POST | `/commerce/orders` | Buat pesanan (**`Idempotency-Key` wajib**, transaksi stok) | `commerce.order.create` |
| GET | `/commerce/orders/{id}` | Detail pesanan + status | `commerce.order.view` |
| POST | `/commerce/orders/{id}/batal` | Batalkan (mengembalikan stok) | `commerce.order.update` |
| GET | `/commerce/payments/{id}` | Status pembayaran (dari server) | `commerce.payment.view` |
| POST | `/commerce/payments/{orderId}` | Minta pembayaran | `commerce.order.create` |
| POST | `/commerce/payments/webhook` | Webhook gateway (bertanda tangan) | Sistem |
| POST | `/commerce/shipments` | Catat pengiriman + resi | `commerce.shipment.update` |
| GET | `/commerce/reports/penjualan` | Laporan penjualan bersumber | `commerce.report.view` |

Alur status pesanan:
`draf → menunggu_pembayaran → dibayar → dikirim → selesai` (atau `dibatalkan`).

## 8. Pariwisata (`tourism`)

| Metode | Jalur | Keterangan | Izin |
|---|---|---|---|
| GET | `/tourism/destinations` | Daftar destinasi (publik: status `aktif`) | Publik |
| POST | `/tourism/destinations` | Tambah destinasi | `tourism.destination.create` |
| GET/POST | `/tourism/packages` | Paket wisata | `tourism.package.view/create` |
| POST | `/tourism/bookings` | Reservasi (**`Idempotency-Key`**) | `tourism.booking.create` |
| GET | `/tourism/bookings/{kode}` | Cari kode booking | Pemesan |
| POST | `/tourism/bookings/{id}/batal` | Batalkan (kapasitas kembali) | `tourism.booking.cancel` |
| POST | `/tourism/bookings/{id}/bayar` | Minta pembayaran | Pemesan |
| POST | `/tourism/bookings/{id}/ulasan` | Beri ulasan (hanya status `selesai`) | Pemesan |
| GET/POST | `/tourism/visitors` | Statistik kunjungan (wajib bukti) | `tourism.visitor.create` |
| POST | `/tourism/visitors/{id}/verifikasi` | Verifikasi statistik | `tourism.visitor.verify` |

## 9. Warisan & budaya (`heritage`)

| Metode | Jalur | Keterangan | Izin |
|---|---|---|---|
| GET | `/heritage/sites` | Situs (publik: `aktif`) | Publik |
| POST | `/heritage/sites` | Tambah situs | `heritage.site.create` |
| GET/POST | `/heritage/artifacts` | Artefak | `heritage.artifact.view/create` |
| GET/POST | `/heritage/events` | Acara budaya | `heritage.event.view/create` |
| GET/POST | `/heritage/documents` | Arsip dokumen (hash + bukti) | `heritage.archive.view/create` |

## 10. Investasi (`investment`)

| Metode | Jalur | Keterangan | Izin |
|---|---|---|---|
| GET | `/investment/opportunities` | Publik: hanya `terbit` | Publik |
| POST | `/investment/opportunities` | Buat draf | `investment.opportunity.create` |
| POST | `/investment/opportunities/{id}/verifikasi` | Verifikasi | `investment.opportunity.verify` |
| POST | `/investment/opportunities/{id}/terbit` | Terbitkan | `investment.opportunity.publish` |
| GET/POST | `/investment/investors` | Investor | `investment.investor.view/verify` |
| POST | `/investment/opportunities/{id}/minat` | Nyatakan minat (1 per investor) | `investment.interest.create` |
| GET/POST | `/investment/projects` | Proyek investasi | `investment.project.view/create` |

## 11. Data daerah (`regional`)

| Metode | Jalur | Keterangan | Izin |
|---|---|---|---|
| GET | `/regional/indicators` | Daftar indikator | Publik |
| GET | `/regional/indicators/{kode}/nilai` | Nilai per wilayah & periode | Publik |
| POST | `/regional/values` | Catat nilai (**wajib `buktiId`**) | `regional.value.create` |
| POST | `/regional/values/{id}/verifikasi` | Verifikasi nilai | `regional.value.verify` |
| GET/POST | `/regional/kpis` | Definisi KPI | `regional.kpi.view/create` |
| POST | `/regional/reports` | Susun laporan dari snapshot indikator | `regional.report.create` |
| POST | `/regional/reports/{id}/terbit` | Terbitkan | `regional.report.publish` |
| GET | `/regional/reports/{id}/unduh` | Ekspor (CSV/PDF) + metadata sumber | `regional.report.export` |

## 12. Peta (`gis`)

| Metode | Jalur | Keterangan | Izin |
|---|---|---|---|
| GET | `/gis/layers` | Daftar layer | Publik (terlihat) |
| POST | `/gis/layers` | Buat layer | `gis.layer.create` |
| GET | `/gis/layers/{id}/features` | Fitur (filter wilayah, bbox) | `gis.feature.view` |
| POST | `/gis/features` | Tambah fitur (validasi geometri) | `gis.feature.create` |
| POST | `/gis/imports` | Impor GeoJSON/CSV (laporan sukses/gagal) | `gis.import.run` |
| GET | `/gis/imports/{id}` | Hasil impor nyata | `gis.import.run` |

## 13. Integritas (`integrity`)

| Metode | Jalur | Keterangan | Izin |
|---|---|---|---|
| GET | `/integrity/checks` | Daftar aturan pemeriksaan (kode, aturan, jadwal, status) | `integrity.check.view` |
| POST | `/integrity/checks/{kode}/jalankan` | Jalankan pemeriksaan | `integrity.check.run` |
| GET | `/integrity/findings` | Temuan (filter mesin, keparahan, status, periode) | `integrity.finding.view` |
| POST | `/integrity/findings/{id}/tindak` | Tandai ditindaklanjuti/selesai + catatan | `integrity.finding.resolve` |
| GET | `/integrity/runs` | Riwayat pemeriksaan | `integrity.check.view` |
| GET | `/integrity/reconciliations` | Hasil rekonsiliasi | `integrity.reconciliation.view` |
| POST | `/integrity/reconciliations/{id}/selesaikan` | Catat penyelesaian selisih | `integrity.reconciliation.resolve` |
| GET | `/integrity/lineage?entity={tipe}&id={uuid}` | Jalur data suatu baris (ke mana asalnya) | `integrity.lineage.view` |
| GET | `/integrity/recovery` | Status cadangan & uji pemulihan | `integrity.recovery.view` |

## 14. Administrasi (`system`)

| Metode | Jalur | Keterangan | Izin |
|---|---|---|---|
| GET/PATCH | `/system/config` | Konfigurasi (nilai rahasia disamarkan) | `system.config.view/update` |
| GET | `/system/jobs` | Pekerjaan terjadwal + riwayat | `system.job.view` |
| POST | `/system/jobs/{kode}/jalankan` | Jalankan sekarang | `system.job.run` |
| GET | `/system/backups` | Cadangan + status verifikasi | `system.backup.view` |
| POST | `/system/backups` | Buat cadangan | `system.backup.run` |
| POST | `/system/backups/{id}/verifikasi` | Verifikasi hash | `system.backup.verify` |
| GET | `/system/health` | Kesehatan nyata (DB, Redis, storage, pekerjaan) | Publik (ringkas) |
| GET | `/system/events` | Log sistem | `system.log.view` |

## 15. Data spasial (format geometri)

```json
{
  "nama": "Lahan Pala Woddo",
  "tipeGeometri": "Polygon",
  "koordinat": [ [[127.36,-0.75],[127.37,-0.75],[127.37,-0.74],[127.36,-0.75]] ],
  "srid": 4326
}
```
Validasi server: `ST_IsValid`, tipe cocok dengan layer, SRID 4326. Koordinat selalu **bujur, lintang** (lon, lat).

## 16. Sinkronisasi offline (`/farm/sync`)

```http
POST /api/v1/farm/sync
Idempotency-Key: 3f0c…
{
  "deviceId": "android-9f2…",
  "catatan": [
    { "clientUuid": "…", "tipe": "panen", "catatPada": "2026-12-09T04:10:00Z",
      "lahanId": "…", "jumlah": 120.5, "satuan": "kg", "versi": 1, "catatan": "Panen blok A" }
  ]
}
```

Respons per item (tidak pernah gagal seluruhnya hanya karena satu item):
```json
{
  "diproses": 3, "diterima": 2, "ditolak": 0, "konflik": 1,
  "hasil": [
    { "clientUuid": "…", "status": "diterima", "id": "uuid-server" },
    { "clientUuid": "…", "status": "konflik",
      "pesan": "Versi di server lebih baru (versi 3). Pilih: perbarui milik Anda atau buang perubahan.",
      "server": { "jumlah": 100.0, "catatPada": "2026-12-09T03:55:00Z", "versi": 3 } }
  ]
}
```
Aturan: pengiriman ulang `clientUuid` yang sama **tidak** menghasilkan baris baru (idempoten). Status pembayaran **tidak pernah** ditentukan dari perangkat.

## 17. Batas laju (rate limiting)

| Kelompok | Batas | Respons |
|---|---|---|
| `/auth/masuk` | 10/menit/IP | 429 + `Retry-After` |
| Endpoint publik | 120/menit/IP | 429 |
| Endpoint masuk | 600/menit/pengguna | 429 |
| Unggah berkas | 20/menit/pengguna | 429 |

## 18. Versi & kepatuhan kontrak

1. Perubahan mundur (menambah kolom/endpoint) → tetap `v1`.
2. Perubahan merusak → `v2` berjalan bersama minimal satu sprint.
3. Kontrak dipublikasikan sebagai **OpenAPI 3** (`/openapi/v1.json`) dan menjadi dasar pengujian kontrak otomatis.
4. Setiap endpoint yang ada di kontrak **wajib** dipakai oleh aplikasi; endpoint tanpa pemakai dihapus (aturan proyek §12).

**Status kontrak API: TUNTAS.** Dasar implementasi Sprint 1 dan pengujian integrasi.
