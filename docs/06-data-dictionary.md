# 06 — Kamus Data (Data Dictionary)

**Proyek:** TIDORE HUB
**Versi:** 1.0 · **Tanggal:** 9 Desember 2026
**Status:** Tuntas untuk Sprint 0 · **Pendamping:** `04-erd.md` (relasi), `06` ini (detail kolom)
**Basis data:** `tidorehub` (PostgreSQL 16 + PostGIS 3.4)

## Keterangan simbol

| Kolom | Arti |
|---|---|
| NN | Wajib terisi (`NOT NULL`) |
| Default | Nilai bawaan |
| Keterangan | Arti bisnis kolom |

**Tipe baku:** `uuid` (kunci utama seluruh tabel), `timestamptz` (waktu, UTC), `varchar(n)` (teks berbatas), `text` (teks panjang), `decimal(p,s)` (angka desimal), `jsonb` (dokumen), `boolean` (ya/tidak), `geometry(...,4326)` (spasial PostGIS).

Kolom berikut ada di **semua** tabel dan tidak diulang: `created_at timestamptz NN DEFAULT now()`, `updated_at timestamptz NN DEFAULT now()`.

---

## 1. Skema `identity`

### 1.1 `region` — wilayah administratif
| Kolom | Tipe | NN | Default | Keterangan |
|---|---|---|---|---|
| id | uuid | ✓ | gen_random_uuid() | Kunci utama |
| parent_region_id | uuid | | | FK `region.id` (hierarki) |
| code | varchar(20) | ✓ | | Kode wilayah unik (BPS), mis. `82.71` |
| name | varchar(120) | ✓ | | Nama wilayah |
| level | varchar(20) | ✓ | | `provinsi\|kota\|kecamatan\|kelurahan` (CHECK) |
| geom | geometry(MultiPolygon,4326) | | | Batas wilayah |
| status | varchar(20) | ✓ | `aktif` | `aktif\|nonaktif` |
| deleted_at | timestamptz | | | Penghapusan lunak |

Indeks: `uq_region_code`, `ix_region_parent`, GiST `ix_region_geom`.

### 1.2 `organization` — organisasi
| Kolom | Tipe | NN | Default | Keterangan |
|---|---|---|---|---|
| id | uuid | ✓ | | Kunci utama |
| name | varchar(160) | ✓ | | Nama organisasi |
| org_type | varchar(30) | ✓ | | `pemerintah\|poktan\|umkm\|investor\|lainnya` |
| parent_org_id | uuid | | | FK `organization.id` |
| region_id | uuid | | | FK `region.id` |
| status | varchar(20) | ✓ | `aktif` | Status keanggotaan |
| deleted_at | timestamptz | | | Hapus lunak |

### 1.3 `app_user` — pengguna
| Kolom | Tipe | NN | Default | Keterangan |
|---|---|---|---|---|
| id | uuid | ✓ | | Kunci utama |
| username | varchar(60) | ✓ | | Nama pengguna unik |
| email | varchar(160) | ✓ | | Surel unik (untuk pemulihan) |
| phone_enc | bytea | | | Nomor telepon terenkripsi (data pribadi) |
| password_hash | varchar(512) | ✓ | | Argon2id + garam unik |
| password_algo | varchar(20) | ✓ | `argon2id` | Algoritma (memudahkan rotasi) |
| mfa_enabled | boolean | ✓ | false | MFA aktif |
| mfa_method | varchar(20) | | | `totp` |
| status | varchar(20) | ✓ | `aktif` | `aktif\|terkunci\|nonaktif` |
| locked_until | timestamptz | | | Waktu kunci akun berakhir |
| last_login_at | timestamptz | | | Login terakhir |
| deleted_at | timestamptz | | | Hapus lunak |

### 1.4 `mfa_factor` — faktor MFA
| Kolom | Tipe | NN | Keterangan |
|---|---|---|---|
| id | uuid | ✓ | Kunci utama |
| user_id | uuid | ✓ | FK `app_user.id` |
| type | varchar(20) | ✓ | `totp` |
| secret_enc | bytea | ✓ | Rahasia TOTP terenkripsi |
| status | varchar(20) | ✓ | `aktif\|menunggu\|nonaktif` |
| last_used_at | timestamptz | | Penggunaan terakhir (anti-replay) |

### 1.5 `role`, `permission`, `role_permission`
| Tabel | Kolom utama | Keterangan |
|---|---|---|
| role | id, code (UK), name, scope_level (`global\|wilayah\|organisasi`), is_system, description | Peran; `is_system=true` tidak dapat dihapus |
| permission | id, code (UK `modul.aksi`), resource, action, description | Katalog izin |
| role_permission | role_id (FK), permission_id (FK) | PK gabungan; `uq (role_id, permission_id)` |

### 1.6 `user_role` — penugasan peran
| Kolom | Tipe | NN | Keterangan |
|---|---|---|---|
| id | uuid | ✓ | Kunci utama |
| user_id | uuid | ✓ | FK `app_user.id` |
| role_id | uuid | ✓ | FK `role.id` |
| org_id | uuid | | FK `organization.id` — cakupan organisasi |
| region_id | uuid | | FK `region.id` — cakupan wilayah |
| assigned_at | timestamptz | ✓ | Waktu penugasan |
| assigned_by | uuid | | FK `app_user.id` |

`uq (user_id, role_id, org_id, region_id)`.

### 1.7 `user_session` — sesi
| Kolom | Tipe | NN | Keterangan |
|---|---|---|---|
| id | uuid | ✓ | Kunci utama |
| user_id | uuid | ✓ | FK `app_user.id` |
| token_hash | varchar(512) | ✓ | Hash token segar (bukan token asli) |
| device_name | varchar(120) | | Nama perangkat |
| ip_address | inet | | Alamat IP |
| user_agent | text | | Agen peramban |
| issued_at / expires_at | timestamptz | ✓ | Masa berlaku |
| revoked_at | timestamptz | | Pencabutan |
| revoked_reason | varchar(60) | | `keluar\|ganti_sandi\|admin\|mencurigakan` |

