# 04 — Arsitektur Keamanan & Checklist Pengerasan

**Status:** DRAF untuk ditinjau · **Terkait:** 02 (jaringan), 05 (backup aman), 08 (pindai keamanan)
**Prinsip:** Keamanan berlapis (defense in depth). HTTPS saja tidak membuat aplikasi aman.

---

## 1. Lapisan pertahanan

```mermaid
flowchart LR
    L1[Lapis 1 — Cloudflare<br/>DDoS · WAF · TLS edge · bot] --> L2[Lapis 2 — NGINX<br/>header keamanan · rate limit · batas ukuran]
    L2 --> L3[Lapis 3 — Aplikasi<br/>RBAC + cakupan · MFA · validasi · audit]
    L3 --> L4[Lapis 4 — Data<br/>enkripsi · peran DB · cadangan terenkripsi]
    L4 --> L5[Lapis 5 — Host & Jaringan<br/>firewall · SSH key · non-root · auditd]
    L5 --> L6[Lapis 6 — Rantai pasok<br/>Trivy · Dependabot · gitleaks · SBOM]
```

## 2. Kebijakan per lapisan

### 2.1 Edge (Cloudflare)
WAF aktif, DDoS bawaan, TLS Full (strict), rate limiting awal, blokir origin ke IP selain Cloudflare (lihat `02` §4).

### 2.2 NGINX (lihat `07`)
Header keamanan (HSTS, CSP, X-Content-Type-Options, frame-ancestors, Referrer-Policy, Permissions-Policy), `client_max_body_size`, proxy timeout, rate limit per IP/endpoints, log JSON → Loki.

### 2.3 Aplikasi
- RBAC + cakupan wilayah/organisasi (`../05-matriks-hak-akses.md`), MFA wajib peran berisiko tinggi.
- Sandi: **Argon2id** (ADR-07), token disimpan ter-hash, sesi 15 menit + segar 30 hari.
- Validasi masukan dua lapis; parameterisasi kueri; unggahan: batas 25 MB, tipe berkas diizinkan, nama berkas acak, hash SHA-256.
- Rate limiting (Redis token bucket): `/auth/masuk` 10/menit/IP.
- Log audit append-only berantai hash untuk setiap perubahan data penting.

### 2.4 Data
- Enkripsi transit: TLS internal bila lintas host; koneksi DB via PgBouncer.
- Enkripsi diam: data pribadi (`*_enc`) memakai AES-256-GCM dengan kunci dari manajemen rahasia; disk data (LUKS opsional).
- Peran basis data: `tidorehub_app` (DML pada skema aplikasi saja), `tidorehub_migrator` (hanya untuk migrasi), `tidorehub_readonly` (analisis) — **tanpa** superuser untuk aplikasi.
- Cadangan: terenkripsi (passphrase pgBackRest), disimpan terpisah dari data, salinan off-site.

### 2.5 Host & jaringan
- Firewall default deny (`02` §5); SSH key-only, tanpa root, allowlist IP; fail2ban; auditd.
- Segmentasi segmen (edge/aplikasi/data/manajemen).
- Pemutakhiran keamanan otomatis (`unattended-upgrades`), audit CVE berkala.

### 2.6 Rantai pasok & CI
- **gitleaks** pada setiap commit/PR — mencegah rahasia masuk repositori.
- **Trivy** untuk: sistem berkas (`trivy fs`), gambar kontainer (`trivy image`, ambang: CRITICAL/HIGH = gagal), dependensi.
- Dependabot untuk pembaruan dependensi + tinjauan manusia.
- SBOM dihasilkan untuk setiap gambar rilis.

### 2.7 Non-root & hak istimewa minimum
- Kontainer berjalan sebagai UID non-root (ditetapkan di Dockerfile `USER`).
- Layanan systemd memakai `DynamicUser=`/`User=deploy`, `NoNewPrivileges=yes`, `ProtectSystem=strict`.
- Tidak ada aplikasi yang memakai akun superuser basis data.

## 3. Manajemen rahasia

