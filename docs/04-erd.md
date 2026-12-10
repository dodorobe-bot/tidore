# 04 — ERD Lengkap (Entity Relationship Diagram)

**Proyek:** TIDORE HUB
**Versi:** 1.0 · **Tanggal:** 9 Desember 2026
**Status:** Tuntas untuk Sprint 0 · **Pendamping:** `06-data-dictionary.md` (detail kolom), `03-arsitektur-sistem.md` §4 (pemisahan skema)
**Basis data:** PostgreSQL 16 + PostGIS 3.4 — satu basis data `tidorehub`, skema per modul.

---

## 1. Aturan global model data

| No | Aturan |
|---|---|
| 1 | Kunci utama selalu `uuid` (default `gen_random_uuid()`), disimpan sebagai kolom `id`. |
| 2 | Nama tabel `snake_case` jamak; nama kolom `snake_case`. |
| 3 | Foreign key selalu `*_id` dan **wajib** punya batasan `FOREIGN KEY ... ON DELETE` yang ditentukan (RESTRICT untuk data transaksi, SET NULL untuk referensi opsional, CASCADE hanya untuk tabel milik penuh seperti `order_item`). |
| 4 | Tidak ada relasi yatim: setiap `*__id` wajib terisi atau `NULL` yang memang diizinkan secara eksplisit. |
| 5 | Waktu: `timestamptz` (UTC). Kolom `created_at`/`updated_at` wajib pada setiap tabel. |
| 6 | Keuangan: `decimal(18,2)` + kolom `currency` (default `'IDR'`). Kuantitas: `decimal(15,3)`. Persentase: `decimal(5,2)`. |
| 7 | Data master: `deleted_at` (penghapusan lunak) + indeks parsial `WHERE deleted_at IS NULL`. Data transaksi tidak dihapus, dibatalkan lewat status. |
| 8 | Setiap tabel punya batasan `UNIQUE` untuk mencegah duplikasi bisnis (lihat tiap skema). |
| 9 | Setiap tabel punya `CHECK` untuk batas nilai (mis. `qty >= 0`, `rating BETWEEN 1 AND 5`). |
| 10 | Data spasial: `geometry(..., 4326)` + indeks GiST. |
| 11 | Data pribadi sensitif (NIK, telepon, NPWP) disimpan ter-hash/terenkripsi: `*_hash`, `*_enc`. |
| 12 | Log audit (`identity.audit_log`) hanya-append: tanpa `UPDATE`/`DELETE`, berantai hash. |

Penamaan batasan: `pk_{tabel}`, `uq_{tabel}_{kolom}`, `ck_{tabel}_{kolom}`, `fk_{tabel}_{kolom}`, `ix_{tabel}_{kolom}`.

---

## 2. Skema `identity` — Manajemen Identitas

