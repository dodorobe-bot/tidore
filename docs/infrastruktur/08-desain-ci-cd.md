# 08 — Desain CI/CD (GitHub Actions + Trivy)

**Status:** DRAF untuk ditinjau · **Terkait:** 04 (keamanan), 06 (kontainer), 10 (rencana deployment)
**Berkas target:** `.github/workflows/ci.yml`, `cd-staging.yml`, `cd-production.yml` (direproduksi setelah disetujui)

---

## 1. Pipa wajib (12 tahap)

```mermaid
flowchart LR
    S1[1 Validasi kode] --> S2[2 Unit testing]
    S2 --> S3[3 Integrasi testing]
    S3 --> S4[4 Pindai keamanan]
    S4 --> S5[5 Pindai dependensi]
    S5 --> S6[6 Pindai gambar kontainer]
    S6 --> S7[7 Build artefak + gambar]
    S7 --> S8[8 Deploy staging]
    S8 --> S9[9 Smoke test]
    S9 --> S10{10 Persetujuan produksi}
    S10 -->|disetujui| S11[11 Deploy produksi + migrasi]
    S11 --> S12[12 Verifikasi pasca-deploy]
    S10 -->|ditolak| S10X[Batal / perbaiki]
```

## 2. Pemetaan tahap → pekerjaan

| Tahap | Pekerjaan | Gagal bila |
|---|---|---|
| 1 Validasi kode | Build, format, analisis statis (Roslynator/analyzers), lint ESLint, `nginx -t` bila konfigurasi berubah | Build/lint gagal |
| 2 Unit testing | `dotnet test` (unit) + Vite test frontend | Ada kasus gagal |
| 3 Integrasi testing | `dotnet test` integrasi dengan Postgres+Redis+MinIO di service container | Ada kasus gagal |
| 4 Pindai keamanan | **Trivy fs** (`trivy fs --severity HIGH,CRITICAL --exit-code 1`) + **gitleaks** | Temuan HIGH/CRITICAL atau rahasia terdeteksi |
| 5 Pindai dependensi | Dependabot + audit npm (`npm audit --audit-level=high`) + daftar CVE | CVE high/critical terbuka |
| 6 Pindai gambar | **Trivy image** tiap gambar (`--exit-code 1`, `--severity HIGH,CRITICAL`) | Temuan HIGH/CRITICAL |
| 7 Build | Multi-stage build API/Workers/web; tag = SHA; unggah ke GHCR; SBOM | Build gagal |
| 8 Deploy staging | `docker compose` staging + **migrasi DB** (job terpisah) | Migrasi/deploy gagal |
| 9 Smoke test | Uji jalur inti: `/healthz`, masuk, baca data kunci, unggah bukti kecil | Ada yang gagal |
| 10 Persetujuan produksi | Environment `production` GitHub dengan reviewer wajib | Tidak ada persetujuan → berhenti |
| 11 Deploy produksi | Tarik gambar tag rilis → migrasi (cadangan otomatis sebelumnya) → restart terkontrol | Migrasi/deploy gagal → rollback otomatis |
| 12 Verifikasi pasca-deploy | Health check, sintetis (alur masuk + baca), pemeriksaan error 5xx 10 menit pertama | Kegagalan → rollback + alert |

## 3. Kebijakan cabang & lingkungan

| Butir | Kebijakan |
|---|---|
| Cabang | `main` dilindungi: hanya lewat PR + 1 tinjauan + status CI hijau |
| Lingkungan | `development` (otomatis), `staging` (otomatis), `production` (butuh persetujuan manual) |
| Rahasia | GitHub Environments (terenkripsi); tidak ada rahasia di repo |
| Migrasi | Selalu job terpisah sebelum aplikasi menyala; kebijakan expand–contract (dokumen 05 §3) |
| Artefak | Gambar (GHCR) + laporan uji + SBOM + laporan Trivy disimpan sebagai bukti (retensi 90 hari) |

## 4. Contoh kerangka pekerjaan (desain — bukan berkas aktif)

