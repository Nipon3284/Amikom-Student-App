# Blueprint Amikom Student

Dokumen ini berisi rencana perbaikan dan pengembangan aplikasi **Amikom Student** berdasarkan hasil pemeriksaan kode, alur aplikasi, hasil `flutter analyze`, hasil `flutter test`, dan keterbatasan portal akademik yang membutuhkan login.

Status: **Blueprint / Rencana Kerja**

---

## 1. Ringkasan

Aplikasi **Amikom Student** adalah klien mobile untuk portal mahasiswa `student.amikompurwokerto.ac.id`. Aplikasi ini berfungsi sebagai wrapper mobile yang:

1. melakukan login ke portal mahasiswa,
2. mengambil data akademik melalui endpoint portal,
3. mem-parsing HTML dan JSON menjadi model aplikasi,
4. menampilkan data di UI Flutter,
5. menyimpan cache lokal dan kredensial aman,
6. menyediakan fitur validasi presensi dan update APK.

Kondisi dasar saat ini:

- `flutter analyze` tidak menemukan masalah.
- `flutter test` lulus untuk test yang sudah ada.
- Struktur aplikasi sudah rapi secara umum.
- State management menggunakan Riverpod.
- UI sudah memiliki tema terang/gelap.
- Data akademik sudah bisa ditampilkan dari portal.

Namun masih ada beberapa masalah penting:

1. Tahun ajaran dan semester masih hardcode.
2. Jadwal ujian belum terverifikasi sebagai fitur nyata.
3. Aplikasi sangat bergantung pada struktur HTML portal.
4. Cache dan state belum sepenuhnya aman saat ganti akun.
5. Error handling banyak memakai `catch (_) {}` sehingga sulit debugging.
6. Update APK belum divalidasi checksum.
7. Belum ada CI/CD.
8. Belum ada notifikasi, pencarian, kalender, transkrip kumulatif, dan fitur pendukung lainnya.

---

## 2. Tujuan Blueprint

Blueprint ini bertujuan untuk:

- memperbaiki fondasi aplikasi agar lebih stabil;
- mengurangi risiko kegagalan parsing portal;
- membuat fitur akademik lebih akurat;
- meningkatkan keamanan dan kepercayaan pengguna;
- menyiapkan jalur pengembangan fitur lanjutan;
- membentuk struktur kode yang lebih mudah dirawat;
- menyediakan checklist implementasi yang bisa dikerjakan bertahap.

---

## 3. Non-Goals

Fitur atau pekerjaan yang **belum** menjadi fokus utama:

- membangun backend sendiri untuk menyimpan data akademik;
- membuat sistem autentikasi resmi;
- membuat dashboard dosen;
- membuat aplikasi resmi universitas;
- mengintegrasikan sistem keuangan jika belum ada data di portal;
- membuat sistem LMS/learning management.

Aplikasi tetap diposisikan sebagai **aplikasi komunitas/unofficial** yang membantu mahasiswa mengakses portal secara lebih nyaman.

---

## 4. Kondisi Saat Ini

### 4.1 Arsitektur saat ini

Alur utama aplikasi:

```text
UI Flutter
  ↓
Riverpod Provider / Notifier
  ↓
PortalClient
  ↓
Portal student.amikompurwokerto.ac.id
  ↓
HTML / JSON / Cookie Session
```

Struktur proyek saat ini:

```text
lib/
├── main.dart
├── core/
│   ├── models/
│   ├── network/
│   ├── providers/
│   ├── storage/
│   ├── theme/
│   └── widgets/
└── features/
    ├── dashboard_screen.dart
    ├── jadwal_screen.dart
    ├── nilai_screen.dart
    ├── krs_screen.dart
    ├── login_screen.dart
    ├── profile_screen.dart
    ├── splash_screen.dart
    ├── main_navigation_screen.dart
    ├── presensi/
    └── jadwal/
```

### 4.2 Fitur yang sudah ada

Fitur utama yang sudah tersedia:

- login menggunakan NPM dan password portal;
- auto-login menggunakan kredensial tersimpan;
- dukungan biometrik/Face ID;
- dasbor profil mahasiswa;
- jadwal kuliah;
- detail mata kuliah;
- nilai KHS per tahun dan semester;
- KRS semester aktif;
- rekap presensi;
- validasi presensi;
- status online/offline;
- tema terang/gelap;
- cache lokal;
- update APK dari GitHub Releases.

### 4.3 Masalah utama yang ditemukan

| No. | Masalah | Dampak |
|---|---|---|
| 1 | Tahun ajaran dan semester hardcode | Data bisa kosong/salah saat periode akademik berganti |
| 2 | Jadwal ujian belum benar-benar diimplementasikan | Klaim fitur di README belum sepenuhnya akurat |
| 3 | `PortalClient` terlalu besar | Sulit dirawat dan di-test |
| 4 | HTML scraping rapuh | Perubahan struktur portal bisa merusak aplikasi |
| 5 | Banyak `catch (_) {}` | Error sulit dilacak |
| 6 | Cache tidak per pengguna/semester | Potensi data salah atau tertukar |
| 7 | State tidak reset saat logout | Data lama bisa sempat muncul saat ganti akun |
| 8 | Update APK tanpa validasi checksum | Risiko keamanan distribusi APK |
| 9 | Tidak ada CI/CD | Proses release manual dan rawan |
| 10 | Belum ada notifikasi/pencarian/kalender | Kenyamanan penggunaan masih terbatas |

---

## 5. Prinsip Pengembangan