```mermaid
erDiagram
    region ||--o{ region : "parent_region_id (hierarki)"
    region ||--o{ organization : "region_id"
    organization ||--o{ organization : "parent_org_id"
    organization ||--o{ user_role : "org_id (cakupan)"
    region ||--o{ user_role : "region_id (cakupan)"
    app_user ||--o{ mfa_factor : "user_id"
    app_user ||--o{ user_role : "user_id"
    app_user ||--o{ user_session : "user_id"
    app_user ||--o{ audit_log : "actor_user_id"
    app_user ||--o{ login_attempt : "user_id"
    role ||--o{ user_role : "role_id"
    role ||--o{ role_permission : "role_id"
    permission ||--o{ role_permission : "permission_id"

    region {
        uuid id PK
        uuid parent_region_id FK
        varchar code UK "mis. 82.71.01"
        varchar name
        varchar level "provinsi|kota|kecamatan|kelurahan"
        geometry geom "MultiPolygon 4326"
        varchar status
        timestamptz deleted_at
    }
    organization {
        uuid id PK
        varchar name
        varchar org_type "pemerintah|poktan|umkm|investor|lainnya"
        uuid parent_org_id FK
        uuid region_id FK
        varchar status
        timestamptz deleted_at
    }
    app_user {
        uuid id PK
        varchar username UK
        varchar email UK
        bytea phone_enc
        varchar password_hash "Argon2id"
        varchar password_algo
        boolean mfa_enabled
        varchar status "aktif|terkunci|nonaktif"
        timestamptz locked_until
        timestamptz last_login_at
        timestamptz deleted_at
    }
    mfa_factor {
        uuid id PK
        uuid user_id FK
        varchar type "totp"
        bytea secret_enc
        varchar status
        timestamptz last_used_at
    }
    role {
        uuid id PK
        varchar code UK "SUPER_ADMIN dst."
        varchar name
        varchar scope_level "global|wilayah|organisasi"
        boolean is_system
    }
    permission {
        uuid id PK
        varchar code UK "modul.aksi"
        varchar resource
        varchar action
    }
    role_permission {
        uuid role_id FK
        uuid permission_id FK
    }
    user_role {
        uuid id PK
        uuid user_id FK
        uuid role_id FK
        uuid org_id FK
        uuid region_id FK
        timestamptz assigned_at
        uuid assigned_by FK
    }
    user_session {
        uuid id PK
        uuid user_id FK
        varchar token_hash UK
        varchar device_name
        inet ip_address
        timestamptz issued_at
        timestamptz expires_at
        timestamptz revoked_at
    }
    audit_log {
        bigint seq PK
        uuid id
        uuid actor_user_id FK
        varchar action
        varchar entity_type
        uuid entity_id
        varchar entry_hash UK "rantai hash"
        varchar prev_hash
        timestamptz created_at
    }
    login_attempt {
        uuid id PK
        uuid user_id FK
        varchar username
        inet ip_address
        boolean succeeded
        varchar failure_reason
        timestamptz attempted_at
    }
```

**Batasan kunci:** `uq_app_user_username`, `uq_app_user_email`, `uq_role_code`, `uq_permission_code`, `uq_user_role (user_id, role_id, org_id, region_id)`, `uq_audit_log_seq`, `ck_region_level`, `ck_login_attempt_succeeded`.
**Indeks:** `ix_user_role_user`, `ix_audit_log_entity (entity_type, entity_id)`, `ix_audit_log_created_at`, `ix_user_session_user_expired (user_id) WHERE revoked_at IS NULL`.

## 3. Skema `evidence` — Manajemen Bukti

```mermaid
erDiagram
    evidence_item ||--o{ evidence_link : "evidence_id"
    evidence_item ||--o{ evidence_access_log : "evidence_id"
    app_user ||--o{ evidence_item : "uploaded_by (identity.app_user)"
    app_user ||--o{ evidence_link : "linked_by (identity.app_user)"
    app_user ||--o{ evidence_access_log : "user_id (identity.app_user)"

    evidence_item {
        uuid id PK
        varchar doc_type "foto|pdf|spreadsheet|lainnya"
        varchar title
        varchar storage_key UK
        varchar mime_type
        bigint size_bytes
        varchar hash_sha256 UK
        varchar sensitivity "publik|internal|terbatas|pribadi"
        varchar status
        timestamptz retention_until
        timestamptz deleted_at
    }
    evidence_link {
        uuid id PK
        uuid evidence_id FK
        varchar entity_type
        uuid entity_id
        varchar relation "pendukung|sumber_laporan|bukti_transaksi"
    }
    evidence_access_log {
        uuid id PK
        uuid evidence_id FK
        uuid user_id FK
        varchar action "lihat|unduh"
        inet ip_address
        timestamptz accessed_at
    }
```

> Catatan: `entity_type` & `entity_id` adalah **tipe campuran (polymorphic)** — tidak punya FK ke tabel tertentu; integritasnya dijamin oleh **Mesin Integritas Dependensi (DEP)** yang memeriksa keberadaan baris rujukan. Kombinasi wajib unik: `uq_evidence_link (evidence_id, entity_type, entity_id, relation)`.

## 4. Skema `regional` — Kecerdasan Regional