### 1.8 `audit_log` — jejak audit (append-only)
| Kolom | Tipe | NN | Keterangan |
|---|---|---|---|
| seq | bigint | ✓ | Nomor urut (kuat, menaik) — PK |
| id | uuid | ✓ | UUID baris |
| actor_user_id | uuid | | FK `app_user.id`; `NULL` untuk sistem |
| actor_type | varchar(20) | ✓ | `pengguna\|sistem\|pekerja` |
| action | varchar(60) | ✓ | `membuat\|mengubah\|menghapus\|masuk\|mencabut\|menolak` |
| entity_type | varchar(60) | ✓ | Tabel terdampak |
| entity_id | uuid | | Baris terdampak |
| before_hash / after_hash | varchar(64) | | Hash cuplikan data sebelum/sesudah |
| prev_hash | varchar(64) | ✓ | Hash baris sebelumnya (rantai) |
| entry_hash | varchar(64) | ✓ | Hash baris ini (uk) |
| ip_address | inet | | Sumber |
| created_at | timestamptz | ✓ | Waktu |

**Tidak boleh** ada `UPDATE`/`DELETE` pada tabel ini.

### 1.9 `login_attempt` — percobaan masuk
| Kolom | Tipe | NN | Keterangan |
|---|---|---|---|
| id | uuid | ✓ | Kunci utama |
| user_id | uuid | | FK `app_user.id` bila dikenal |
| username | varchar(60) | ✓ | Yang diketik |
| ip_address | inet | ✓ | Sumber |
| succeeded | boolean | ✓ | Berhasil/tidak |
| failure_reason | varchar(60) | | `sandi_salah\|mfa_kurang\|akun_terkunci\|rate_limit` |
| attempted_at | timestamptz | ✓ | Waktu |

## 2. Skema `evidence`

### 2.1 `evidence_item`
| Kolom | Tipe | NN | Default | Keterangan |
|---|---|---|---|---|
| id | uuid | ✓ | | Kunci utama |
| doc_type | varchar(30) | ✓ | | `foto\|pdf\|spreadsheet\|lainnya` |
| title | varchar(200) | ✓ | | Judul bukti |
| storage_key | varchar(512) | ✓ | UK | Lokasi di penyimpanan objek |
| mime_type | varchar(100) | ✓ | | Jenis berkas |
| size_bytes | bigint | ✓ | | Ukuran (maks 25 MB) |
| hash_sha256 | varchar(64) | ✓ | UK | Sidik jari berkas |
| sensitivity | varchar(20) | ✓ | `internal` | `publik\|internal\|terbatas\|pribadi` |
| status | varchar(20) | ✓ | `tersedia` | `tersedia\|dihapus\|dalam_retensi` |
| uploaded_by | uuid | ✓ | FK `identity.app_user.id` |
| uploaded_at | timestamptz | ✓ | now() |
| retention_until | timestamptz | | Batas retensi |
| deleted_at | timestamptz | | Hapus lunak |

### 2.2 `evidence_link` — tautan ke entitas
| Kolom | Tipe | NN | Keterangan |
|---|---|---|---|
| id | uuid | ✓ | Kunci utama |
| evidence_id | uuid | ✓ | FK `evidence_item.id` |
| entity_type | varchar(60) | ✓ | Nama tabel sasaran (polymorphic) |
| entity_id | uuid | ✓ | Baris sasaran |
| relation | varchar(40) | ✓ | `pendukung\|sumber_laporan\|bukti_transaksi` |
| linked_by / linked_at | uuid / timestamptz | ✓ | Pelaku & waktu |

`uq (evidence_id, entity_type, entity_id, relation)`; integritas rujukan dicek Mesin DEP.

### 2.3 `evidence_access_log`
| Kolom | Tipe | NN | Keterangan |
|---|---|---|---|
| id | uuid | ✓ | Kunci utama |
| evidence_id | uuid | ✓ | FK |
| user_id | uuid | ✓ | FK `app_user.id` |
| action | varchar(20) | ✓ | `lihat\|unduh` |
| ip_address | inet | ✓ | Sumber |
| accessed_at | timestamptz | ✓ | Waktu |

## 3. Skema `regional`

### 3.1 `indicator`
| Kolom | Tipe | NN | Keterangan |
|---|---|---|---|
| id | uuid | ✓ | Kunci utama |
| code | varchar(40) | ✓ UK | Kode indikator (`IPM`, `INFLASI`, ...) |
| name | varchar(160) | ✓ | Nama indikator |
| unit | varchar(40) | ✓ | Satuan (`%\|rupiah\|indeks`) |
| frequency | varchar(20) | ✓ | `harian\|bulanan\|tahunan` |
| source_org | varchar(160) | ✓ | Lembaga sumber |
| description | text | | Definisi |
| status | varchar(20) | ✓ | `aktif\|nonaktif` |

### 3.2 `indicator_value`
| Kolom | Tipe | NN | Keterangan |
|---|---|---|---|
| id | uuid | ✓ | Kunci utama |
| indicator_id | uuid | ✓ | FK |
| region_id | uuid | ✓ | FK `identity.region.id` |
| period_date | date | ✓ | Periode (tanggal 1 untuk bulanan) |
| value | decimal(18,4) | ✓ | Nilai |
| source_note | varchar(200) | ✓ | Sumber (mis. `BPS Kab. 2025`) |
| evidence_id | uuid | ✓ | FK `evidence.evidence_item.id` — wajib |
| created_by | uuid | ✓ | FK `app_user.id` |
| created_at | timestamptz | ✓ | Waktu |

`uq (indicator_id, region_id, period_date)`.

### 3.3 `kpi_definition`
| Kolom | Tipe | NN | Keterangan |
|---|---|---|---|
| id | uuid | ✓ | Kunci utama |
| code | varchar(40) | ✓ UK | Kode KPI |
| name | varchar(160) | ✓ | Nama |
| formula | text | ✓ | Rumus (merujuk kode indikator) |
| unit | varchar(40) | ✓ | Satuan |
| target_value | decimal(18,4) | | Sasaran |
| region_id | uuid | | FK `region.id` (opsional) |
| status | varchar(20) | ✓ | `aktif\|nonaktif` |

### 3.4 `economic_report`
| Kolom | Tipe | NN | Keterangan |
|---|---|---|---|
| id | uuid | ✓ | Kunci utama |
| code | varchar(40) | ✓ UK | Kode laporan |
| title | varchar(200) | ✓ | Judul |
| period_start / period_end | date | ✓ | Periode |
| status | varchar(20) | ✓ | `draf\|terbit` |
| dataset | jsonb | ✓ | Cuplikan id indikator + nilai (sumber laporan) |
| generated_by | uuid | ✓ | FK `app_user.id` |
| evidence_id | uuid | | FK bukti lampiran |
| published_at | timestamptz | | Waktu terbit |

## 4. Skema `gis`