| Jenis rahasia | Penyimpanan | Aturan |
|---|---|---|
| Rahasia aplikasi (JWT, kunci enkripsi) | File environment di host (`/etc/tidorehub/*.env`, mode 600, milik `deploy`) | Tidak di repositori; rotasi per 90 hari / saat ada kebocoran |
| Rahasia CI/CD | GitHub Environments (encrypted) | Hanya environment `production` yang dijalankan otomatis setelah persetujuan |
| Kunci cadangan | Terpisah dari repo cadangan; disimpan di penyedia kata sandi/kunci terpisah | Uji pemulihan memakai kunci asli |
| Kunci API penyedia | Manajemen rahasia (file env mode 600) | Tidak pernah di kode/gambar |

**Larangan keras:** rahasia di source code, gambar Docker, log, atau repositori. Pemeriksaan otomatis: gitleaks (CI) + Trivy (config scan).

## 4. Pemantauan keamanan

| Sinyal | Sumber | Respons |
|---|---|---|
| Percobaan masuk gagal beruntun | log aplikasi + `identity.login_attempt` | Alert + kunci akun otomatis |
| Kegagalan SSH | `/var/log/auth.log` → Loki | Alert + fail2ban |
| Perubahan konfigurasi sistem | auditd → Loki | Tinjauan harian |
| Celah dependensi/gambar | Trivy (CI terjadwal) | Perbaikan berprioritas (CRITICAL ≤ 48 jam) |
| Permintaan diblokir WAF | Cloudflare → ekspor log | Alert bila lonjakan |
| Akses bukti sensitif | `evidence.evidence_access_log` | Tinjauan berkala |

## 5. Checklist pengerasan (wajib diisi sebelum produksi)

### Host
- [ ] Ubuntu 24.04 LTS + pemutakhiran keamanan otomatis
- [ ] UFW default deny; aturan sesuai matriks port
- [ ] SSH: key-only, root login disabled, allowlist IP, fail2ban aktif
- [ ] Akun deploy non-root; sudo terbatas
- [ ] auditd aktif; log dikirim ke Loki
- [ ] Clock sinkron (NTP)
- [ ] Disk data terpisah; monitoring SMART

### Kontainer & runtime
- [ ] Gambar dari registry resmi/terverifikasi, di-pin versi/digest
- [ ] Kontainer berjalan UID non-root
- [ ] Resource limit (CPU/memori) ditetapkan
- [ ] Tidak ada port publik selain NGINX
- [ ] Log kontainer terstruktur (JSON) → Loki
- [ ] Trivy image scan lulus (0 CRITICAL/HIGH)

### Jaringan & edge
- [ ] Hanya 443/80 terbuka dari internet (bukti pemindaian)
- [ ] IP origin Cloudflare-only
- [ ] TLS Full (strict), HSTS, sertifikat tidak kedaluwarsa (< 14 hari alert)
- [ ] WAF & rate limiting Cloudflare aktif

### Aplikasi & data
- [ ] MFA wajib peran berisiko tinggi diuji
- [ ] RBAC + cakupan diuji (403 tercatat di audit)
- [ ] Peran DB aplikasi tanpa superuser; hak minimum
- [ ] Enkripsi data pribadi aktif; kunci tidak di repositori
- [ ] Log audit append-only terverifikasi rantainya (pemeriksaan EAE)

### Cadangan & pemulihan
- [ ] pgBackRest: full + WAL aktif, terenkripsi
- [ ] Salinan off-site berjalan (≤ 15 menit untuk WAL)
- [ ] **Restore diuji** dan dicatat ke `system.recovery_test`
- [ ] Kunci pemulihan tersimpan & diakses pihak berwenang

### Rantai pasok
- [ ] gitleaks lulus
- [ ] Dependabot aktif; dependensi tanpa CVE kritis
- [ ] SBOM dihasilkan untuk rilis

**Status:** menunggu tinjauan gerbang G-Infra-2. Checklist ini menjadi **bukti** pada pengujian keamanan Sprint 10 dan pra-produksi.