```mermaid
erDiagram
    indicator ||--o{ indicator_value : "indicator_id"
    region ||--o{ indicator_value : "region_id (identity.region)"
    evidence_item ||--o{ indicator_value : "evidence_id"
    indicator_value ||--o{ economic_report : "sumber (dataset)"
    region ||--o{ kpi_definition : "region_id"

    indicator {
        uuid id PK
        varchar code UK "IPM, INFLASI, ..."
        varchar name
        varchar unit
        varchar frequency "harian|bulanan|tahunan"
        varchar source_org
        varchar status
    }
    indicator_value {
        uuid id PK
        uuid indicator_id FK
        uuid region_id FK
        date period_date
        decimal value
        varchar source_note
        uuid evidence_id FK
        timestamptz created_at
    }
    kpi_definition {
        uuid id PK
        varchar code UK
        varchar name
        text formula
        varchar unit
        decimal target_value
        uuid region_id FK
        varchar status
    }
    economic_report {
        uuid id PK
        varchar code UK
        varchar title
        date period_start
        date period_end
        varchar status "draf|terbit"
        jsonb dataset "cuplikan id indikator & nilai"
        uuid evidence_id FK
        timestamptz published_at
    }
```

**Batasan kunci:** `uq_indicator_value (indicator_id, region_id, period_date)` — mencegah nilai ganda; `ck_indicator_value_value` (nilai tidak NaN); wajib `evidence_id IS NOT NULL` saat `status = 'terbit'` (ditegakkan aplikasi + pemeriksaan DIE/EAE).

## 5. Skema `gis` — Pemetaan

```mermaid
erDiagram
    geo_layer ||--o{ geo_feature : "layer_id"
    region ||--o{ geo_feature : "region_id"
    geo_layer ||--o{ geo_import : "layer_id"
    app_user ||--o{ geo_import : "imported_by"

    geo_layer {
        uuid id PK
        varchar code UK
        varchar name
        varchar category "administrasi|pertanian|pariwisata|infrastruktur"
        varchar geometry_type "Point|Polygon|MultiPolygon|LineString"
        integer srid
        jsonb style_json
        boolean is_visible
    }
    geo_feature {
        uuid id PK
        uuid layer_id FK
        uuid region_id FK
        varchar name
        jsonb props
        geometry geom "sesuai geometry_type, 4326"
        varchar source
        timestamptz deleted_at
    }
    geo_import {
        uuid id PK
        uuid layer_id FK
        varchar filename
        varchar hash_sha256
        varchar status "sukses|sebagian|gagal"
        integer total_rows
        integer success_rows
        integer error_rows
        jsonb error_detail
    }
```

**Batasan:** `ck_geo_feature_geom` (`ST_IsValid(geom)`), indeks GiST `ix_geo_feature_geom`, `uq_geo_feature (layer_id, name) WHERE deleted_at IS NULL`.

## 6. Skema `farmer` — Keterhubungan Petani

```mermaid
erDiagram
    app_user ||--o{ farmer : "user_id"
    region ||--o{ farmer : "region_id"
    farmer_group ||--o{ farmer : "group_id"
    farmer ||--o{ plantation : "farmer_id"
    farmer ||--o{ field_record : "farmer_id"
    plantation ||--o{ field_record : "plantation_id"
    plantation ||--o{ crop_sample : "plantation_id"
    app_user ||--o{ field_record : "created_by"
    evidence_item ||--o{ crop_sample : "evidence_id"
    app_user ||--o{ sync_batch : "user_id"
    app_user ||--o{ crop_sample : "inspector_id"

    farmer_group {
        uuid id PK
        varchar code UK
        varchar name
        uuid region_id FK
        varchar status
        timestamptz deleted_at
    }
    farmer {
        uuid id PK
        uuid user_id FK
        uuid group_id FK
        uuid region_id FK
        varchar name
        varchar nik_hash UK
        bytea phone_enc
        decimal farm_size_ha
        varchar status
        timestamptz deleted_at
    }
    plantation {
        uuid id PK
        uuid farmer_id FK
        varchar name
        varchar crop_type "pala|cengkeh|lainnya"
        decimal area_ha
        geometry geom "Polygon 4326"
        date planted_at
        varchar status
        timestamptz deleted_at
    }
    field_record {
        uuid id PK
        uuid client_uuid UK "idempotensi offline"
        uuid farmer_id FK
        uuid plantation_id FK
        varchar record_type "panen|perawatan|pemupukan|hama"
        timestamptz recorded_at "waktu di perangkat"
        decimal qty
        varchar unit
        varchar crop_type
        text notes
        varchar source "online|offline"
        varchar device_id
        varchar sync_status "tertunda|diterima|ditolak|konflik"
        integer version
        timestamptz server_received_at
    }
    crop_sample {
        uuid id PK
        uuid plantation_id FK
        varchar grade "A|B|C"
        decimal moisture_pct
        decimal defect_pct
        date sample_date
        uuid inspector_id FK
        uuid evidence_id FK
    }
    sync_batch {
        uuid id PK
        varchar device_id
        uuid user_id FK
        timestamptz received_at
        integer total_items
        integer accepted_items
        integer rejected_items
        integer conflict_items
        jsonb detail
    }
```