### 4.1 `geo_layer`
| Kolom | Tipe | NN | Keterangan |
|---|---|---|---|
| id | uuid | ✓ | Kunci utama |
| code | varchar(40) | ✓ UK | Kode layer |
| name | varchar(120) | ✓ | Nama layer |
| category | varchar(40) | ✓ | `administrasi\|pertanian\|pariwisata\|infrastruktur` |
| geometry_type | varchar(30) | ✓ | Tipe geometri yang diizinkan |
| srid | integer | ✓ | 4326 |
| style_json | jsonb | | Gaya tampilan |
| is_visible | boolean | ✓ true | Terlihat bawaan |
| min_zoom / max_zoom | integer | | Rentang zoom |
| created_by | uuid | ✓ | FK `app_user.id` |

### 4.2 `geo_feature`
| Kolom | Tipe | NN | Keterangan |
|---|---|---|---|
| id | uuid | ✓ | Kunci utama |
| layer_id | uuid | ✓ | FK `geo_layer.id` |
| region_id | uuid | | FK `region.id` |
| name | varchar(160) | ✓ | Nama fitur |
| props | jsonb | | Atribut tambahan |
| geom | geometry | ✓ | Geometri (dicek `ST_IsValid`) |
| source | varchar(120) | | Asal data (manual/impor/perangkat) |
| created_by | uuid | ✓ | FK |
| deleted_at | timestamptz | | Hapus lunak |

`uq (layer_id, name)` parsial; indeks GiST pada `geom`.

### 4.3 `geo_import`
| Kolom | Tipe | NN | Keterangan |
|---|---|---|---|
| id | uuid | ✓ | Kunci utama |
| layer_id | uuid | ✓ | FK |
| filename | varchar(255) | ✓ | Nama berkas |
| storage_key | varchar(512) | ✓ | Berkas sumber |
| hash_sha256 | varchar(64) | ✓ | Sidik jari |
| status | varchar(20) | ✓ | `sukses\|sebagian\|gagal` |
| total_rows / success_rows / error_rows | integer | ✓ | Hitungan nyata |
| error_detail | jsonb | | Baris gagal + pesan |
| imported_by | uuid | ✓ | FK |
| imported_at | timestamptz | ✓ | Waktu |

## 5. Skema `farmer`

### 5.1 `farmer_group`
| Kolom | Tipe | NN | Keterangan |
|---|---|---|---|
| id | uuid | ✓ | Kunci utama |
| code | varchar(40) | ✓ UK | Kode kelompok |
| name | varchar(160) | ✓ | Nama kelompok |
| region_id | uuid | ✓ | FK `region.id` |
| leader_name | varchar(160) | | Nama ketua |
| phone_enc | bytea | | Telepon terenkripsi |
| status | varchar(20) | ✓ | `aktif\|nonaktif` |
| deleted_at | timestamptz | | Hapus lunak |

### 5.2 `farmer`
| Kolom | Tipe | NN | Keterangan |
|---|---|---|---|
| id | uuid | ✓ | Kunci utama |
| user_id | uuid | | FK `app_user.id` (bila punya akun) |
| group_id | uuid | | FK `farmer_group.id` |
| region_id | uuid | ✓ | FK `region.id` |
| name | varchar(160) | ✓ | Nama petani |
| nik_hash | varchar(64) | ✓ UK | Hash NIK (tidak disimpan mentah) |
| birth_date | date | | Tanggal lahir |
| address | varchar(255) | | Alamat |
| phone_enc | bytea | | Telepon terenkripsi |
| farm_size_ha | decimal(12,2) | | Luas usaha (ha) |
| status | varchar(20) | ✓ | `aktif\|nonaktif` |
| deleted_at | timestamptz | | Hapus lunak |

### 5.3 `plantation`
| Kolom | Tipe | NN | Keterangan |
|---|---|---|---|
| id | uuid | ✓ | Kunci utama |
| farmer_id | uuid | ✓ | FK `farmer.id` |
| name | varchar(160) | ✓ | Nama lahan |
| crop_type | varchar(30) | ✓ | `pala\|cengkeh\|lainnya` |
| area_ha | decimal(12,2) | ✓ | Luas (≥ 0) |
| geom | geometry(Polygon,4326) | | Batas lahan |
| planted_at | date | | Tanggal tanam |
| status | varchar(20) | ✓ | `aktif\|ditinggalkan` |
| deleted_at | timestamptz | | Hapus lunak |

### 5.4 `field_record` — catatan lapangan (inti offline)
| Kolom | Tipe | NN | Keterangan |
|---|---|---|---|
| id | uuid | ✓ | Kunci utama (server) |
| client_uuid | uuid | ✓ UK | UUID dari perangkat — **idempotensi** |
| farmer_id | uuid | ✓ | FK `farmer.id` |
| plantation_id | uuid | | FK `plantation.id` |
| record_type | varchar(30) | ✓ | `panen\|perawatan\|pemupukan\|hama` |
| recorded_at | timestamptz | ✓ | Waktu pencatatan di perangkat |
| qty | decimal(15,3) | | Jumlah (≥ 0) |
| unit | varchar(20) | | `kg\|liter\|batang\|hektar` |
| crop_type | varchar(30) | | Komoditas terkait |
| notes | text | | Catatan bebas |
| source | varchar(20) | ✓ | `online\|offline` |
| device_id | varchar(80) | | ID perangkat |
| sync_status | varchar(20) | ✓ | `tertunda\|diterima\|ditolak\|konflik` |
| version | integer | ✓ 1 | Versi untuk resolusi konflik |
| created_by | uuid | ✓ | FK `app_user.id` |
| server_received_at | timestamptz | | Waktu diterima server |
| created_at / updated_at | timestamptz | ✓ | Waktu server |

### 5.5 `crop_sample`
| Kolom | Tipe | NN | Keterangan |
|---|---|---|---|
| id | uuid | ✓ | Kunci utama |
| plantation_id | uuid | ✓ | FK |
| grade | varchar(5) | ✓ | `A\|B\|C` |
| moisture_pct | decimal(5,2) | ✓ | 0–100 (CHECK) |
| defect_pct | decimal(5,2) | ✓ | 0–100 |
| sample_date | date | ✓ | Tanggal sampling |
| inspector_id | uuid | | FK `app_user.id` |
| evidence_id | uuid | | FK bukti (foto sampel) |

### 5.6 `sync_batch`
| Kolom | Tipe | NN | Keterangan |
|---|---|---|---|
| id | uuid | ✓ | Kunci utama |
| device_id | varchar(80) | ✓ | Perangkat |
| user_id | uuid | ✓ | FK `app_user.id` |
| received_at | timestamptz | ✓ | Waktu |
| total_items / accepted_items / rejected_items / conflict_items | integer | ✓ | Jumlah (CHECK: jumlahnya = total) |
| detail | jsonb | | Rincian per item |