```yaml
# .github/workflows/ci.yml (kerangka desain, menunggu persetujuan)
name: ci
on:
  pull_request: { branches: [main] }
  push: { branches: [main] }
jobs:
  validasi:
    runs-on: ubuntu-24.04
    steps:
      - uses: actions/checkout@v4
      - uses: actions/setup-dotnet@v4
        with: { dotnet-version: '10.0.x' }
      - run: dotnet build --configuration Release
      - run: dotnet format --verify-no-changes
  unit-test:
    needs: validasi
    runs-on: ubuntu-24.04
    steps:
      - uses: actions/checkout@v4
      - uses: actions/setup-dotnet@v4
        with: { dotnet-version: '10.0.x' }
      - run: dotnet test tests/TidoreHub.UnitTests --logger "trx;LogFileName=unit.trx"
      - uses: actions/upload-artifact@v4
        with: { name: hasil-unit, path: '**/TestResults/*.trx' }
  integrasi-test:
    needs: unit-test
    runs-on: ubuntu-24.04
    services:
      db: { image: postgis/postgis:16-3.4, ports: ['5432:5432'],
            env: { POSTGRES_USER: ci, POSTGRES_PASSWORD: ci, POSTGRES_DB: tidorehub_ci },
            options: >- --health-cmd "pg_isready -U ci" --health-interval 5s --health-timeout 5s --health-retries 20 }
      redis: { image: redis:7-alpine, ports: ['6379:6379'] }
    steps:
      - uses: actions/checkout@v4
      - uses: actions/setup-dotnet@v4
        with: { dotnet-version: '10.0.x' }
      - run: dotnet test tests/TidoreHub.IntegrationTests --logger "trx;LogFileName=integrasi.trx"
      - uses: actions/upload-artifact@v4
        with: { name: hasil-integrasi, path: '**/TestResults/*.trx' }
  pindai-keamanan:
    needs: integrasi-test
    runs-on: ubuntu-24.04
    steps:
      - uses: actions/checkout@v4
      - uses: gitleaks/gitleaks-action@v2
      - uses: aquasecurity/trivy-action@0.28.0
        with: { scan-type: fs, exit-code: '1', severity: HIGH,CRITICAL, format: table }
  build-gambar:
    needs: pindai-keamanan
    runs-on: ubuntu-24.04
    outputs: { tag: "${{ steps.meta.outputs.version }}" }
    steps:
      - uses: actions/checkout@v4
      - id: meta
        run: echo "version=${GITHUB_SHA::12}" >> "$GITHUB_OUTPUT"
      - uses: docker/build-push-action@v6
        with: { context: ., file: src/TidoreHub.Api/Dockerfile, push: true,
                tags: "ghcr.io/tidorehub/api:${{ steps.meta.outputs.version }}" }
      - uses: aquasecurity/trivy-action@0.28.0
        with: { image-ref: "ghcr.io/tidorehub/api:${{ steps.meta.outputs.version }}",
                 exit-code: '1', severity: HIGH,CRITICAL }
  deploy-staging:
    needs: build-gambar
    runs-on: ubuntu-24.04
    environment: staging
    steps:
      - uses: actions/checkout@v4
      - name: Migrasi basis data
        run: docker compose -f infra/compose/docker-compose.app.yml run --rm api dotnet TidoreHub.Api.dll --migrate
      - name: Deploy
        run: docker compose -f infra/compose/docker-compose.app.yml up -d --remove-orphans
      - name: Smoke test
        run: ./infra/scripts/smoke-test.sh https://staging.tidorehub.id
  deploy-produksi:
    needs: deploy-staging
    runs-on: ubuntu-24.04
    environment: production        # persetujuan manual di sini
    steps:
      - uses: actions/checkout@v4
      - name: Cadangan sebelum migrasi
        run: ./infra/scripts/backup-pre-deploy.sh
      - name: Migrasi
        run: docker compose -f infra/compose/docker-compose.app.yml run --rm api dotnet TidoreHub.Api.dll --migrate
      - name: Deploy
        run: docker compose -f infra/compose/docker-compose.app.yml up -d --remove-orphans
      - name: Verifikasi pasca-deploy
        run: ./infra/scripts/post-deploy-verify.sh https://tidorehub.id
```

## 5. Mekanisme rollback

| Skenario | Tindakan | Batas waktu |
|---|---|---|
| Migrasi gagal | Batalkan migrasi (skrip mundur), kembalikan aplikasi ke tag sebelumnya | ≤ 10 menit |
| Verifikasi pasca-deploy gagal | **Rollback otomatis** ke tag rilis sebelumnya + kembalikan migrasi bila perlu | ≤ 15 menit |
| Temuan keamanan kritis pasca-rilis | Cabut dari routing (Cloudflare) + rollback + perbaikan darurat | ≤ 48 jam (CRITICAL) |
| Rollback manual | Perintah terdokumentasi di runbook: `deploy.sh --rollback <tag-lama>` | ≤ 10 menit |

**Syarat rollback dapat berjalan:** migrasi expand–contract (tidak merusak versi lama) + cadangan otomatis sebelum setiap migrasi produksi.

## 6. Pemeriksaan keamanan berkelanjutan

| Pemeriksaan | Jadwal | Tindakan |
|---|---|---|
| Trivy fs + image | Setiap PR & setiap build | Gagalkan bila HIGH/CRITICAL |
| gitleaks | Setiap PR | Gagalkan + cabut rahasia bila terdeteksi |
| Dependabot | Harian | PR pembaruan; tinjauan manusia |
| Pindai OS/kenampakan host | Mingguan (Trivy/config) | Tiket perbaikan berprioritas |
| Peninjauan akses & rahasia | Kuartalan | Cabut yang tidak perlu |

## 7. Bukti yang wajib disimpan

1. Hasil pengujian (TRX) tiap tahap.
2. Laporan Trivy (fs & image) + gitleaks.
3. SBOM per rilis.
4. Log deploy staging & produksi (termasuk waktu persetujuan).
5. Hasil smoke test & verifikasi pasca-deploy.
6. Catatan rollback (bila ada) + penyebab.

**Status:** menunggu tinjauan gerbang G-Infra-3.