**Batasan kunci:** `uq_field_record_client_uuid` (inti idempotensi offline), `uq_farmer_nik_hash`, `ck_crop_sample_moisture (0..100)`, `ck_field_record_qty (qty >= 0)`, `ck_sync_batch_jumlah (accepted + rejected + conflict = total)`.

## 7. Skema `spice` — Kecerdasan Komoditas Rempah

```mermaid
erDiagram
    commodity ||--o{ commodity_grade : "commodity_id"
    commodity ||--o{ market_price : "commodity_id"
    commodity_grade ||--o{ market_price : "grade_id"
    region ||--o{ market_price : "region_id"
    evidence_item ||--o{ market_price : "evidence_id"
    commodity ||--o{ production_record : "commodity_id"
    region ||--o{ production_record : "region_id"
    evidence_item ||--o{ production_record : "evidence_id"
    commodity ||--o{ price_forecast : "commodity_id"
    commodity ||--o{ spice_alert : "commodity_id"

    commodity {
        uuid id PK
        varchar code UK "PALA|CENGKEH"
        varchar name
        varchar unit
        varchar status
    }
    commodity_grade {
        uuid id PK
        uuid commodity_id FK
        varchar code UK "mis. A"
        varchar name
        jsonb spec
    }
    market_price {
        uuid id PK
        uuid commodity_id FK
        uuid grade_id FK
        uuid region_id FK
        decimal price
        varchar currency
        varchar source_type "pasar|koperasi|pengumpul|sistem"
        varchar source_name
        timestamptz observed_at
        uuid evidence_id FK
        uuid verified_by FK
        timestamptz verified_at
        varchar status "menunggu|terverifikasi|ditolak"
    }
    production_record {
        uuid id PK
        uuid commodity_id FK
        uuid region_id FK
        integer season_year
        varchar season_label "musim_1|musim_2"
        decimal qty
        varchar unit
        varchar source_note
        uuid evidence_id FK
        varchar status
    }
    price_forecast {
        uuid id PK
        uuid commodity_id FK
        uuid region_id FK
        date period_start
        date period_end
        decimal projected_supply
        decimal projected_demand
        decimal projected_price
        decimal confidence_pct
        varchar model_version
        jsonb source_dataset
        timestamptz generated_at
    }
    spice_alert {
        uuid id PK
        varchar alert_type "lonjakan_harga|kekurangan_pasokan|mutu"
        varchar severity "rendah|sedang|tinggi"
        uuid commodity_id FK
        uuid region_id FK
        varchar title
        text message
        jsonb payload
        varchar status "aktif|diakui|selesai"
        timestamptz acknowledged_at
    }
```

**Batasan kunci:** `uq_market_price (commodity_id, grade_id, region_id, observed_at, source_type)` — cegah harga ganda; `uq_production_record (commodity_id, region_id, season_year, season_label)`; `ck_market_price_price (price > 0)`.

## 8. Skema `valuechain` — Mesin Nilai Rempah

```mermaid
erDiagram
    processing_plant ||--o{ value_lot : "plant_id"
    value_stage ||--o{ value_lot : "stage_id"
    commodity ||--o{ value_lot : "commodity_id"
    region ||--o{ value_lot : "source_region_id"
    evidence_item ||--o{ value_lot : "evidence_id"
    value_lot ||--o{ cost_component : "lot_id"
    value_lot ||--o{ margin_analysis : "lot_id"
    value_stage ||--o{ margin_analysis : "stage_id"

    processing_plant {
        uuid id PK
        varchar name
        varchar plant_type "kering|sortir|olahan|kemas"
        uuid region_id FK
        decimal capacity_per_day
        varchar status
        timestamptz deleted_at
    }
    value_stage {
        uuid id PK
        varchar code UK "segarkan|kering|sortir|olah|kemas"
        varchar name
        integer sequence_no
    }
    value_lot {
        uuid id PK
        varchar lot_no UK
        uuid commodity_id FK
        uuid plant_id FK
        uuid stage_id FK
        uuid source_region_id FK
        decimal qty_in
        decimal qty_out
        varchar unit
        decimal loss_pct
        decimal unit_cost
        timestamptz produced_at
        varchar status
        uuid evidence_id FK
    }
    cost_component {
        uuid id PK
        uuid lot_id FK
        varchar component_code "transportasi|tenaga_kerja|kemasan|energi"
        decimal amount
        varchar currency
        timestamptz incurred_at
        uuid evidence_id FK
    }
    margin_analysis {
        uuid id PK
        uuid lot_id FK
        uuid stage_id FK
        decimal revenue
        decimal cost
        decimal margin
        decimal margin_pct
        varchar method_version
        timestamptz computed_at
    }
```