## 6. Skema `spice`

### 6.1 `commodity`
| Kolom | Tipe | NN | Keterangan |
|---|---|---|---|
| id | uuid | ✓ | Kunci utama |
| code | varchar(20) | ✓ UK | `PALA\|CENGKEH\|...` |
| name | varchar(80) | ✓ | Nama |
| unit | varchar(20) | ✓ | Satuan baku |
| description | text | | Keterangan |
| status | varchar(20) | ✓ | `aktif\|nonaktif` |

### 6.2 `commodity_grade`
| Kolom | Tipe | NN | Keterangan |
|---|---|---|---|
| id | uuid | ✓ | Kunci utama |
| commodity_id | uuid | ✓ | FK |
| code | varchar(10) | ✓ UK | Kode mutu |
| name | varchar(80) | ✓ | Nama mutu |
| spec | jsonb | | Spesifikasi (kadar, ukuran) |

### 6.3 `market_price`
| Kolom | Tipe | NN | Keterangan |
|---|---|---|---|
| id | uuid | ✓ | Kunci utama |
| commodity_id | uuid | ✓ | FK |
| grade_id | uuid | ✓ | FK |
| region_id | uuid | ✓ | FK `region.id` |
| price | decimal(18,2) | ✓ | Harga (> 0) |
| currency | varchar(3) | ✓ `IDR` | Mata uang |
| source_type | varchar(30) | ✓ | `pasar\|koperasi\|pengumpul\|sistem` |
| source_name | varchar(160) | ✓ | Nama sumber (mis. `Pasar Tidore`) |
| observed_at | timestamptz | ✓ | Waktu observasi |
| evidence_id | uuid | | FK bukti (foto nota/struk) |
| verified_by | uuid | | FK `app_user.id` |
| verified_at | timestamptz | | Waktu verifikasi |
| status | varchar(20) | ✓ `menunggu` | `menunggu\|terverifikasi\|ditolak` |
| created_by | uuid | ✓ | FK |

`uq (commodity_id, grade_id, region_id, observed_at, source_type)`.

### 6.4 `production_record`
| Kolom | Tipe | NN | Keterangan |
|---|---|---|---|
| id | uuid | ✓ | Kunci utama |
| commodity_id / region_id | uuid | ✓ | FK |
| season_year | integer | ✓ | Tahun musim |
| season_label | varchar(20) | ✓ | `musim_1\|musim_2` |
| qty | decimal(18,3) | ✓ | Jumlah (≥ 0) |
| unit | varchar(20) | ✓ | Satuan |
| source_note | varchar(200) | ✓ | Sumber |
| evidence_id | uuid | | FK bukti |
| verified_by | uuid | | FK verifikator |
| status | varchar(20) | ✓ | `menunggu\|terverifikasi\|ditolak` |
| created_by | uuid | ✓ | FK |

`uq (commodity_id, region_id, season_year, season_label)`.

### 6.5 `price_forecast`
| Kolom | Tipe | NN | Keterangan |
|---|---|---|---|
| id | uuid | ✓ | Kunci utama |
| commodity_id / region_id | uuid | ✓ | FK |
| period_start / period_end | date | ✓ | Periode prakiraan |
| projected_supply / projected_demand | decimal(18,3) | ✓ | Prakiraan |
| projected_price | decimal(18,2) | ✓ | Prakiraan harga |
| confidence_pct | decimal(5,2) | ✓ | Keyakinan 0–100 |
| model_version | varchar(40) | ✓ | Versi model (dapat dijelaskan) |
| source_dataset | jsonb | ✓ | Daftar sumber data yang dipakai |
| generated_at | timestamptz | ✓ | Waktu |

### 6.6 `spice_alert`
| Kolom | Tipe | NN | Keterangan |
|---|---|---|---|
| id | uuid | ✓ | Kunci utama |
| alert_type | varchar(40) | ✓ | `lonjakan_harga\|kekurangan_pasokan\|mutu` |
| severity | varchar(20) | ✓ | `rendah\|sedang\|tinggi` |
| commodity_id / region_id | uuid | | FK |
| title | varchar(200) | ✓ | Judul |
| message | text | ✓ | Penjelasan |
| payload | jsonb | ✓ | Data pemicu (angka nyata) |
| status | varchar(20) | ✓ `aktif` | `aktif\|diakui\|selesai` |
| acknowledged_by / acknowledged_at | uuid / timestamptz | | Pengakuan |
| resolved_at | timestamptz | | Penyelesaian |

## 7. Skema `valuechain`

### 7.1 `processing_plant`
| Kolom | Tipe | NN | Keterangan |
|---|---|---|---|
| id | uuid | ✓ | Kunci utama |
| name | varchar(160) | ✓ | Nama pabrik |
| plant_type | varchar(30) | ✓ | `kering\|sortir\|olahan\|kemas` |
| region_id | uuid | ✓ | FK |
| capacity_per_day | decimal(15,3) | ✓ | Kapasitas/hari |
| unit | varchar(20) | ✓ | Satuan |
| status | varchar(20) | ✓ | `aktif\|nonaktif` |
| deleted_at | timestamptz | | Hapus lunak |

### 7.2 `value_stage`
| Kolom | Tipe | NN | Keterangan |
|---|---|---|---|
| id | uuid | ✓ | Kunci utama |
| code | varchar(30) | ✓ UK | `segarkan\|kering\|sortir\|olah\|kemas` |
| name | varchar(80) | ✓ | Nama tahap |
| sequence_no | integer | ✓ | Urutan tahap |
| description | text | | Keterangan |

### 7.3 `value_lot`
| Kolom | Tipe | NN | Keterangan |
|---|---|---|---|
| id | uuid | ✓ | Kunci utama |
| lot_no | varchar(40) | ✓ UK | Nomor lot |
| commodity_id | uuid | ✓ | FK |
| plant_id | uuid | ✓ | FK |
| stage_id | uuid | ✓ | FK |
| source_region_id | uuid | ✓ | FK wilayah sumber |
| qty_in / qty_out | decimal(15,3) | ✓ | Jumlah masuk/keluar (CHECK: keluar ≤ masuk) |
| unit | varchar(20) | ✓ | Satuan |
| loss_pct | decimal(5,2) | ✓ | Susut 0–100 |
| unit_cost | decimal(18,2) | ✓ | Biaya per satuan |
| produced_at | timestamptz | ✓ | Waktu produksi |
| status | varchar(20) | ✓ | `draf\|aktif\|selesai` |
| evidence_id | uuid | | FK bukti |
| created_by | uuid | ✓ | FK |

