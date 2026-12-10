# 10 — Strategi Pengujian

**Proyek:** TIDORE HUB
**Versi:** 1.0 · **Tanggal:** 9 Desember 2026
**Status:** Tuntas untuk Sprint 0 · **Pendamping:** `02-srs.md` §5 (NFR), `09-sprint-backlog.md` (gerbang)
**Prinsip:** Tidak ada fitur dinyatakan selesai tanpa **bukti pengujian** yang tersimpan.

---

## 1. Prinsip

1. Setiap pengujian menghasilkan artefak: berkas hasil (XML/JSON), tangkapan layar, log, atau video — disimpan di `tests/bukti/{sprint}/{jenis}/`.
2. Pengujian otomatis menjadi bagian alur integrasi berkelanjutan (CI); pengujian manual dicatat pada templat laporan.
3. Data uji **bukan** data produksi; data produksi tidak pernah dihapus untuk keperluan uji.
4. Kegagalan tidak disembunyikan: bug dicatat, diperbaiki, lalu diuji ulang.
5. Bukti lulus + bukti perbaikan disimpan sebelum gerbang sprint diputuskan.

## 2. Jenis pengujian & pelaksanaan

| No | Jenis | Cakupan | Alat (usulan) | Kapan | Kriteria lulus |
|---|---|---|---|---|---|
| 1 | Unit | Aturan bisnis murni: stok, margin, total pesanan, validasi, resolusi konflik | xUnit | Setiap perubahan kode | Cakupan ≥ 80% lapisan Application/Domain; 0 gagal |
| 2 | Integrasi | Endpoint + basis data nyata (PostGIS di Docker) | xUnit + Testcontainers | Setiap sprint | Seluruh skenario kontrak lulus; 0 relasi yatim pada data uji |
| 3 | End-to-end | Alur lengkap: masuk → buat data → verifikasi → laporan | Playwright (web), Detox (Android) | Sprint 6+ | Alur utama tiap aplikasi lulus |
| 4 | Keamanan | OWASP Top 10, RBAC & cakupan, MFA, rate limit, unggahan, injeksi | OWASP ZAP, skrip kustom | Sprint 1 & 10 | 0 celah kritis/tinggi |
| 5 | Integritas data | 8 mesin pemeriksaan pada data uji yang sengaja dicemari | Skrip `integrity` + SQL | Sprint 1, 3–9 | Temuan terdeteksi sesuai harapan (positif & negatif) |
| 6 | Rekonsiliasi | Stok, pembayaran vs pesanan, kapasitas, kunjungan | Pekerja latar + SQL | Sprint 5–9 | Selisih = 0 atau punya temuan terbuka tercatat |
| 7 | Beban | 500 pengguna bersamaan, 50 req/detik | k6 | Sprint 6 & 10 | p95 ≤ 500 ms baca; 0 galat server |
| 8 | Stres | 2× beban puncak hingga titik jenuh | k6 | Sprint 10 | Degradasi terkendali; pemulihan otomatis; 0 kehilangan data |
| 9 | Kinerja | Waktu kueri peta, laporan, sinkronisasi | pgBadger, profiler | Sprint 10 | NFR-02 terpenuhi |
| 10 | Skalabilitas | Tambah instance API | k6 + Docker Compose | Sprint 10 | Tanpa perubahan kode |
| 11 | Ketahanan (endurance) | Beban puncak 1 jam | k6 | Sprint 10 | 0 kegagalan data; memori stabil |
| 12 | Sinkronisasi luring | Luring→daring, ulang kirim, konflik, jaringan putus, antrean 30 hari | Detox + skrip server | Sprint 4 & 10 | 0 catatan ganda; konflik terbuka |
| 13 | Backup & pemulihan | Cadangan → pulih → verifikasi hash → RPO/RTO | Skrip + `recovery_test` | Sprint 10 (berkala) | Data terpulihkan identik; RPO ≤ 24 jam; RTO ≤ 4 jam |
| 14 | Aksesibilitas | Kontras, keyboard, pembaca layar | axe + pemeriksaan manual | Sprint 10 | WCAG 2.1 AA |
| 15 | Kontrak API | Kecocokan implementasi vs OpenAPI | Skrip kontrak | Setiap sprint | 0 penyimpangan kontrak |
| 16 | Regresi | Seluruh pengujian otomatis berjalan ulang | CI | Setiap perubahan | 100% lulus sebelum gabung kode |