**Batasan:** `ck_value_lot_qty (qty_out <= qty_in)`, `ck_value_lot_loss (loss_pct BETWEEN 0 AND 100)`, `ck_cost_component_amount (amount >= 0)`; margin **dihitung** dari `value_lot` + `cost_component` (tidak disimpan sebagai angka manual).

## 9. Skema `commerce` — Perdagangan Lokal

```mermaid
erDiagram
    organization ||--o{ seller : "org_id"
    seller ||--o{ product : "seller_id"
    product_category ||--o{ product : "category_id"
    product_category ||--o{ product_category : "parent_id"
    product ||--o{ product_image : "product_id"
    product ||--o{ inventory_movement : "product_id"
    app_user ||--o{ sales_order : "buyer_user_id"
    sales_order ||--o{ order_item : "order_id"
    product ||--o{ order_item : "product_id"
    sales_order ||--o{ payment : "order_id"
    sales_order ||--o{ shipment : "order_id"
    app_user ||--o{ sales_order : "created_by"

    seller {
        uuid id PK
        uuid org_id FK
        varchar name
        varchar npwp
        varchar verify_status "menunggu|terverifikasi|ditolak"
        uuid verified_by FK
        timestamptz verified_at
        decimal rating_avg
        varchar status
        timestamptz deleted_at
    }
    product_category {
        uuid id PK
        varchar code UK
        varchar name
        uuid parent_id FK
        varchar status
    }
    product {
        uuid id PK
        uuid seller_id FK
        uuid category_id FK
        varchar name
        text description
        varchar unit
        decimal price
        varchar currency
        decimal stock_qty
        decimal reserved_qty
        decimal min_order_qty
        varchar status "aktif|nonaktif|habis"
        integer version "optimistic locking"
        timestamptz deleted_at
    }
    inventory_movement {
        uuid id PK
        uuid product_id FK
        varchar move_type "masuk|keluar|penyesuaian|cadangan|lepas"
        decimal qty
        varchar ref_type "pesanan|penyesuaian|penerimaan"
        uuid ref_id
        varchar reason
        uuid created_by FK
        timestamptz created_at
    }
    sales_order {
        uuid id PK
        varchar order_no UK
        uuid buyer_user_id FK
        uuid buyer_org_id FK
        varchar status "draf|menunggu_pembayaran|dibayar|dikirim|selesai|dibatalkan"
        decimal subtotal
        decimal total_amount
        varchar currency
        varchar idempotency_key UK
        integer version
        timestamptz placed_at
        timestamptz updated_at
    }
    order_item {
        uuid id PK
        uuid order_id FK
        uuid product_id FK
        varchar product_name "salinan saat pesan"
        decimal qty
        decimal unit_price
        decimal subtotal
    }
    payment {
        uuid id PK
        uuid order_id FK
        varchar provider
        varchar external_ref
        decimal amount
        varchar currency
        varchar status "menunggu|sukses|gagal|dikembalikan"
        varchar method
        timestamptz verified_at
        timestamptz created_at
    }
    shipment {
        uuid id PK
        uuid order_id FK
        varchar carrier
        varchar tracking_no
        varchar status "disiapkan|dikirim|diterima"
        timestamptz shipped_at
        timestamptz received_at
    }
```