### 7.4 `cost_component`
| Kolom | Tipe | NN | Keterangan |
|---|---|---|---|
| id | uuid | ✓ | Kunci utama |
| lot_id | uuid | ✓ | FK `value_lot.id` |
| component_code | varchar(40) | ✓ | `transportasi\|tenaga_kerja\|kemasan\|energi` |
| amount | decimal(18,2) | ✓ | Jumlah (≥ 0) |
| currency | varchar(3) | ✓ `IDR` | Mata uang |
| incurred_at | timestamptz | ✓ | Waktu biaya |
| evidence_id | uuid | | FK bukti (nota) |

### 7.5 `margin_analysis`
| Kolom | Tipe | NN | Keterangan |
|---|---|---|---|
| id | uuid | ✓ | Kunci utama |
| lot_id / stage_id | uuid | ✓ | FK |
| revenue | decimal(18,2) | ✓ | Pendapatan |
| cost | decimal(18,2) | ✓ | Biaya |
| margin | decimal(18,2) | ✓ | Pendapatan − biaya |
| margin_pct | decimal(5,2) | ✓ | Margin % |
| method_version | varchar(40) | ✓ | Versi metode perhitungan |
| computed_at | timestamptz | ✓ | Waktu hitung ulang |

## 8. Skema `commerce`

### 8.1 `seller`
| Kolom | Tipe | NN | Keterangan |
|---|---|---|---|
| id | uuid | ✓ | Kunci utama |
| org_id | uuid | ✓ | FK `organization.id` |
| name | varchar(160) | ✓ | Nama usaha |
| npwp | varchar(30) | | NPWP |
| contact_email | varchar(160) | | Kontak |
| contact_phone_enc | bytea | | Telepon terenkripsi |
| verify_status | varchar(20) | ✓ `menunggu` | `menunggu\|terverifikasi\|ditolak` |
| verified_by / verified_at | uuid / timestamptz | | Verifikator & waktu |
| rating_avg | decimal(3,2) | | Rata-rata ulasan (0–5) |
| status | varchar(20) | ✓ | `aktif\|nonaktif` |
| deleted_at | timestamptz | | Hapus lunak |

### 8.2 `product_category`
| Kolom | Tipe | NN | Keterangan |
|---|---|---|---|
| id | uuid | ✓ | Kunci utama |
| code | varchar(40) | ✓ UK | Kode kategori |
| name | varchar(120) | ✓ | Nama |
| parent_id | uuid | | FK (hierarki) |
| status | varchar(20) | ✓ | `aktif\|nonaktif` |

### 8.3 `product`
| Kolom | Tipe | NN | Keterangan |
|---|---|---|---|
| id | uuid | ✓ | Kunci utama |
| seller_id | uuid | ✓ | FK |
| category_id | uuid | | FK |
| name | varchar(200) | ✓ | Nama produk |
| description | text | | Deskripsi |
| unit | varchar(30) | ✓ | Satuan jual |
| price | decimal(18,2) | ✓ | Harga (> 0) |
| currency | varchar(3) | ✓ `IDR` | Mata uang |
| stock_qty | decimal(15,3) | ✓ 0 | Stok (≥ 0) |
| reserved_qty | decimal(15,3) | ✓ 0 | Stok dipesan |
| min_order_qty | decimal(15,3) | ✓ 1 | Minimal beli |
| status | varchar(20) | ✓ | `aktif\|nonaktif\|habis` |
| version | integer | ✓ 1 | Kunci optimistis |
| deleted_at | timestamptz | | Hapus lunak |

### 8.4 `product_image`
| Kolom | Tipe | NN | Keterangan |
|---|---|---|---|
| id | uuid | ✓ | Kunci utama |
| product_id | uuid | ✓ | FK |
| storage_key | varchar(512) | ✓ | Lokasi gambar |
| hash_sha256 | varchar(64) | ✓ | Sidik jari |
| sort_order | integer | ✓ 0 | Urutan tampil |

### 8.5 `inventory_movement`
| Kolom | Tipe | NN | Keterangan |
|---|---|---|---|
| id | uuid | ✓ | Kunci utama |
| product_id | uuid | ✓ | FK |
| move_type | varchar(20) | ✓ | `masuk\|keluar\|penyesuaian\|cadangan\|lepas` |
| qty | decimal(15,3) | ✓ | Jumlah (> 0) |
| ref_type | varchar(40) | ✓ | `pesanan\|penyesuaian\|penerimaan` |
| ref_id | uuid | ✓ | Rujukan transaksi |
| reason | varchar(200) | | Wajib untuk `penyesuaian` |
| created_by | uuid | ✓ | FK |

`uq (product_id, ref_type, ref_id, move_type)` — anti-gerbang ganda.

### 8.6 `sales_order`
| Kolom | Tipe | NN | Keterangan |
|---|---|---|---|
| id | uuid | ✓ | Kunci utama |
| order_no | varchar(30) | ✓ UK | Nomor pesanan |
| buyer_user_id | uuid | | FK pembeli |
| buyer_org_id | uuid | | FK organisasi pembeli |
| status | varchar(30) | ✓ | `draf\|menunggu_pembayaran\|dibayar\|dikirim\|selesai\|dibatalkan` |
| subtotal | decimal(18,2) | ✓ | Jumlah item |
| total_amount | decimal(18,2) | ✓ | Total (CHECK: = subtotal + ongkir bila ada) |
| currency | varchar(3) | ✓ `IDR` | Mata uang |
| idempotency_key | varchar(80) | ✓ UK | Kunci anti-dobel |
| version | integer | ✓ 1 | Kunci optimistis |
| created_by | uuid | ✓ | FK |
| placed_at / updated_at | timestamptz | ✓ | Waktu |
| cancelled_reason | varchar(200) | | Wajib bila dibatalkan |

### 8.7 `order_item`
| Kolom | Tipe | NN | Keterangan |
|---|---|---|---|
| id | uuid | ✓ | Kunci utama |
| order_id | uuid | ✓ | FK (CASCADE) |
| product_id | uuid | ✓ | FK (RESTRICT) |
| product_name | varchar(200) | ✓ | Salinan nama saat pesan |
| qty | decimal(15,3) | ✓ | (> 0) |
| unit_price | decimal(18,2) | ✓ | Harga saat pesan |
| subtotal | decimal(18,2) | ✓ | qty × harga (CHECK) |

