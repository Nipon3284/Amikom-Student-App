# Changelog

Semua perubahan penting pada proyek ini tercatat di file ini.
Format mengikuti [Keep a Changelog](https://keepachangelog.com/id/1.1.0/),
versi mengikuti [Semantic Versioning](https://semver.org/lang/id/).

## [1.3.1] - 2026-12-29

### Diubah
- Halaman login: label & placeholder NPM diganti **NIM**; contoh
  "Contoh: 23SA21A088" dihapus.

## [1.3.0] - 2026-12-29

### Ditambah
- **Verifikasi integritas APK (SHA-256)** — APK pembaruan kini diverifikasi
  terhadap hash yang dipublikasikan di release notes sebelum dipasang.
  - `ApkIntegrityVerifier` menghitung SHA-256 file secara per-chunk (aman untuk
    APK 50+ MB).
  - APK yang hash-nya **tidak cocok ditolak dan dihapus**; berkas ter-cache juga
    diverifikasi ulang sebelum dipakai (hash bisa berubah bila rilis di-edit).
  - Dialog pembaruan menampilkan status integritas (ikon perisai) dan error
    yang mudah dibaca bila verifikasi gagal.

### Keamanan
- **Signing rilis** — keystore PKCS12 + `key.properties` (di-gitignore; contoh
  `key.properties.example`). `build.gradle.kts` **fail-fast** bila kredensial
  hilang, sehingga mustahil merilis APK bertanda tangan debug.
- Workflow `release.yml` memulihkan keystore dari secret base64
  (`KEYSTORE_BASE64`, `KEYSTORE_PASSWORD`, `KEY_ALIAS`, `KEY_PASSWORD`),
  membangun, mempublikasikan SHA-256, lalu menghapus artefak signing.
- Dependensi `crypto` menjadi dependensi langsung.

### Diubah
- `AppUpdateNotifier` / `AppUpdateService` (alur verifikasi sebelum instal),
  `AppUpdateDialog` (state error + indikator integritas),
  `pubspec.yaml` (`crypto`), `build.gradle.kts` (signing config).

### Diuji
- `test/apk_integrity_test.dart` — 6 test (ekstraksi hash, ok/mismatch/
  notPublished). Total suite naik 53 → 59.

### Prasyarat rilis
- Set 4 secret GitHub (lihat `BLUEPRINT.md` bagian 15.2) sebelum membuat tag `v*`.

### Catatan migrasi
- APK v1.0.0 ditandatangani debug key; mulai v1.3.0 ditandatangani release key.
  Pengguna v1.0.0 perlu **uninstall sekali** sebelum memasang v1.3.0 (Android
  menolak update lintas-signature: "paket bentrok"). Setelah itu update
  in-app berjalan normal.

## [1.2.0] - 2026-12-28

### Ditambah
- **Jadwal Ujian (UTS & UAS)** — endpoint `GET /akademik/get_jadwal?mod=uts|uas`
  terverifikasi langsung dari portal (27 Des 2026). Model `UjianItem` + `UjianParser`
  (JSON, toleran terhadap `KODE` ber-spasi), cache per NPM per jenis, dan halaman
  `UjianScreen` dengan tab UTS/UAS, highlight **Hari Ini**, banner ujian terdekat,
  serta ujian yang sudah lewat diredupkan.
- Entry point: tombol **Ujian** di tab Jadwal + kartu **Ujian Terdekat** di Beranda.
- **Verifikasi integritas APK** — SHA-256 APK terunduh kini divalidasi terhadap
  hash yang dipublikasikan di release notes (`ApkIntegrityVerifier`). APK yang
  hash-nya tidak cocok ditolak dan dihapus, mencegah instalasi APK yang rusak/tersadap.

### Diubah
- `PortalClient.fetchJadwalUjian`, `CacheService` (key `cache_ujian_{npm}_{jenis}`),
  dan `AppUpdateNotifier`/`AppUpdateService` (verifikasi sebelum instal & sebelum
  memakai APK yang sudah terunduh).

### Diperbaiki
- Bug normalisasi `jenis` ujian (huruf besar → kecil) saat parsing.

### Keamanan
- Alur update APK kini memverifikasi checksum sebelum mengeksekusi installer.

## [1.1.0] - 2026-12-28

### Ditambah
- **Periode akademik dinamis** dari tanggal + angkatan (`AcademicPeriodHelper`),
  menggantikan hardcode `2024/2025` di halaman Nilai, Presensi, dan sheet detail
  jadwal. Provider `academicPeriodProvider` jadi satu sumber kebenaran.
- **Cache per akun** — kunci per NPM + envelope `lastUpdated`; `clearUser(npm)`
  saat logout; semua notifier di-reset saat logout/ganti akun agar data lama tidak
  bocor.
- **Indikator pembaruan** — label "Terakhir HH:mm" di Beranda dan halaman data.
- **Kelas Berikutnya** — kartu di Beranda dengan hitung mundur
  (`ClassTimeParser` toleran terhadap variasi format jam).
- **CI/CD** — `.github/workflows/ci.yml` (analyze + test + build debug) dan
  `release.yml` (build release + SHA-256 ke release notes).
- `BLUEPRINT.md` — roadmap, endpoint registry, dan prioritas P0/P1/P2.

### Diubah
- Parser jadwal & profil diekstrak menjadi fungsi murni (`JadwalParser`,
  `ProfileParser`) yang dapat diunit-test.
- Tombol sinkronisasi Profil kini benar-benar cek online dan menampilkan
  sukses/gagal sesuai fakta.

### Diperbaiki
- Error handling bertipe (`AppError`) + deteksi sesi portal berakhir; `catch (_) {}`
  diganti log error terstruktur yang tidak pernah mencetak password/cookie.

### Diuji
- Suite test naik dari 14 → 42 (`jadwal_parser`, `profile_parser`, `class_time`,
  `academic_period`, `cache_service`).

## [1.0.0] - 2026-11-12

### Ditambah
- Login ke portal mahasiswa Amikom Purwokerto (`/auth/toenter`).
- Beranda: profil, jadwal kuliah hari ini, dan ringkasan presensi.
- Halaman Jadwal, Nilai (KHS), dan KRS.
- **Presensi** — rekap kehadiran, deteksi presensi yang belum divalidasi, dan
  validasi langsung dari aplikasi (status hadir/alpha/sakit/izin).
- **Update checker** — deteksi versi terbaru dari GitHub Releases + unduh &
  pasang APK otomatis.
- Tema terang/gelap mengikuti sistem.

## [0.1.0] - 2026-10-25

### Ditambah
- Kerangka awal aplikasi (Flutter + Riverpod): login, Beranda, Jadwal, Nilai,
  KRS, serta update checker.