Pengembangan aplikasi sebaiknya mengikuti prinsip berikut:

1. **Portal adalah sumber kebenaran utama.**
   Aplikasi tidak boleh membuat data akademik fiktif.

2. **Data harus selalu bisa melacak sumbernya.**
   Setiap data sebaiknya punya metadata: kapan diambil, semester apa, status online/offline.

3. **Parser harus mudah diperbaiki.**
   Jika portal berubah, parser bisa diperbaiki tanpa mengubah banyak UI.

4. **UI tidak boleh tahu detail scraping.**
   UI hanya mengonsumsi model dan state.

5. **Fitur penting harus aman secara default.**
   Logout, ganti akun, dan cache harus aman.

6. **Fitur baru harus didukung test.**
   Minimal test untuk model, parser, dan service penting.

---

## 6. Target Arsitektur

### 6.1 Layer yang disarankan

Struktur target:

```text
UI
  ↓
State/Provider
  ↓
Repository
  ↓
Portal Service
  ↓
Parser/Mapper
  ↓
Models
```

Penjelasan:

| Layer | Tanggung Jawab |
|---|---|
| UI | Menampilkan data, menerima interaksi pengguna |
| State/Provider | Mengelola status async, loading, error, dan data aktif |
| Repository | Menyediakan data akademik untuk fitur |
| Portal Service | Melakukan request HTTP ke portal |
| Parser/Mapper | Mengubah HTML/JSON menjadi model Dart |
| Models | Data structure murni |

### 6.2 Struktur folder target

Saran struktur pengembangan:

```text
lib/
├── main.dart
├── core/
│   ├── config/
│   ├── models/
│   ├── network/
│   │   ├── portal_client.dart
│   │   ├── network_status.dart
│   │   └── app_update_service.dart
│   ├── repository/
│   │   ├── auth_repository.dart
│   │   ├── profile_repository.dart
│   │   ├── jadwal_repository.dart
│   │   ├── krs_repository.dart
│   │   ├── khs_repository.dart
│   │   └── presensi_repository.dart
│   ├── parser/
│   │   ├── profile_parser.dart
│   │   ├── jadwal_parser.dart
│   │   ├── presensi_parser.dart
│   │   ├── khs_parser.dart
│   │   └── academic_year_parser.dart
│   ├── storage/
│   ├── providers/
│   ├── theme/
│   └── widgets/
└── features/
    ├── splash/
    ├── auth/
    ├── dashboard/
    ├── jadwal/
    ├── nilai/
    ├── krs/
    ├── presensi/
    ├── profil/
    └── update/
```

Struktur ini tidak harus langsung diterapkan sekaligus. Bisa dilakukan bertahap.

---

## 7. Prioritas P0: Fondasi Wajib

P0 adalah prioritas tertinggi karena memengaruhi akurasi data, keamanan, dan kestabilan aplikasi.

### 7.1 Pengambilan tahun ajaran dan semester dinamis

**Masalah:**

Saat ini beberapa layar menggunakan tahun ajaran dan semester hardcode.

Contoh:

- Presensi: `2026/2027`, semester 1.
- Nilai: `2024/2025`, semester 1.
- Detail jadwal presensi: `2026/2027`, semester 1.

**Solusi:**

1. Buat model:

```dart
class AcademicPeriod {
  final String tahunAkademik;
  final int semester;
  final String label;
}
```

2. Buat service untuk mengambil daftar tahun ajaran/semester dari portal.
3. Simpan daftar periode akademik di provider global.
4. Semua layar memakai provider tersebut, bukan hardcode.
5. Jika periode aktif tidak tersedia, gunakan fallback yang jelas.

**Endpoint yang perlu diverifikasi saat login:**

- `/pembelajaran/getSem`
- endpoint dropdown tahun ajaran di halaman presensi/nilai
- endpoint lain yang menyediakan tahun ajaran aktif

**Done when:**

- tidak ada string tahun ajaran hardcode di layar utama;
- pengguna bisa memilih tahun ajaran dan semester yang tersedia dari portal;
- perubahan semester memperbarui data presensi, nilai, dan detail terkait.

---

### 7.2 Reset state saat logout

**Masalah:**

Saat logout, aplikasi menghapus kredensial dan cache storage, tetapi state notifier di memori tidak di-reset. Jika pengguna login dengan akun lain dalam proses yang sama, data lama bisa sempat tampil.

**Solusi:**

Tambahkan method reset pada provider, misalnya:

```dart
authProvider.notifier.logout()
```

harus memicu:

- reset profile;
- reset jadwal;
- reset KRS;
- reset KHS;
- reset presensi;
- reset auth state.

**Done when:**

- setelah logout, state global kembali ke kondisi kosong/loading;
- login akun baru tidak menampilkan data akun sebelumnya.

---

### 7.3 Cache per pengguna dan per semester

**Masalah:**

Cache saat ini menggunakan key global:

- `cache_profile`
- `cache_jadwal`
- `cache_krs`
- `cache_khs`

**Solusi:**

Gunakan key lebih spesifik:

```text
cache_profile_{npm}
cache_jadwal_{npm}
cache_krs_{npm}
cache_khs_{npm}_{tahun}_{semester}
cache_period_{npm}
```

Tambahkan metadata:

```json
{
  "data": {},
  "lastUpdated": "2026-01-01T08:00:00.000",
  "source": "online",
  "status": "success"
}
```

**Done when:**

- cache tidak tertukar antar pengguna;
- KHS per semester tidak saling menimpa;
- UI bisa menampilkan waktu terakhir data diperbarui.