### 8.8 `payment`
| Kolom | Tipe | NN | Keterangan |
|---|---|---|---|
| id | uuid | ✓ | Kunci utama |
| order_id | uuid | ✓ | FK |
| provider | varchar(40) | ✓ | Penyedia pembayaran |
| external_ref | varchar(120) | ✓ UK | Referensi luar |
| amount | decimal(18,2) | ✓ | (= total pesanan) |
| currency | varchar(3) | ✓ | Mata uang |
| status | varchar(20) | ✓ | `menunggu\|sukses\|gagal\|dikembalikan` |
| method | varchar(40) | | `qris\|transfer\|va\|kartu` |
| verified_at | timestamptz | | Waktu verifikasi server |
| failure_reason | varchar(200) | | Alasan gagal |

### 8.9 `shipment`
| Kolom | Tipe | NN | Keterangan |
|---|---|---|---|
| id | uuid | ✓ | Kunci utama |
| order_id | uuid | ✓ | FK |
| carrier | varchar(80) | ✓ | Kurir |
| tracking_no | varchar(80) | ✓ UK (bersama kurir) | Nomor resi |
| status | varchar(20) | ✓ | `disiapkan\|dikirim\|diterima` |
| shipped_at / received_at | timestamptz | | Waktu kirim/terima |

## 9. Skema `tourism`

### 9.1 `destination`
| Kolom | Tipe | NN | Keterangan |
|---|---|---|---|
| id | uuid | ✓ | Kunci utama |
| code | varchar(40) | ✓ UK | Kode destinasi |
| name | varchar(200) | ✓ | Nama |
| category | varchar(30) | ✓ | `alam\|budaya\|bahari\|belanja` |
| region_id | uuid | ✓ | FK |
| address | varchar(255) | | Alamat |
| geom | geometry(Point,4326) | | Lokasi |
| entrance_fee | decimal(18,2) | ✓ 0 | Biaya masuk |
| currency | varchar(3) | ✓ `IDR` | Mata uang |
| opening_hours | jsonb | | Jam buka per hari |
| status | varchar(20) | ✓ | `aktif\|nonaktif\|renovasi` |
| verified_by | uuid | | FK verifikator |
| deleted_at | timestamptz | | Hapus lunak |

### 9.2 `tour_package`
| Kolom | Tipe | NN | Keterangan |
|---|---|---|---|
| id | uuid | ✓ | Kunci utama |
| code | varchar(40) | ✓ UK | Kode paket |
| destination_id | uuid | ✓ | FK |
| seller_id | uuid | | FK penyedia |
| name | varchar(200) | ✓ | Nama paket |
| description | text | | Deskripsi |
| price | decimal(18,2) | ✓ | Harga per orang |
| currency | varchar(3) | ✓ `IDR` | Mata uang |
| duration_days | integer | ✓ | Durasi (hari) |
| capacity | integer | ✓ | Kapasitas tersisa |
| status | varchar(20) | ✓ | `aktif\|nonaktif` |
| deleted_at | timestamptz | | Hapus lunak |

### 9.3 `booking`
| Kolom | Tipe | NN | Keterangan |
|---|---|---|---|
| id | uuid | ✓ | Kunci utama |
| booking_no | varchar(30) | ✓ UK | Kode booking |
| package_id | uuid | ✓ | FK |
| booker_user_id | uuid | ✓ | FK pemesan |
| qty | integer | ✓ | Jumlah (≥ 1) |
| total_amount | decimal(18,2) | ✓ | (CHECK: = qty × harga paket saat pesan) |
| currency | varchar(3) | ✓ | Mata uang |
| status | varchar(30) | ✓ | `menunggu_pembayaran\|dibayar\|dibatalkan\|selesai` |
| idempotency_key | varchar(80) | ✓ UK | Anti-dobel |
| version | integer | ✓ 1 | Kunci optimistis |
| booked_at / updated_at | timestamptz | ✓ | Waktu |
| cancelled_reason | varchar(200) | | Wajib bila dibatalkan |

### 9.4 `booking_payment`
| Kolom | Tipe | NN | Keterangan |
|---|---|---|---|
| id | uuid | ✓ | Kunci utama |
| booking_id | uuid | ✓ | FK |
| provider | varchar(40) | ✓ | Penyedia |
| external_ref | varchar(120) | ✓ UK | Referensi luar |
| amount | decimal(18,2) | ✓ | Jumlah |
| status | varchar(20) | ✓ | `menunggu\|sukses\|gagal\|dikembalikan` |
| verified_at | timestamptz | | Verifikasi server |

### 9.5 `visitor_stat`
| Kolom | Tipe | NN | Keterangan |
|---|---|---|---|
| id | uuid | ✓ | Kunci utama |
| destination_id | uuid | ✓ | FK |
| period_month | date | ✓ | Tanggal 1 bulan |
| visitor_count | integer | ✓ | Jumlah (≥ 0) |
| source_type | varchar(30) | ✓ | `reservasi\|laporan_manual\|gerbang` |
| evidence_id | uuid | ✓ | FK bukti (wajib) |
| created_by | uuid | ✓ | FK |

`uq (destination_id, period_month, source_type)`.

### 9.6 `tourism_review`
| Kolom | Tipe | NN | Keterangan |
|---|---|---|---|
| id | uuid | ✓ | Kunci utama |
| booking_id | uuid | ✓ UK | FK — hanya satu ulasan per booking |
| destination_id | uuid | ✓ | FK |
| rating | integer | ✓ | 1–5 (CHECK) |
| comment | text | | Komentar |
| status | varchar(20) | ✓ `aktif` | `aktif\|disembunyikan` |

## 10. Skema `heritage`

### 10.1 `heritage_site`
| Kolom | Tipe | NN | Keterangan |
|---|---|---|---|
| id | uuid | ✓ | Kunci utama |
| code | varchar(40) | ✓ UK | Kode situs |
| name | varchar(200) | ✓ | Nama |
| category | varchar(30) | ✓ | `situs\|bangunan\|sakral\|alam` |
| designation_level | varchar(30) | ✓ | `nasional\|daerah\|belum_ditetapkan` |
| region_id | uuid | ✓ | FK |
| address | varchar(255) | | Alamat |
| geom | geometry(Point,4326) | | Lokasi |
| description | text | | Deskripsi |
| status | varchar(20) | ✓ | `aktif\|nonaktif` |
| deleted_at | timestamptz | | Hapus lunak |