## 3. Data uji

| Jenis | Sumber | Aturan |
|---|---|---|
| Data acak terkendali | Generator (petani, produk, harga) | Hanya di lingkungan uji; diberi label `uji` |
| Data sengaja cacat | Rekayasa relasi yatim, stok minus, harga liar | Untuk membuktikan pemeriksaan mendeteksi |
| Data salinan produksi | Disanitasi (data pribadi diganti) | Untuk uji beban & kinerja |
| Data luring | Perangkat uji dengan jam & zona berubah | Untuk uji sinkronisasi |

## 4. Pemeriksaan integritas sebagai pengujian

Setiap pemeriksaan (`check_definition`) diuji dua arah:
1. **Positif:** data bersih → tidak ada temuan.
2. **Negatif:** data dicemari → temuan muncul dengan keparahan, sumber, waktu, dan rekomendasi yang benar.

Contoh kasus wajib:

| Kode | Skenario | Hasil yang diharapkan |
|---|---|---|
| DIE-001 | `order_item` tanpa produk | Temuan Kritis, sumber = baris yatim |
| DIE-002 | `stock_qty` ≠ Σ mutasi | Temuan Tinggi + selisih tercatat |
| TIE-001 | Total ≠ Σ item | Temuan Tinggi |
| TIE-002 | Pembayaran sukses, pesanan bukan `dibayar` | Temuan Kritis |
| REC-001 | Stok terhitung ≠ stok tersimpan | Selisih pada `reconciliation_item` |
| REC-002 | Kunjungan > reservasi tanpa sumber | Selisih + bukti diminta |
| EAE-001 | Laporan terbit tanpa bukti | Temuan Tinggi |
| EAE-002 | Audit log rantai terputus | Temuan Kritis |
| RVE-001 | Harga 40% di atas median wilayah | Temuan Tinggi |
| DEP-001 | Tautan bukti ke entitas tidak ada | Temuan Sedang |
| DLE-001 | Baris laporan tanpa jalur ke sumber | Temuan Tinggi |
| RIE-001 | Cadangan tanpa verifikasi hash | Temuan Tinggi |

## 5. Pelaporan & bukti

Template laporan tiap jenis pengujian:
```
Laporan Pengujian — {Jenis} — Sprint {n}
Tanggal · Penguji · Lingkungan (versi kode, versi basis data)
Ringkasan: kasus total / lulus / gagal / dilewati (alasan)
Rincian: ID kasus, langkah, hasil aktual, hasil diharapkan, bukti (lampiran)
Kesimpulan: LULUS / TIDAK LULUS + daftar bug yang ditimbulkan
```

Bukti disimpan: berkas hasil mesin, tangkapan layar, log server, video alur luring, berkas cadangan + hash.

## 6. Kriteria lulus per gerbang

| Gerbang | Syarat minimum |
|---|---|
| Perubahan kode digabung | Unit + integrasi + regresi lulus |
| Sprint dinyatakan GO | Seluruh pengujian sprint lulus; bug kritis/tinggi tertutup atau punya rencana disetujui; pemeriksaan integritas berjalan; dokumentasi diperbarui |
| Sprint 10 (rilis) | Seluruh 15 jenis pengujian lulus; 0 celah kritis/tinggi; uji pemulihan lulus; NFR terpenuhi |

## 7. Pembagian tanggung jawab

| Peran | Tanggung jawab |
|---|---|
| QA Lead | Menyusun rencana, menandatangani laporan, memutuskan bersama gerbang |
| Engineer | Menulis pengujian otomatis bersama kode |
| Security Engineer | Pengujian keamanan & privasi |
| DBA/GIS | Pengujian integritas, rekonsiliasi, spasial |
| Product Owner | Uji terima pengguna & pemenuhan kebutuhan |

**Status strategi pengujian: TUNTAS.** Menjadi dasar bukti laporan tiap sprint.