---

### 7.4 Error handling yang jelas

**Masalah:**

Banyak blok `catch (_) {}` yang menyembunyikan error.

**Solusi:**

1. Buat model error aplikasi:

```dart
enum AppErrorType {
  network,
  sessionExpired,
  parsingFailed,
  emptyData,
  portalMaintenance,
  unknown,
}
```

2. Setiap service mengembalikan result atau error yang jelas.
3. UI menampilkan pesan yang sesuai.
4. Error penting di-log secara lokal.

Contoh pesan:

| Kondisi | Pesan |
|---|---|
| Tidak online | "Perangkat sedang offline. Menampilkan data terakhir." |
| Sesi berakhir | "Sesi portal berakhir. Silakan login kembali." |
| Gagal parsing | "Gagal membaca data portal. Cobalah refresh." |
| Data kosong | "Tidak ada data untuk periode ini." |
| Portal maintenance | "Portal sedang tidak dapat diakses." |

**Done when:**

- error tidak hilang diam-diam;
- pengguna tahu apa yang terjadi;
- developer bisa melacak penyebab dari log.

---

### 7.5 Validasi keamanan update APK — ✅ SELESAI (v1.3.0)

Implementasi (29 Des 2026):

- `ApkIntegrityVerifier` (`lib/core/utils/apk_integrity_verifier.dart`): hitung
  SHA-256 APK terunduh (baca per chunk 64 KB) lalu bandingkan dengan hash dari
  release notes. Status: `ok` / `mismatch` / `notPublished`.
- `AppUpdateNotifier`: APK dengan hash **tidak cocok DITOLAK dan dihapus**
  (sebelum & sesudah memakai cache). APK tanpa hash dipublikasi tetap diizinkan
  (HTTPS, `notPublished`).
- `AppUpdateService.getExistingDownloadedApk`: APK ter-cache kini diverifikasi
  juga sebelum langsung dipakai (hash bisa berubah bila rilis di-edit).
- Test: `test/apk_integrity_test.dart` (6 test).
- **Signing release**: keystore PKCS12 `android/app/release.jks` +
  `android/key.properties` (di-gitignore; contoh di `key.properties.example`).
  `build.gradle.kts` **fail-fast** bila kredensial hilang — tidak mungkin
  rilis ter-signing debug key. Workflow release membaca keystore dari secret
  base64 `KEYSTORE_BASE64` + `KEYSTORE_PASSWORD` + `KEY_ALIAS` + `KEY_PASSWORD`,
  lalu membersihkan artefak signing setelah selesai.

**Masalah (sebelumnya):**

Aplikasi mengunduh APK dari GitHub Releases tanpa validasi checksum.

**Solusi:**

1. Tambahkan field SHA-256 di release notes atau metadata.
2. Setelah APK terunduh, hitung SHA-256 file.
3. Bandingkan dengan hash yang diharapkan.
4. Jika tidak cocok, hapus file dan tampilkan error.
5. Opsional: tampilkan hash pada detail rilis untuk user advanced.

**Done when:**

- APK yang hash-nya tidak cocok tidak bisa dipasang;
- proses download menunjukkan status "memverifikasi".

---

## 8. Prioritas P1: Perbaikan Fitur Inti

### 8.1 Jadwal ujian - ✅ DIIMPLEMENTASIKAN (v1.2.0)

Status: selesai 28 Des 2026. Model `UjianItem` + `UjianParser` (dipakai
`PortalClient.fetchJadwalUjian`), cache per jenis, `ujianUtsProvider`/
`ujianUasProvider`, halaman `UjianScreen` (tab UTS/UAS, highlight "Hari Ini",
banner ujian terdekat), entry point: tombol "Ujian" di tab Jadwal + kartu
"Ujian Terdekat" di dashboard. Test: `test/ujian_parser_test.dart` + cache.

Rancangan awal (arsip):

**Masalah:**

README menyebut jadwal ujian, tetapi kode saat ini hanya mengambil:

```text
/akademik/get_jadwal?mod=kuliah
```

**Solusi:**

1. ✅ Verifikasi selesai (27 Des 2026): endpoint-nya `GET /akademik/get_jadwal?mod=uts`
   (dan `uas`, `skripsi`) yang mengembalikan JSON — detail di bagian 12.1.
2. Tambahkan service `fetchJadwalUjian(jenis)` + model `UjianItem` + parser JSON.
3. `mod=ujian` TIDAK valid (body kosong) — jangan pakai.
4. Buat model:

```dart
class UjianItem {
  final String kodeMk;
  final String namaMk;
  final String kelas;
  final String dosen;
  final int sks;
  final String tanggal;
  final String waktu;
  final String ruang;
  final String jenisUjian;
}
```

5. Tampilkan di UI:
   - daftar ujian;
   - filter semester;
   - ujian hari ini;
   - ujian terdekat.

**Done when:**

- jadwal ujian tampil sesuai portal;
- data bisa di-refresh;
- empty state muncul jika tidak ada ujian.

---

### 8.2 Kelas terdekat / kelas berikutnya

**Masalah:**

Dashboard menampilkan jadwal hari ini, tetapi belum menghitung "kelas berikutnya".

**Solusi:**

1. Parse jam dari `JadwalItem.jam`.
2. Buat utilitas parsing waktu:

```dart
ClassTime parseClassTime(String rawTime);
```

3. Hitung status:
   - belum dimulai;
   - sebentar lagi;
   - sedang berlangsung;
   - sudah selesai.