### 10.2 `artifact`
| Kolom | Tipe | NN | Keterangan |
|---|---|---|---|
| id | uuid | ✓ | Kunci utama |
| code | varchar(40) | ✓ UK | Kode artefak |
| site_id | uuid | ✓ | FK situs |
| name | varchar(200) | ✓ | Nama |
| era | varchar(80) | | Zaman |
| condition | varchar(30) | ✓ | `baik\|rusak\|hilang` |
| custody_org_id | uuid | | FK lembaga penjaga |
| description | text | | Deskripsi |
| evidence_id | uuid | | FK bukti (foto) |
| status | varchar(20) | ✓ | `aktif\|nonaktif` |
| deleted_at | timestamptz | | Hapus lunak |

### 10.3 `cultural_event`
| Kolom | Tipe | NN | Keterangan |
|---|---|---|---|
| id | uuid | ✓ | Kunci utama |
| name | varchar(200) | ✓ | Nama acara |
| site_id | uuid | | FK situs |
| held_at | timestamptz | ✓ | Waktu pelaksanaan |
| description | text | | Deskripsi |
| organizer | varchar(160) | | Penyelenggara |
| evidence_id | uuid | | FK bukti |
| status | varchar(20) | ✓ | `rencana\|selesai\|dibatalkan` |
| deleted_at | timestamptz | | Hapus lunak |

### 10.4 `archive_document`
| Kolom | Tipe | NN | Keterangan |
|---|---|---|---|
| id | uuid | ✓ | Kunci utama |
| code | varchar(40) | ✓ UK | Kode arsip |
| doc_type | varchar(40) | ✓ | `naskah\|foto\|video\|audio\|lainnya` |
| title | varchar(200) | ✓ | Judul |
| site_id | uuid | | FK situs |
| artifact_id | uuid | | FK artefak |
| storage_key | varchar(512) | ✓ UK | Lokasi berkas |
| hash_sha256 | varchar(64) | ✓ UK | Sidik jari |
| evidence_id | uuid | | FK bukti terkait |
| uploaded_by | uuid | ✓ | FK |
| deleted_at | timestamptz | | Hapus lunak |

## 11. Skema `investment`

### 11.1 `investment_opportunity`
| Kolom | Tipe | NN | Keterangan |
|---|---|---|---|
| id | uuid | ✓ | Kunci utama |
| code | varchar(40) | ✓ UK | Kode peluang |
| title | varchar(200) | ✓ | Judul |
| sector | varchar(40) | ✓ | `pala\|cengkeh\|pariwisata\|umkm\|perikanan\|lainnya` |
| region_id | uuid | ✓ | FK |
| description | text | ✓ | Uraian |
| capex_amount | decimal(18,2) | ✓ | Kebutuhan modal (> 0) |
| currency | varchar(3) | ✓ `IDR` | Mata uang |
| expected_irr_pct | decimal(5,2) | | Perkiraan IRR % |
| jobs_estimated | integer | | Perkiraan lapangan kerja |
| status | varchar(20) | ✓ `draf` | `draf\|terbit\|ditutup` |
| created_by / verified_by | uuid | | FK |
| published_at / closed_at | timestamptz | | Waktu terbit/tutup |
| deleted_at | timestamptz | | Hapus lunak |

### 11.2 `investor`
| Kolom | Tipe | NN | Keterangan |
|---|---|---|---|
| id | uuid | ✓ | Kunci utama |
| org_id | uuid | | FK organisasi |
| name | varchar(160) | ✓ | Nama |
| investor_type | varchar(30) | ✓ | `perorangan\|badan_usaha\|lembaga` |
| contact_email | varchar(160) | | Kontak |
| contact_phone_enc | bytea | | Terenkripsi |
| verified_at | timestamptz | | Waktu verifikasi |
| status | varchar(20) | ✓ | `aktif\|nonaktif` |
| deleted_at | timestamptz | | Hapus lunak |

### 11.3 `expression_of_interest`
| Kolom | Tipe | NN | Keterangan |
|---|---|---|---|
| id | uuid | ✓ | Kunci utama |
| opportunity_id | uuid | ✓ | FK |
| investor_id | uuid | ✓ | FK |
| amount | decimal(18,2) | ✓ | Nilai minat |
| message | text | | Pesan |
| status | varchar(20) | ✓ `baru` | `baru\|diproses\|diterima\|ditolak` |
| created_at | timestamptz | ✓ | Waktu |

`uq (opportunity_id, investor_id)`.

### 11.4 `investment_project`
| Kolom | Tipe | NN | Keterangan |
|---|---|---|---|
| id | uuid | ✓ | Kunci utama |
| opportunity_id | uuid | ✓ | FK |
| name | varchar(200) | ✓ | Nama proyek |
| budget | decimal(18,2) | ✓ | Anggaran |
| currency | varchar(3) | ✓ `IDR` | Mata uang |
| status | varchar(20) | ✓ | `rencana\|berjalan\|selesai\|dibatalkan` |
| started_at / ended_at | date | | Waktu |

## 12. Skema `system`

### 12.1 `app_config`
| Kolom | Tipe | NN | Keterangan |
|---|---|---|---|
| id | uuid | ✓ | Kunci utama |
| config_key | varchar(120) | ✓ UK | Kunci |
| config_value | jsonb | ✓ | Nilai |
| description | varchar(255) | | Keterangan |
| is_secret | boolean | ✓ false | Rahasia (tidak ditampilkan penuh) |
| updated_by | uuid | FK | Pengubah |
| updated_at | timestamptz | ✓ | Waktu |

### 12.2 `job_definition`
| Kolom | Tipe | NN | Keterangan |
|---|---|---|---|
| id | uuid | ✓ | Kunci utama |
| code | varchar(60) | ✓ UK | Kode pekerjaan |
| name | varchar(160) | ✓ | Nama |
| cron_expression | varchar(60) | ✓ | Jadwal |
| handler | varchar(160) | ✓ | Penangan |
| is_enabled | boolean | ✓ true | Aktif |
| last_run_at | timestamptz | | Terakhir berjalan |

### 12.3 `job_run`
| Kolom | Tipe | NN | Keterangan |
|---|---|---|---|
| id | uuid | ✓ | Kunci utama |
| job_id | uuid | ✓ | FK |
| started_at / finished_at | timestamptz | ✓ / opsional | Waktu |
| status | varchar(20) | ✓ | `berjalan\|sukses\|gagal` |
| message | text | | Pesan hasil |
| stats | jsonb | | Statistik nyata (baris diproses, dst.) |