**Batasan kunci:** `uq_sales_order_order_no`, `uq_sales_order_idempotency_key`, `uq_payment (provider, external_ref)`, `uq_shipment_tracking (carrier, tracking_no)`.
**Aturan transaksi:** pengurangan stok dilakukan dalam transaksi yang sama dengan pembuatan pesanan; `inventory_movement` wajib dibuat untuk setiap perubahan stok; **rekening stok = `product.stock_qty` harus selalu = Σ `inventory_movement`** (dicek REC harian).

## 10. Skema `tourism` — Manajemen Pariwisata

```mermaid
erDiagram
    region ||--o{ destination : "region_id"
    destination ||--o{ tour_package : "destination_id"
    seller ||--o{ tour_package : "seller_id"
    app_user ||--o{ booking : "booker_user_id"
    tour_package ||--o{ booking : "package_id"
    booking ||--o{ booking_payment : "booking_id"
    booking ||--o{ tourism_review : "booking_id"
    destination ||--o{ tourism_review : "destination_id"
    destination ||--o{ visitor_stat : "destination_id"
    evidence_item ||--o{ visitor_stat : "evidence_id"

    destination {
        uuid id PK
        varchar code UK
        varchar name
        varchar category "alam|budaya|bahari|belanja"
        uuid region_id FK
        geometry geom "Point 4326"
        decimal entrance_fee
        varchar currency
        jsonb opening_hours
        varchar status "aktif|nonaktif|renovasi"
        timestamptz deleted_at
    }
    tour_package {
        uuid id PK
        varchar code UK
        uuid destination_id FK
        uuid seller_id FK
        varchar name
        decimal price
        varchar currency
        integer duration_days
        integer capacity
        varchar status
        timestamptz deleted_at
    }
    booking {
        uuid id PK
        varchar booking_no UK
        uuid package_id FK
        uuid booker_user_id FK
        integer qty
        decimal total_amount
        varchar currency
        varchar status "menunggu_pembayaran|dibayar|dibatalkan|selesai"
        varchar idempotency_key UK
        integer version
        timestamptz booked_at
    }
    booking_payment {
        uuid id PK
        uuid booking_id FK
        varchar provider
        varchar external_ref UK
        decimal amount
        varchar status "menunggu|sukses|gagal|dikembalikan"
        timestamptz verified_at
    }
    visitor_stat {
        uuid id PK
        uuid destination_id FK
        date period_month "tanggal 1 bulan berjalan"
        integer visitor_count
        varchar source_type "reservasi|laporan_manual|gerbang"
        uuid evidence_id FK
    }
    tourism_review {
        uuid id PK
        uuid booking_id FK
        uuid destination_id FK
        integer rating "1..5"
        text comment
        varchar status "aktif|disembunyikan"
        timestamptz created_at
    }
```

**Batasan:** `uq_visitor_stat (destination_id, period_month, source_type)`, `uq_tourism_review_booking (booking_id)`, `ck_tourism_review_rating (rating BETWEEN 1 AND 5)`, `ck_booking_qty (qty > 0)`.
**Aturan:** kapasitas paket berkurang saat pembayaran sukses, dikembalikan saat pembatalan (dijamin transaksi + dicek REC).

## 11. Skema `heritage` — Arsip Warisan & Budaya

```mermaid
erDiagram
    region ||--o{ heritage_site : "region_id"
    heritage_site ||--o{ artifact : "site_id"
    heritage_site ||--o{ cultural_event : "site_id"
    heritage_site ||--o{ archive_document : "site_id"
    artifact ||--o{ archive_document : "artifact_id"
    organization ||--o{ artifact : "custody_org_id"
    evidence_item ||--o{ archive_document : "evidence_id"

    heritage_site {
        uuid id PK
        varchar code UK
        varchar name
        varchar category "situs|bangunan|sakral|alam"
        varchar designation_level "nasional|daerah|belum_ditetapkan"
        uuid region_id FK
        geometry geom "Point 4326"
        varchar status
        timestamptz deleted_at
    }
    artifact {
        uuid id PK
        varchar code UK
        uuid site_id FK
        varchar name
        varchar era
        varchar condition "baik|rusak|hilang"
        uuid custody_org_id FK
        uuid evidence_id FK
        timestamptz deleted_at
    }
    cultural_event {
        uuid id PK
        varchar name
        uuid site_id FK
        timestamptz held_at
        text description
        varchar organizer
        uuid evidence_id FK
        timestamptz deleted_at
    }
    archive_document {
        uuid id PK
        varchar code UK
        varchar doc_type
        varchar title
        uuid site_id FK
        uuid artifact_id FK
        varchar storage_key UK
        varchar hash_sha256 UK
        uuid evidence_id FK
        uuid uploaded_by FK
        timestamptz deleted_at
    }
```