4. Urutkan jadwal hari ini berdasarkan waktu mulai.
5. Tampilkan kelas berikutnya di dashboard.

Contoh tampilan:

```text
Kelas Berikutnya
Pemrograman Web
Hari ini • 10:00 - 11:30
Ruang B204
Mulai dalam 25 menit
```

**Done when:**

- dashboard menampilkan kelas berikutnya, bukan hanya daftar kelas hari ini;
- status waktu berubah mengikuti jam perangkat;
- jika tidak ada kelas hari ini, tampil empty state.

---

### 8.3 Detail presensi dari jadwal

**Masalah:**

Detail presensi dari jadwal saat ini memakai tahun akademik dan semester hardcode.

**Solusi:**

1. Gunakan semester aktif dari provider akademik.
2. Jika mata kuliah tidak ada di semester aktif, tampilkan pesan jelas.
3. Tambahkan tombol "Ganti semester" jika pengguna ingin melihat presensi semester lain.
4. Cache detail presensi sementara agar tidak request berulang.

**Done when:**

- detail presensi sesuai semester aktif;
- tidak ada data kosong akibat tahun hardcode.

---

### 8.4 Perbaikan parser jadwal

**Masalah:**

Parsing jadwal bergantung pada struktur tabel portal dan asumsi baris.

**Solusi:**

1. Pisahkan parser jadwal dari `PortalClient`.
2. Tambahkan unit test menggunakan HTML sampel.
3. Buat fallback jika struktur tabel berubah.
4. Tambahkan validasi data:
   - kode MK tidak kosong;
   - nama MK tidak kosong;
   - hari dikenal;
   - ruang tidak kosong.
5. Simpan raw HTML terakhir sebagai log opsional untuk debugging.

**Done when:**

- parser bisa dites tanpa akses portal;
- perubahan struktur portal bisa dideteksi lebih cepat;
- data jadwal tetap akurat.

---

### 8.5 Perbaikan parser presensi

**Masalah:**

Presensi mem-parsing tabel HTML dan atribut `onclick` yang bisa berubah.

**Solusi:**

1. Pisahkan parser presensi ke file khusus.
2. Simpan HTML sampel untuk test.
3. Tambahkan fallback parsing jika atribut `onclick` tidak tersedia.
4. Verifikasi status presensi:
   - H = hadir;
   - I = izin;
   - S = sakit;
   - A = alpa;
   - B = belum validasi.
5. Tampilkan error jika data presensi tidak konsisten.

**Done when:**

- unit test parser presensi lulus;
- perubahan HTML kecil tidak merusak seluruh fitur;
- validasi presensi bisa dilacak.

---

## 9. Prioritas P2: Fitur Pengalaman Pengguna

### 9.1 Notifikasi lokal

Tambahkan notifikasi lokal menggunakan plugin seperti `flutter_local_notifications`.

Fitur:

- pengingat kelas berikutnya;
- pengingat presensi belum divalidasi;
- pengingat jadwal ujian;
- peng reminder batas presensi.

**Aturan:**

- notifikasi hanya menggunakan data lokal;
- pengguna bisa mengatur izin;
- aplikasi tidak mengirim notifikasi server-side.

**Done when:**

- notifikasi bisa diaktifkan/dinonaktifkan;
- notifikasi tidak muncul ganda;
- notifikasi mengikuti jam perangkat.

---

### 9.2 Pencarian global

Tambahkan pencarian untuk:

- mata kuliah;
- kode MK;
- dosen;
- ruang;
- semester;
- nilai.

**Done when:**

- pengguna bisa mencari dari dashboard atau app bar;
- hasil pencarian mengarah ke detail yang relevan.

---

### 9.3 Kalender jadwal

Tambahkan tampilan:

- daftar;
- minggu;
- bulan.

**Fitur:**

- tanda titik di hari dengan kuliah;
- tap hari menampilkan daftar MK;
- filter mata kuliah;
- filter dosen;
- filter ruang.

**Done when:**

- pengguna bisa melihat jadwal per bulan;
- tampilan tidak membebani memori.

---

### 9.4 Transkrip kumulatif

Gabungkan KHS dari beberapa semester menjadi transkrip.

Fitur:

- daftar semua mata kuliah;
- nilai per semester;
- total SKS tempuh;
- IPS per semester;
- IPK kumulatif;
- semester terbaik;
- status MK.

**Catatan:**

IPK kumulatif bisa dihitung dari seluruh KHS jika portal menyediakan data semua semester. Jika portal hanya memberikan IPK dari dashboard, gunakan nilai portal sebagai sumber utama dan tampilkan catatan "bersumber dari portal".

**Done when:**

- transkrip dapat ditampilkan;
- data bisa di-refresh;
- jika data belum tersedia, tampil empty state.

---

### 9.5 Ringkasan kehadiran

Fitur:

- persentase kehadiran per MK;
- peringatan jika persentase rendah;
- estimasi sisa izin/alpa;
- mata kuliah berisiko;
- grafik sederhana.

**Done when:**

- pengguna bisa mengetahui MK yang mendekati batas kehadiran;
- data sesuai presensi portal.

---

### 9.6 Halaman detail mata kuliah

Gabungkan data dari beberapa sumber:

- kode MK;
- nama MK;
- SKS;
- dosen;
- kelas;
- ruang;
- jam;
- presensi;
- nilai;
- status KRS;
- tombol salin info;
- tombol buka portal jika relevan.

**Done when:**

- satu halaman bisa menampilkan ringkasan lengkap mata kuliah.