### 12.4 `backup_record`
| Kolom | Tipe | NN | Keterangan |
|---|---|---|---|
| id | uuid | ✓ | Kunci utama |
| backup_type | varchar(20) | ✓ | `penuh\|inkremental` |
| scope | varchar(30) | ✓ | `basis_data\|berkas` |
| storage_key | varchar(512) | ✓ UK | Lokasi cadangan |
| size_bytes | bigint | ✓ | Ukuran |
| hash_sha256 | varchar(64) | ✓ | Sidik jari |
| encrypted | boolean | ✓ true | Terenkripsi |
| taken_at | timestamptz | ✓ | Waktu |
| verified_at | timestamptz | | Waktu verifikasi |
| verify_status | varchar(20) | ✓ `belum` | `belum\|lulus\|gagal` |
| taken_by | uuid | | FK (atau `sistem`) |

### 12.5 `recovery_test`
| Kolom | Tipe | NN | Keterangan |
|---|---|---|---|
| id | uuid | ✓ | Kunci utama |
| backup_id | uuid | ✓ | FK cadangan |
| started_at / finished_at | timestamptz | ✓ | Waktu |
| status | varchar(20) | ✓ | `lulus\|gagal` |
| restored_objects | integer | ✓ | Objek dipulihkan |
| rpo_minutes | integer | ✓ | RPO terukur |
| rto_minutes | integer | ✓ | RTO terukur |
| notes | text | | Catatan |
| tested_by | uuid | FK | Penguji |

## 13. Skema `integrity`

### 13.1 `check_definition`
| Kolom | Tipe | NN | Keterangan |
|---|---|---|---|
| id | uuid | ✓ | Kunci utama |
| code | varchar(20) | ✓ UK | `DIE-001`, `REC-002`, ... |
| engine | varchar(10) | ✓ | `DIE\|DLE\|TIE\|REC\|EAE\|RVE\|DEP\|RIE` |
| name | varchar(160) | ✓ | Nama pemeriksaan |
| rule_description | text | ✓ | Aturan pemeriksaan (Bahasa Indonesia) |
| rule_sql | text | ✓ | Kueri pemeriksaan nyata |
| severity_default | varchar(20) | ✓ | `informasi\|rendah\|sedang\|tinggi\|kritis` |
| schedule | varchar(30) | ✓ | `harian\|tiap_jam\|manual` |
| is_enabled | boolean | ✓ true | Aktif |
| recommendation_template | text | ✓ | Rekomendasi perbaikan |

### 13.2 `integrity_run`
| Kolom | Tipe | NN | Keterangan |
|---|---|---|---|
| id | uuid | ✓ | Kunci utama |
| engine | varchar(10) | ✓ | Mesin |
| started_at / finished_at | timestamptz | ✓ | Waktu |
| checks_run / passed_count / failed_count | integer | ✓ | Hasil nyata |
| status | varchar(20) | ✓ | `sukses\|gagal\|sebagian` |
| message | text | | Pesan |

### 13.3 `integrity_finding`
| Kolom | Tipe | NN | Keterangan |
|---|---|---|---|
| id | uuid | ✓ | Kunci utama |
| run_id | uuid | ✓ | FK |
| check_id | uuid | ✓ | FK |
| engine | varchar(10) | ✓ | Mesin |
| severity | varchar(20) | ✓ | Keparahan |
| entity_type | varchar(60) | | Entitas terdampak |
| entity_id | uuid | | Baris terdampak |
| source_table | varchar(80) | ✓ | **Sumber kesalahan** |
| source_pk | varchar(80) | ✓ | Baris sumber |
| title | varchar(200) | ✓ | Judul temuan |
| detail | text | ✓ | Rincian |
| recommendation | text | ✓ | **Rekomendasi perbaikan** |
| status | varchar(20) | ✓ `terbuka` | `terbuka\|ditindaklanjuti\|selesai\|abaikan` |
| detected_at | timestamptz | ✓ | **Waktu pemeriksaan** |
| resolved_by / resolved_at / resolution_note | — | | Penyelesaian |

### 13.4 `lineage_edge`
| Kolom | Tipe | NN | Keterangan |
|---|---|---|---|
| id | uuid | ✓ | Kunci utama |
| source_entity / source_id | varchar / uuid | ✓ | Asal |
| target_entity / target_id | varchar / uuid | ✓ | Tujuan |
| relation | varchar(40) | ✓ | `diturunkan_dari\|dikumpulkan_dari\|diimpor_dari` |
| transform_note | text | | Cara transformasi |
| created_at | timestamptz | ✓ | Waktu |

`uq (source_entity, source_id, target_entity, target_id, relation)`.

### 13.5 `reconciliation_run` & `reconciliation_item`
| Tabel | Kolom utama | Keterangan |
|---|---|---|
| reconciliation_run | id, code (UK), period_start, period_end, status (`berjalan\|lulus\|ada_selisih`), started_at, finished_at, message | Satu periode rekonsiliasi |
| reconciliation_item | id, run_id, entity_type, entity_id, expected_value, actual_value, difference, unit, status (`cocok\|selisih\|diselesaikan`), resolution, resolved_by, resolved_at | Selisih per objek |

### 13.6 `risk_rule`
| Kolom | Tipe | NN | Keterangan |
|---|---|---|---|
| id | uuid | ✓ | Kunci utama |
| code | varchar(40) | ✓ UK | Kode aturan |
| name | varchar(160) | ✓ | Nama |
| expression | text | ✓ | Ekspresi aturan risiko |
| severity | varchar(20) | ✓ | Keparahan bila terpicu |
| is_enabled | boolean | ✓ true | Aktif |

---

## 14. Ringkasan batasan penting (ditegakkan basis data)

| Jenis | Contoh | Mencegah |
|---|---|---|
| Unique | `field_record.client_uuid`, `sales_order.idempotency_key`, `market_price(commodity,grade,wilayah,waktu,sumber)` | Transaksi & catatan ganda |
| Foreign key | seluruh `*_id` | Relasi yatim |
| Check | `product.stock_qty >= 0`, `qty_out <= qty_in`, `rating 1..5` | Data tidak masuk akal |
| Indeks | GiST geometri, indeks parsial `deleted_at IS NULL`, indeks waktu | Kueri lambat & tampilan duplikat |
| Append-only | `audit_log` berantai hash | Penghapusan jejak |
| Wajib sumber | `indicator_value.evidence_id`, `visitor_stat.evidence_id`, `lineage_edge` | Laporan tanpa sumber |

**Status kamus data: TUNTAS.** Dasar implementasi migrasi Sprint 1.
