import 'package:flutter_test/flutter_test.dart';
import 'package:amikom_student/core/utils/academic_period_helper.dart';

void main() {
  group('Active year & semester', () {
    test('Juli -> tahun ajaran berjalan mulai tahun ini (Ganjil)', () {
      final now = DateTime(2026, 7, 1);
      expect(AcademicPeriodHelper.activeYear(now), 2026);
      expect(AcademicPeriodHelper.activeSemester(now), 1);
    });

    test('Januari -> tahun ajaran dimulai tahun sebelumnya (Genap)', () {
      final now = DateTime(2027, 1, 15);
      expect(AcademicPeriodHelper.activeYear(now), 2026);
      expect(AcademicPeriodHelper.activeSemester(now), 2);
    });

    test('label tahun ajaran format XXXX/YYYY', () {
      final now = DateTime(2026, 7, 1);
      final p = AcademicPeriodHelper.defaultPeriod(now);
      expect(p.tahunAkademik, '2026/2027');
      expect(p.semester, 1);
    });
  });

  group('buildYearList', () {
    test('menghasilkan tahun dari aktif mundur ke angkatan', () {
      final now = DateTime(2026, 7, 1);
      final years = AcademicPeriodHelper.buildYearList(now: now, startYear: 2024);
      // 2026/2027 (aktif) diturunkan ke 2024/2025
      expect(years, ['2026/2027', '2025/2026', '2024/2025']);
    });

    test('tidak melebihi maxItems', () {
      final now = DateTime(2026, 7, 1);
      final years = AcademicPeriodHelper.buildYearList(
          now: now, startYear: 2010, maxItems: 3);
      expect(years.length, 3);
    });
  });

  group('startYearFromAngkatan', () {
    final now = DateTime(2026, 7, 1);
    test('angkatan angka -> tahun start', () {
      expect(AcademicPeriodHelper.startYearFromAngkatan('2024', now), 2024);
    });

    test('angkatan mengandung teks -> extrak angka', () {
      expect(
          AcademicPeriodHelper.startYearFromAngkatan('Angkatan 2025', now), 2025);
    });

    test('angkatan di masa depan di-clamp ke tahun aktif', () {
      expect(
          AcademicPeriodHelper.startYearFromAngkatan('2030', now), 2026);
    });

    test('angkatan invalid -> fallback tahun aktif', () {
      expect(
          AcademicPeriodHelper.startYearFromAngkatan('belum tahu', now), 2026);
    });
  });

  group('buildPeriods', () {
    test('menandai periode aktif dan menyusun semester 1 lalu 2', () {
      final now = DateTime(2026, 7, 1);
      final periods =
          AcademicPeriodHelper.buildPeriods(now: now, angkatan: '2025');
      // 2026/2027 Ganjil(aktif), 2026/2027 Genap, 2025/2026 Ganjil, 2025/2026 Genap
      expect(periods.first.tahunAkademik, '2026/2027');
      expect(periods.first.semester, 1);
      expect(periods.first.isActive, isTrue);
      final anyGenapAktif =
          periods.where((p) => p.isActive && p.semester == 2).length;
      expect(anyGenapAktif, 0);
    });
  });
}