---

### 9.7 Export / share data

Fitur:

- share jadwal;
- share KHS;
- share presensi;
- unduh KHS CSV/JSON;
- screenshot/PDF transkrip.

**Catatan:**

Pastikan data sensitif hanya dikirim ke aplikasi yang dipilih pengguna.

**Done when:**

- share bisa digunakan di Android;
- format ekspor konsisten.

---

### 9.8 Pengaturan lanjutan

Tambahkan pengaturan:

- interval refresh;
- mode hemat data;
- nonaktifkan auto-login;
- hapus cache;
- hapus password tersimpan;
- cek update manual;
- versi aplikasi;
- privacy notice;
- laporan bug.

**Done when:**

- pengaturan tersimpan;
- aksi sensitif meminta konfirmasi.

---

## 10. Keamanan dan Privasi

### 10.1 Prinsip

1. Aplikasi unofficial tidak boleh membuat pengguna merasa data 100% aman.
2. Password portal sensitif.
3. Cache data akademik bersifat pribadi.
4. Jangan mengirim kredensial ke server pihak ketiga.

### 10.2 Perbaikan keamanan

| Item | Tindakan |
|---|---|
| Kredensial | Simpan hanya jika auto-login dibutuhkan |
| Biometrik | Jelaskan bahwa biometrik membuka penyimpanan lokal, bukan login resmi ke portal |
| Cache | Kunci per NPM dan hapus saat logout |
| Log | Jangan log password atau cookie |
| APK update | Validasi SHA-256 |
| Privasi | Tambahkan disclaimer data pribadi |
| Error | Jangan tampilkan error mentah yang mengandung cookie/header |

### 10.3 Teks privacy yang disarankan

Contoh:

```text
Aplikasi ini unofficial dan tidak berafiliasi resmi dengan universitas.
Data akademik hanya digunakan untuk ditampilkan pada perangkat Anda.
Dengan menyimpan password, Anda menanggung risiko penyimpanan kredensial di perangkat.
Jangan gunakan password yang sama untuk layanan penting lain.
```

---

## 11. Struktur Data yang Disarankan

### 11.1 AcademicPeriod

```dart
class AcademicPeriod {
  final String tahunAkademik;
  final int semester;
  final String label;
  final bool isActive;
}
```

### 11.2 JadwalItem

Tambahkan field hasil parsing waktu jika memungkinkan:

```dart
class JadwalItem {
  final String kodeMk;
  final String namaMk;
  final String kelas;
  final String dosen;
  final int sks;
  final String hari;
  final String jam;
  final String ruang;
  final DateTime? mulai;
  final DateTime? selesai;
}
```

### 11.3 PresensiSummary

```dart
class PresensiSummary {
  final String kodeMk;
  final String namaMk;
  final int persenHadir;
  final int persenIzin;
  final int persenSakit;
  final int persenAlpa;
  final int persenBelumValidasi;
  final int akumulasiNilai;
}
```

### 11.4 DataStatus

```dart
class DataStatus {
  final DateTime? lastUpdated;
  final bool fromCache;
  final bool isOnline;
  final String? error;
}
```

### 11.5 Result

```dart
sealed class AppResult<T> {
  const AppResult();
}

class Success<T> extends AppResult<T> {
  final T data;
  final Success(this.data);
}

class Failure<T> extends AppResult<T> {
  final AppError error;
  final Failure(this.error);
}
```

Model result seperti ini akan memudahkan handling error.

---

## 12. Endpoint Registry

Daftar endpoint yang sudah digunakan aplikasi:

| Fitur | Method | Endpoint | Status |
|---|---|---|---|
| Login | POST | `/auth/toenter` | Sudah dipakai |
| Dashboard/profil | GET | `/main` | Sudah dipakai |
| Jadwal kuliah | GET | `/akademik/get_jadwal?mod=kuliah` | Sudah dipakai |
| KRS | GET | `/akademik/makul_pengajuan_diambil` | Sudah dipakai |
| KHS/nilai | POST | `/akademik/get_khs` | Sudah dipakai |
| Presensi belum validasi | POST | `/pembelajaran/list_makul_belum_validasi` | Sudah dipakai |
| Daftar semester presensi | POST | `/pembelajaran/getSem` | Sudah dipakai |
| Daftar MK presensi | POST | `/pembelajaran/getmakul` | Sudah dipakai |
| Detail presensi | POST | `/pembelajaran/getabsenmhs` | Sudah dipakai |
| Detail validasi | GET | `/pembelajaran/ajax_editpresensi/{id}` | Sudah dipakai |
| Simpan validasi | POST | `/pembelajaran/update_presensimhs` | Sudah dipakai |
| Logout | GET | `/main/logout` | Sudah dipakai |

Endpoint yang perlu diverifikasi saat login:

| Kemungkinan fitur | Endpoint kandidat | Status |
|---|---|---|
| Jadwal ujian | `/akademik/get_jadwal?mod=ujian` | ❌ BUKAN nilai valid (body kosong). Yang benar: `mod=uts`, `mod=uas`, `mod=skripsi` — lihat 12.1 |
| Tahun ajaran aktif | endpoint dropdown akademik | ❌ Tidak ada endpoint; hanya `<select name="thn_akademik">` di HTML `/khs` — lihat 12.1 |

### 12.1 Hasil verifikasi portal (27 Des 2026, sesi login manual)

**Jadwal ujian — TERVERIFIKASI ✅**