## 12. Skema `investment` — Peluang Investasi

```mermaid
erDiagram
    region ||--o{ investment_opportunity : "region_id"
    investment_opportunity ||--o{ expression_of_interest : "opportunity_id"
    organization ||--o{ investor : "org_id"
    investor ||--o{ expression_of_interest : "investor_id"
    investment_opportunity ||--o{ investment_project : "opportunity_id"

    investment_opportunity {
        uuid id PK
        varchar code UK
        varchar title
        varchar sector "pala|cengkeh|pariwisata|umkm|perikanan|lainnya"
        uuid region_id FK
        text description
        decimal capex_amount
        varchar currency
        decimal expected_irr_pct
        integer jobs_estimated
        varchar status "draf|terbit|ditutup"
        timestamptz published_at
        timestamptz deleted_at
    }
    investor {
        uuid id PK
        uuid org_id FK
        varchar name
        varchar investor_type "perorangan|badan_usaha|lembaga"
        varchar contact_email
        bytea contact_phone_enc
        timestamptz verified_at
        varchar status
        timestamptz deleted_at
    }
    expression_of_interest {
        uuid id PK
        uuid opportunity_id FK
        uuid investor_id FK
        decimal amount
        text message
        varchar status "baru|diproses|diterima|ditolak"
        timestamptz created_at
    }
    investment_project {
        uuid id PK
        uuid opportunity_id FK
        varchar name
        decimal budget
        varchar currency
        varchar status "rencana|berjalan|selesai|dibatalkan"
        date started_at
        date ended_at
    }
```

**Batasan:** `uq_expression_of_interest (opportunity_id, investor_id)` — satu minat per investor per peluang; `ck_investment_opportunity_capex (capex_amount > 0)`.

## 13. Skema `system` — Administrasi Sistem

```mermaid
erDiagram
    app_config ||--o{ job_run : "konfigurasi terkait"
    job_definition ||--o{ job_run : "job_id"
    backup_record ||--o{ recovery_test : "backup_id"
    app_user ||--o{ backup_record : "taken_by"

    app_config {
        uuid id PK
        varchar config_key UK
        jsonb config_value
        varchar description
        boolean is_secret
        uuid updated_by FK
        timestamptz updated_at
    }
    job_definition {
        uuid id PK
        varchar code UK
        varchar name
        varchar cron_expression
        varchar handler
        boolean is_enabled
        timestamptz last_run_at
    }
    job_run {
        uuid id PK
        uuid job_id FK
        timestamptz started_at
        timestamptz finished_at
        varchar status "berjalan|sukses|gagal"
        text message
        jsonb stats
    }
    backup_record {
        uuid id PK
        varchar backup_type "penuh|inkremental"
        varchar scope "basis_data|berkas"
        varchar storage_key UK
        bigint size_bytes
        varchar hash_sha256
        boolean encrypted
        timestamptz taken_at
        timestamptz verified_at
        varchar verify_status "belum|lulus|gagal"
        uuid taken_by FK
    }
    recovery_test {
        uuid id PK
        uuid backup_id FK
        timestamptz started_at
        timestamptz finished_at
        varchar status "lulus|gagal"
        integer restored_objects
        integer rpo_minutes
        integer rto_minutes
        text notes
        uuid tested_by FK
    }
```

## 14. Skema `integrity` — Mesin Integritas

