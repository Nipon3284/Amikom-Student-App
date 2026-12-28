import '../models/academic_period.dart';

/// Membangun daftar tahun ajaran dan memilih periode aktif secara deterministik
/// tanpa perlu memuat state, sehingga mudah diuji unit.
///
/// Tahun ajaran memakai format `XXXX/YYYY` dengan `XXXX` = tahun start.
class AcademicPeriodHelper {
  AcademicPeriodHelper._();

  /// Membuat daftar tahun ajaran dari tahun [start] sampai tahun akademik aktif [now].
  static List<String> buildYearList({
    required DateTime now,
    required int startYear,
    int? endYear,
    int maxItems = 8,
  }) {
    final upper = endYear ?? activeYear(now);
    final lower = startYear.clamp(1, upper);

    final years = <String>[];
    for (var y = upper; y >= lower; y--) {
      years.add('$y/${y + 1}');
      if (years.length >= maxItems) break;
    }
    return years;
  }

  /// Tahun start tahun ajaran yang sedang berjalan pada tanggal [now].
  static int activeYear(DateTime now) {
    // Semester genap (Jan–Jun) masih berada di tahun ajaran yang dimulai tahun sebelumnya.
    return now.month >= 7 ? now.year : now.year - 1;
  }

  /// Semester berjalan pada tanggal [now]: 1 = Ganjil, 2 = Genap.
  static int activeSemester(DateTime now) => now.month >= 7 ? 1 : 2;

  /// Tahun start berdasarkan [angkatan], clamped agar tidak ke masa depan.
  static int startYearFromAngkatan(String angkatan, DateTime now) {
    final digits = angkatan.replaceAll(RegExp(r'[^0-9]'), '');
    final y = int.tryParse(digits);
    if (y == null) return activeYear(now);
    final upper = activeYear(now);
    if (y > upper) return upper;
    if (y < 1) return upper;
    return y;
  }

  /// Daftar tahun ajaran lengkap + flag `isActive` untuk periode yang sedang berjalan.
  static List<AcademicPeriod> buildPeriods({
    required DateTime now,
    required String angkatan,
    int? maxItems,
    int? endYear,
  }) {
    final start = startYearFromAngkatan(angkatan, now);
    final years = buildYearList(
      now: now,
      startYear: start,
      endYear: endYear,
      maxItems: maxItems ?? 8,
    );

    final activeYearStr = '${activeYear(now)}/${activeYear(now) + 1}';
    final activeSmt = activeSemester(now);

    final periods = <AcademicPeriod>[];
    for (final year in years) {
      for (final smt in [1, 2]) {
        periods.add(
          AcademicPeriod(
            tahunAkademik: year,
            semester: smt,
            isActive: year == activeYearStr && smt == activeSmt,
          ),
        );
      }
    }
    return periods;
  }

  /// Periode aktif terbaik (berdasarkan tanggal perangkat).
  static AcademicPeriod defaultPeriod(DateTime now) => AcademicPeriod(
        tahunAkademik: '${activeYear(now)}/${activeYear(now) + 1}',
        semester: activeSemester(now),
        isActive: true,
      );
}