Endpoint: `GET /akademik/get_jadwal?mod={jenis}` — mengembalikan **JSON** (bukan HTML),
butuh sesi login. Hasil uji nilai `mod`:

| `mod` | Hasil |
|---|---|
| `uts` | ✅ JSON array (5 item untuk akun uji) |
| `uas` | ✅ HTTP 200, `[]` (kosong — belum ada jadwal UAS untuk akun) |
| `skripsi` | ✅ HTTP 200, `[]` |
| `ujian` | ⚠️ HTTP 200 tapi body kosong (2 byte) — bukan nilai valid |
| `kuliah` | (sudah dipakai aplikasi) |

Format item ujian (`NOKURSI`, `NOREF` integer; `cek_mbkm` bool; sisanya string):

```json
{
  "KODE": "PSSIW047  ",
  "MKL": "Implementasi dan Pengujian Perangkat Lunak",
  "TANGGAL": "24-11-2026",
  "HARI": "Selasa",
  "RUANG": "Gedung 1 - R.2.3",
  "JAM_MULAI": "12:30",
  "JAM_SELESEI": "14:00",
  "NOKURSI": 2,
  "NOREF": 2276,
  "cek_mbkm": false
}
```

Catatan: `TANGGAL` = `dd-mm-yyyy`; `JAM_*` = `HH:mm`; `KODE` punya spasi trailing
(men-wajibkan `.trim()`). Halaman web `/uts` & `/uas` memuat table
`No | Kode | Mata Kuliah | Hari/Tanggal | Ruang | Jam | No Kursi | No.Ref`
lewat `$.ajax` ke endpoint di atas. Bonus: PDF kartu ujian di
`/download/pdf?mod=kartu_ujian&jenis=uts`.

**Tahun ajaran aktif — TIDAK ADA endpoint khusus ❌**

Semua tebakan endpoint di `/akademik/*` (`getSem`, `get_semester`, `get_tahun`,
`get_thn_ajar`, `get_periode`, dll.) → 404. Daftar tahun ajaran hanya ada sebagai
`<select name="thn_akademik">` di HTML `/khs`, `/rincian_nilai`,
`/rincian_nilai_new` — opsi: `2023/2024` … `2026/2027`, **tanpa** penanda
mana yang aktif.
→ Keputusan: pertahankan `AcademicPeriodHelper` (dihitung dari tanggal + angkatan)
sebagai sumber tahun ajaran aktif. Jika mau daftar valid, parse `<select>` di `/khs`.
| Transkrip kumulatif | endpoint transkrip/KHS semua semester | Perlu verifikasi |
| Pengumuman | endpoint pengumuman/notifikasi portal | Perlu verifikasi |
| Tagihan/biaya | endpoint akademik/biaya | Perlu verifikasi |
| Status SKS | endpoint statistik akademik | Perlu verifikasi |

**Penting:** Verifikasi endpoint hanya dilakukan setelah login manual di browser lokal atau dengan izin pengguna. Jangan simpan cookie, token, atau sesi ke dalam kode/repo.

---

## 13. UI/UX Roadmap

### 13.1 Peningkatan dashboard

Tambahkan:

- kelas berikutnya;
- status data terakhir diperbarui;
- jumlah presensi belum validasi;
- ringkasan SKS;
- ringkasan kehadiran;
- shortcut kalender.

### 13.2 Peningkatan jadwal

Tambahkan:

- filter hari;
- filter MK;
- filter ruang;
- pencarian;
- kalender;
- jadwal ujian;
- tombol salin;
- tombol lihat presensi.

### 13.3 Peningkatan nilai

Tambahkan:

- transkrip kumulatif;
- filter semester;
- simulator IPS;
- ekspor data;
- peringatan nilai.

### 13.4 Peningkatan KRS

Tambahkan:

- total SKS;
- status aktivasi;
- ringkasan jumlah MK;
- detail MK;
- export.

### 13.5 Peningkatan presensi

Tambahkan:

- ringkasan keseluruhan;
- peringatan batas kehadiran;
- filter semester dinamis;
- grafik;
- riwayat validasi;
- offline status.

---

## 14. Strategi Testing

### 14.1 Unit test

Test untuk:

- model;
- parser;
- utilitas versi;
- utilitas parsing jam;
- cache;
- repository.

Contoh:

```text
parser_jadwal_test.dart
parser_presensi_test.dart
parser_profile_test.dart
academic_period_test.dart
cache_service_test.dart
class_time_parser_test.dart
```

### 14.2 Widget test

Test untuk:

- status online/offline;
- empty state;
- dialog;
- tab navigasi;
- form login;
- form validasi presensi.

### 14.3 Integration test

Untuk alur penting:

- login;
- auto-login;
- logout;
- refresh dashboard;
- ganti semester;
- validasi presensi.

### 14.4 Parser fixture

Simpan HTML sampel portal di:

```text
test/fixtures/
├── profile.html
├── jadwal.html
├── krs.json
├── khs.json
├── presensi.html
├── getsem.html
└── getmakul.html
```

**Aturan keamanan:**

- Data fixture harus menggunakan data dummy.
- Jangan commit NPM, nama, email, atau data pribadi asli.
- Anonimkan data sebelum disimpan.

### 14.5 CI test target

Target awal:

- semua model harus punya roundtrip JSON test;
- semua parser HTML penting harus punya fixture test;
- `flutter analyze` lulus;
- `flutter test` lulus sebelum release.

---

## 15. CI/CD

### 15.1 Workflow dasar

Tambahkan GitHub Actions untuk:

