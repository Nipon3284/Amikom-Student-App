import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:amikom_student/core/storage/cache_service.dart';
import 'package:amikom_student/core/models/student_profile.dart';
import 'package:amikom_student/core/models/jadwal_item.dart';
import 'package:amikom_student/core/models/khs_item.dart';
import 'package:amikom_student/core/models/ujian_item.dart';

StudentProfile _profile(String npm) => StudentProfile(
      npm: npm,
      nama: 'Nama $npm',
      noHp: '',
      email: '',
      fakultas: 'Fak',
      prodi: 'Prodi',
      angkatan: '2024',
      dpa: '',
      fotoUrl: '',
      ipk: 3.5,
      totalSks: 40,
      sksSekarang: 18,
      status: 'Aktif',
    );

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('CacheService per akun', () {
    test('data dua akun tidak saling menimpa', () async {
      final prefs = await SharedPreferences.getInstance();
      final cache = CacheService(prefs);

      await cache.saveProfile(_profile('111111'));
      await cache.saveProfile(_profile('222222'));

      final a = cache.getProfile('111111');
      final b = cache.getProfile('222222');
      expect(a!.nama, 'Nama 111111');
      expect(b!.nama, 'Nama 222222');
    });

    test('akun yang tidak diketahui tidak membaca data akun lain', () async {
      final prefs = await SharedPreferences.getInstance();
      final cache = CacheService(prefs);
      await cache.saveProfile(_profile('111111'));
      expect(cache.getProfile('333333'), isNull);
    });

    test('getProfileUpdated menyimpan waktu update terakhir', () async {
      final prefs = await SharedPreferences.getInstance();
      final cache = CacheService(prefs);
      expect(cache.getProfileUpdated('111'), isNull);

      final before = DateTime.now();
      await cache.saveProfile(_profile('111'));
      final updated = cache.getProfileUpdated('111');
      expect(updated, isNotNull);
      expect(updated!.difference(before).inSeconds.abs(), lessThan(10));
    });
  });

  group('CacheService KHS per semester', () {
    KhsResult khs(String thn, int smt, double ips) => KhsResult(
          tahunAkademik: thn,
          semester: smt,
          finishEvaluasi: true,
          canViewSkripsi: true,
          items: [],
          ips: ips,
          totalSks: 18,
        );

    test('KHS semester berbeda tidak saling menimpa', () async {
      final prefs = await SharedPreferences.getInstance();
      final cache = CacheService(prefs);

      await cache.saveKhs('111', khs('2024/2025', 1, 3.2));
      await cache.saveKhs('111', khs('2024/2025', 2, 3.8));

      expect(cache.getKhs('111', thn: '2024/2025', smt: 1)!.ips,
          closeTo(3.2, 0.0001));
      expect(cache.getKhs('111', thn: '2024/2025', smt: 2)!.ips,
          closeTo(3.8, 0.0001));
    });
  });

  group('clearUser', () {
    test('hanya menghapus cache milik NPM yang dihapus', () async {
      final prefs = await SharedPreferences.getInstance();
      final cache = CacheService(prefs);

      await cache.saveProfile(_profile('111111'));
      await cache.saveProfile(_profile('222222'));
      await cache.saveJadwal('111111', [
        JadwalItem(
            no: 1,
            kodeMk: 'IF1',
            namaMk: 'MK',
            kelas: '',
            dosen: '',
            sks: 3,
            statusBu: 'B',
            tipe: 'Teori',
            hari: 'Senin',
            ruang: 'R1',
            jam: '08.00-09.40')
      ]);

      await cache.clearUser('111111');

      expect(cache.getProfile('111111'), isNull);
      expect(cache.getJadwal('111111'), isNull);
      expect(cache.getProfile('222222'), isNotNull);
    });
  });

  group('CacheService jadwal ujian', () {
    UjianItem uji(String jenis) => UjianItem(
          kodeMk: 'X1',
          namaMk: 'MK Ujian',
          tanggal: '10-01-2027',
          tanggalDate: DateTime(2027, 1, 10),
          hari: 'Senin',
          ruang: 'R1',
          jamMulai: '08:00',
          jamSelesai: '10:00',
          noKursi: 1,
          noRef: 1,
          cekMbkm: false,
          jenis: jenis,
        );

    test('UTS dan UAS tersimpan terpisah per jenis', () async {
      final prefs = await SharedPreferences.getInstance();
      final cache = CacheService(prefs);

      await cache.saveJadwalUjian('111', 'uts', [uji('uts')]);
      await cache.saveJadwalUjian('111', 'uas', [uji('uas')]);

      expect(cache.getJadwalUjian('111', jenis: 'uts')!.first.namaMk, 'MK Ujian');
      expect(cache.getJadwalUjian('111', jenis: 'uas')!.first.jenis, 'uas');
      expect(cache.getJadwalUjian('222', jenis: 'uts'), isNull);
    });

    test('clearUser ikut menghapus cache ujian', () async {
      final prefs = await SharedPreferences.getInstance();
      final cache = CacheService(prefs);
      await cache.saveJadwalUjian('111', 'uts', [uji('uts')]);
      await cache.clearUser('111');
      expect(cache.getJadwalUjian('111', jenis: 'uts'), isNull);
    });
  });

  group('metadata envelope', () {
    test('data tersimpan bersama lastUpdated', () async {
      final prefs = await SharedPreferences.getInstance();
      final cache = CacheService(prefs);
      await cache.saveProfile(_profile('555555'));

      final rawKey = prefs
          .getKeys()
          .firstWhere((k) => k.startsWith('cache_profile_'));
      final decoded =
          jsonDecode(prefs.getString(rawKey)!) as Map<String, dynamic>;
      expect(decoded.containsKey('data'), isTrue);
      expect(decoded.containsKey('lastUpdated'), isTrue);
      expect(DateTime.tryParse(decoded['lastUpdated'] as String), isNotNull);
    });
  });
}