```mermaid
erDiagram
    check_definition ||--o{ integrity_run : "check_id"
    integrity_run ||--o{ integrity_finding : "run_id"
    check_definition ||--o{ integrity_finding : "check_id"
    reconciliation_run ||--o{ reconciliation_item : "run_id"
    backup_record ||--o{ recovery_test : "backup_id (system.backup_record)"

    check_definition {
        uuid id PK
        varchar code UK "DIE-001, REC-002, ..."
        varchar engine "DIE|DLE|TIE|REC|EAE|RVE|DEP|RIE"
        varchar name
        text rule_description "aturan pemeriksaan (Bahasa Indonesia)"
        text rule_sql "kueri pemeriksaan nyata"
        varchar severity_default "informasi|rendah|sedang|tinggi|kritis"
        varchar schedule "harian|tiap_jam|manual"
        boolean is_enabled
        text recommendation_template
    }
    integrity_run {
        uuid id PK
        varchar engine
        timestamptz started_at
        timestamptz finished_at
        integer checks_run
        integer passed_count
        integer failed_count
        varchar status
        text message
    }
    integrity_finding {
        uuid id PK
        uuid run_id FK
        uuid check_id FK
        varchar engine
        varchar severity
        varchar entity_type
        uuid entity_id
        varchar source_table "sumber kesalahan"
        varchar source_pk "baris sumber"
        varchar title
        text detail
        text recommendation "rekomendasi perbaikan"
        varchar status "terbuka|ditindaklanjuti|selesai|abaikan"
        timestamptz detected_at
        uuid resolved_by FK
        timestamptz resolved_at
        text resolution_note
    }
    lineage_edge {
        uuid id PK
        varchar source_entity
        uuid source_id
        varchar target_entity
        uuid target_id
        varchar relation "diturunkan_dari|dikumpulkan_dari|diimpor_dari"
        text transform_note
        timestamptz created_at
    }
    reconciliation_run {
        uuid id PK
        varchar code UK
        timestamptz period_start
        timestamptz period_end
        varchar status "berjalan|lulus|ada_selisih"
        timestamptz started_at
        timestamptz finished_at
        text message
    }
    reconciliation_item {
        uuid id PK
        uuid run_id FK
        varchar entity_type
        uuid entity_id
        decimal expected_value
        decimal actual_value
        decimal difference
        varchar unit
        varchar status "cocok|selisih|diselesaikan"
        text resolution
        uuid resolved_by FK
        timestamptz resolved_at
    }
    risk_rule {
        uuid id PK
        varchar code UK
        varchar name
        text expression "aturan risiko yang dievaluasi"
        varchar severity
        boolean is_enabled
    }
```

**Aturan inti:** `lineage_edge` memastikan setiap baris laporan dapat ditelusuri; `uq_lineage_edge (source_entity, source_id, target_entity, target_id, relation)` mencegah jalur ganda; `integrity_finding` menyimpan **sumber kesalahan** (`source_table` + `source_pk`) agar temuan selalu dapat ditindaklanjuti ke baris aslinya.

## 15. Ringkasan relasi lintas skema

| Dari | Ke | Kolom | Sifat | Catatan |
|---|---|---|---|---|
| hampir semua skema | `identity.region` | `region_id` | FK | Wilayah sebagai rujukan tunggal |
| `commerce.seller`, `heritage.artifact`, `investment.investor` | `identity.organization` | `org_id` | FK | Cakupan organisasi |
| `farmer.farmer` | `identity.app_user` | `user_id` | FK opsional | Petani tanpa akun aplikasi |
| seluruh `*_evidence_id` | `evidence.evidence_item` | `evidence_id` | FK | Sumber bukti wajib untuk data resmi |
| `regional.indicator_value` | `evidence.evidence_item` | `evidence_id` | FK wajib saat terbit | Anti-berita tanpa sumber |
| `integrity.*` | semua skema | `entity_type`+`entity_id` | Polymorphic | Dijaga Mesin DEP |

> Relasi lintas skema dilakukan lewat **Foreign key** (PostgreSQL memperbolehkan lintas skema dalam satu basis data) sehingga integritas dijamin basis data, bukan hanya aplikasi.

## 16. Larangan yang ditegakkan model

1. **Tidak ada tabel ganda** — mis. harga hanya di `spice.market_price`, tidak ada "harga_sementara" di modul lain.
2. **Tidak ada transaksi ganda** — `idempotency_key`/`client_uuid` unique.
3. **Tidak ada stok tanpa mutasi** — setiap perubahan stok wajib baris `inventory_movement`.
4. **Tidak ada laporan tanpa sumber** — `evidence_id` + `lineage_edge`.
5. **Tidak ada log yang bisa dihapus** — `audit_log` append-only berantai hash.

**Status ERD: TUNTAS.** Dipakai sebagai dasar `06-data-dictionary.md` dan migrasi Sprint 1.