```yaml
on:
  push:
    branches: [main]
  pull_request:
```

Job:

1. setup Flutter;
2. `flutter pub get`;
3. `flutter analyze`;
4. `flutter test`;
5. build APK debug;
6. upload artifact.

### 15.2 Release workflow

Untuk tag versi:

```yaml
on:
  push:
    tags:
      - 'v*'
```

Job:

1. setup Flutter;
2. `flutter pub get`;
3. `flutter analyze`;
4. `flutter test`;
5. pulihkan keystore signing dari secret (base64);
6. build APK release (ditandatangani key rilis, **bukan** debug);
7. generate SHA-256;
8. buat GitHub Release + upload APK;
9. tulis SHA-256 ke release notes (dipakai app untuk verifikasi integritas);
10. hapus artefak signing.

**Prasyarat (set 4 secret di repo, satu kali):**

| Secret | Isi |
|---|---|
| `KEYSTORE_BASE64` | isi `release.jks` di-encode base64 (`certutil -encode` / `base64 -w0`) |
| `KEYSTORE_PASSWORD` | password store keystore |
| `KEY_ALIAS` | alias kunci (cth. `amikom-release`) |
| `KEY_PASSWORD` | password kunci (sama dengan store untuk PKCS12) |

Tanpa secret ini workflow **gagal dengan sengaja** (fail-fast) — lebih baik
rilis tertunda daripada APK debug-signed ter-publish. Keystore lokal disimpan
di `android/app/release.jks` (di-gitignore); `android/key.properties` berisi
kredensial untuk build lokal/`flutter run`.

Contoh release notes:

```text
v1.1.0

Perbaikan:
- Perbaikan parsing presensi
- Tahun ajaran dinamis

SHA-256:
amikom-student-v1.1.0.apk = abc123...
```

### 15.3 Versioning

Gunakan semantic versioning:

```text
MAJOR.MINOR.PATCH
```

Contoh:

- `1.0.0` release awal;
- `1.1.0` fitur baru minor;
- `1.1.1` perbaikan bug;
- `2.0.0` perubahan besar/arsitektur.

---

## 16. Rencana Implementasi Bertahap

## Fase 1: Perbaikan Fondasi

Durasi estimasi: singkat.

Tugas:

- [ ] Inventarisasi semua hardcode tahun/semester.
- [ ] Buat model `AcademicPeriod`.
- [ ] Ambil tahun ajaran/semester dari portal.
- [ ] Simpan periode aktif di provider.
- [ ] Ganti hardcode di presensi, nilai, dan detail jadwal.
- [ ] Reset semua provider saat logout.
- [ ] Perbaiki cache key per NPM.
- [ ] Tambah metadata `lastUpdated` ke cache.
- [ ] Ganti `catch (_) {}` penting dengan error handling terstruktur.
- [ ] Tampilkan indikator data terakhir diperbarui.

Hasil fase 1:

- aplikasi lebih akurat saat ganti semester;
- ganti akun lebih aman;
- error lebih mudah dilacak.

---

## Fase 2: Perbaikan Fitur Inti

Durasi estimasi: menengah.

Tugas:

- [ ] Verifikasi endpoint jadwal ujian.
- [ ] Implementasikan jadwal ujian jika tersedia.
- [ ] Parse jam kuliah.
- [ ] Hitung kelas berikutnya.
- [ ] Tampilkan status kelas:
  - belum dimulai;
  - sedang berlangsung;
  - selesai.
- [ ] Perbaiki parser jadwal.
- [ ] Perbaiki parser presensi.
- [ ] Tambah fixture HTML/JSON untuk test.
- [ ] Tambah test untuk parser.

Hasil fase 2:

- fitur jadwal lebih akurat;
- dashboard lebih berguna;
- fitur ujian benar-benar berfungsi;
- parsing lebih stabil.

---

## Fase 3: Keamanan dan Stabilitas

Durasi estimasi: menengah.

Tugas:

- [ ] Tambah validasi SHA-256 APK.
- [ ] Tambah privacy notice.
- [ ] Tambah opsi hapus password tersimpan.
- [ ] Tambah dialog konfirmasi aksi sensitif.
- [ ] Pastikan log tidak menyimpan password/cookie.
- [ ] Tambah crash/error reporting opsional.
- [ ] Tambah CI/CD dasar.
- [ ] Buat release workflow dengan checksum.

Hasil fase 3:

- distribusi APK lebih aman;
- risiko kredensial lebih terkendali;
- release lebih konsisten.

---

## Fase 4: Fitur Pengalaman Pengguna

Durasi estimasi: panjang.

Tugas:

- [ ] Notifikasi lokal.
- [ ] Pencarian global.
- [ ] Kalender jadwal.
- [ ] Transkrip kumulatif.
- [ ] Ringkasan kehadiran.
- [ ] Halaman detail MK.
- [ ] Export/share data.
- [ ] Pengaturan lanjutan.

Hasil fase 4:

- aplikasi lebih nyaman digunakan;
- mahasiswa mendapat nilai tambah lebih besar.

---

## 17. Checklist Verifikasi Portal

Checklist ini harus dikerjakan setelah login manual ke portal.

### 17.1 Halaman utama

- [ ] Catat semua menu utama.
- [ ] Catat semua submenu akademik.
- [ ] Catat endpoint `/main`.
- [ ] Catat element class untuk profil.
- [ ] Catat sumber data IPK.
- [ ] Catat sumber data SKS.
- [ ] Catat sumber data status aktif.

### 17.2 Jadwal

- [ ] Verifikasi endpoint jadwal kuliah.
- [ ] Verifikasi endpoint jadwal ujian.
- [ ] Catat format jam.
- [ ] Catat format ruang.
- [ ] Catat format dosen.
- [ ] Catat struktur tabel.
- [ ] Simpan HTML sampel anonim.

### 17.3 Nilai

- [ ] Verifikasi endpoint KHS.
- [ ] Verifikasi daftar tahun ajaran.
- [ ] Verifikasi daftar semester.
- [ ] Verifikasi format nilai.
- [ ] Verifikasi format bobot.
- [ ] Verifikasi apakah ada transkrip kumulatif.

### 17.4 Presensi

- [ ] Verifikasi endpoint daftar semester.
- [ ] Verifikasi endpoint daftar MK.
- [ ] Verifikasi endpoint detail presensi.
- [ ] Verifikasi endpoint validasi.
- [ ] Catat status: H/I/S/A/B.
- [ ] Catat aturan batas kehadiran jika ada.
- [ ] Catat apakah validasi mengubah status secara langsung.

### 17.5 Lainnya

- [ ] Cari pengumuman akademik.
- [ ] Cari kalender akademik.
- [ ] Cari status pembayaran.
- [ ] Cari tagihan.
- [ ] Cari surat keterangan.
- [ ] Cari download berkas.
- [ ] Cari kontak dosen.
- [ ] Cari info ruang.

---

## 18. Risiko dan Mitigasi

| Risiko | Dampak | Mitigasi |
|---|---|---|
| Portal mengubah HTML | Parser rusak | Fixture test, parser modular, error message jelas |
| Endpoint berubah | Fitur gagal | Endpoint registry, verifikasi berkala, fallback |
| Sesi login tidak stabil | Data gagal diambil | Deteksi session expired, tombol login ulang |
| Password bocor | Akun terancam | Secure storage, warning, opsi hapus password |
| APK terkompromi | Malware | SHA-256, release workflow, ceksum |
| Cache tertukar | Data salah | Cache per NPM/semester |
| Notifikasi mengganggu | UX buruk | Setting opt-in, waktu aktif, limit notifikasi |
| Parsing jam gagal | Kelas terdekat salah | Fallback ke daftar waktu, validasi format |

---

## 19. Metrik Keberhasilan

Indikator aplikasi menjadi lebih baik:

1. Tidak ada tahun/semester hardcode di fitur akademik.
2. Ganti akun tidak menampilkan data akun sebelumnya.
3. Jadwal ujian tampil jika data tersedia.
4. Dashboard menampilkan kelas berikutnya.
5. Error parsing bisa dilacak.
6. CI/CD lulus sebelum release.
7. APK update memiliki checksum.
8. Parser penting memiliki test.
9. Pengguna bisa mengetahui data online/cache.
10. Pengguna bisa mencari MK/dosen/ruang.

---

## 20. Prioritas Rekomendasi Singkat

### Harus segera dikerjakan

1. Ambil tahun ajaran dan semester dinamis.
2. Reset state saat logout.
3. Perbaiki cache per pengguna.
4. Tambah error handling yang jelas.
5. Verifikasi dan implementasikan jadwal ujian.

### Sebaiknya berikutnya

6. Parse jam kuliah untuk kelas berikutnya.
7. Notifikasi lokal.
8. Pencarian global.
9. Kalender jadwal.
10. CI/CD dan validasi SHA-256 APK.

### Fitur nilai tambah

11. Transkrip kumulatif.
12. Ringkasan kehadiran.
13. Export KHS/jadwal.
14. Halaman detail MK.
15. Pengumuman akademik.

---

## 21. Langkah Berikutnya

Tiga langkah paling praktis:

### Langkah 1: Verifikasi portal

Buka portal secara manual, lalu catat:

- menu fitur;
- endpoint;
- format data;
- tahun ajaran aktif;
- endpoint ujian.

### Langkah 2: Buat perbaikan P0

Fokuskan pada:

- academic period dinamis;
- reset state;
- cache per user;
- error handling.

### Langkah 3: Tambah test dan CI

Setelah P0 selesai:

- tambah test parser;
- setup GitHub Actions;
- build dan release APK dengan checksum.

---

## 22. Catatan Penting

1. **Jangan commit kredensial, cookie, atau data pribadi mahasiswa.**
2. **Semua fixture test harus dummy/anonim.**
3. **Aplikasi bersifat unofficial.**
4. **Portal adalah sumber data utama.**
5. **Fitur scraping harus selalu punya rencana pemeliharaan.**
6. **Fitur baru harus didukung test dan error handling.**

---

## 23. Ringkasan Eksekutif

Aplikasi ini sudah memiliki fondasi yang baik: UI rapi, state management Riverpod, cache, biometrik, update otomatis, dan fitur inti akademik.

Namun untuk membuatnya lebih layak rilis ke banyak pengguna, prioritas utama adalah:

1. **Perbaikan data akademik:** tahun ajaran dan semester dinamis.
2. **Perbaikan keamanan state:** logout dan ganti akun yang benar.
3. **Perbaikan parsing:** jadwal, presensi, profil, dan ujian.
4. **Peningkatan fitur inti:** jadwal ujian, kelas berikutnya, notifikasi.
5. **Peningkatan kualitas perangkat lunak:** test, CI/CD, logging, validasi APK.

Jika fase-fase tersebut diselesaikan, aplikasi akan menjadi lebih stabil, akurat, aman, dan lebih berguna bagi mahasiswa.
