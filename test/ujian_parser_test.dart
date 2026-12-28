import 'package:flutter_test/flutter_test.dart';
import 'package:amikom_student/core/utils/ujian_parser.dart';
import 'package:amikom_student/core/models/ujian_item.dart';

void main() {
  group('UjianParser', () {
    test('memparse JSON portal utuh (format terverifikasi)', () {
      const raw = '''
[{"KODE":"PSSIW047  ","MKL":"Implementasi dan Pengujian Perangkat Lunak","TANGGAL":"24-11-2026","HARI":"Selasa","RUANG":"Gedung 1 - R.2.3","JAM_MULAI":"12:30","JAM_SELESEI":"14:00","NOKURSI":2,"NOREF":2276,"cek_mbkm":false}]
''';
      final items = UjianParser.parse(raw, jenis: 'uts');

      expect(items, hasLength(1));
      final i = items.first;
      expect(i.kodeMk, 'PSSIW047'); // spasi trailing di-trim
      expect(i.namaMk, 'Implementasi dan Pengujian Perangkat Lunak');
      expect(i.tanggal, '24-11-2026');
      expect(i.tanggalDate, DateTime(2026, 11, 24));
      expect(i.hari, 'Selasa');
      expect(i.ruang, 'Gedung 1 - R.2.3');
      expect(i.jamMulai, '12:30');
      expect(i.jamSelesai, '14:00');
      expect(i.jam, '12:30-14:00');
      expect(i.noKursi, 2);
      expect(i.noRef, 2276);
      expect(i.cekMbkm, isFalse);
      expect(i.jenis, 'uts');
    });

    test('body kosong menghasilkan daftar kosong (bukan error)', () {
      expect(UjianParser.parse('', jenis: 'uas'), isEmpty);
      expect(UjianParser.parse('\r\n', jenis: 'uas'), isEmpty);
    });

    test('[] menghasilkan daftar kosong', () {
      expect(UjianParser.parse('[]', jenis: 'skripsi'), isEmpty);
    });

    test('item tanpa KODE / TANGGAL tetap aman', () {
      const raw = '[{"MKL":"MK Tanpa Kode","NOKURSI":null}]';
      final items = UjianParser.parse(raw, jenis: 'uts');
      expect(items, hasLength(1));
      expect(items.first.kodeMk, '');
      expect(items.first.tanggalDate, isNull);
      expect(items.first.jamMulai, '-');
      expect(items.first.noKursi, 0);
    });

    test('jenis di-normalisasi ke huruf kecil', () {
      const raw = '[{"KODE":"A1","MKL":"MK"}]';
      final items = UjianParser.parse(raw, jenis: 'UAS');
      expect(items.first.jenis, 'uas');
    });
  });

  group('UjianItem', () {
    test('parseTanggal dd-mm-yyyy', () {
      expect(UjianItem.parseTanggal('24-11-2026'), DateTime(2026, 11, 24));
      expect(UjianItem.parseTanggal('1-1-2026'), DateTime(2026, 1, 1));
    });

    test('parseTanggal menolak input tidak valid', () {
      expect(UjianItem.parseTanggal('2026-11-24'), isNull);
      expect(UjianItem.parseTanggal('31-13-2026'), isNull);
      expect(UjianItem.parseTanggal('abc'), isNull);
      expect(UjianItem.parseTanggal(''), isNull);
    });

    test('isPast membandingkan tanggal ujian vs hari ini', () {
      final item = UjianItem(
        kodeMk: 'A',
        namaMk: 'MK',
        tanggal: '10-12-2026',
        tanggalDate: DateTime(2026, 12, 10),
        hari: 'Kamis',
        ruang: 'R1',
        jamMulai: '08:00',
        jamSelesai: '10:00',
        noKursi: 1,
        noRef: 1,
        cekMbkm: false,
        jenis: 'uts',
      );
      expect(item.isPast(DateTime(2026, 12, 11)), isTrue);
      expect(item.isPast(DateTime(2026, 12, 10)), isFalse);
      expect(item.isPast(DateTime(2026, 12, 9)), isFalse);
    });

    test('roundtrip JSON', () {
      final item = UjianItem(
        kodeMk: 'A',
        namaMk: 'MK',
        tanggal: '10-12-2026',
        tanggalDate: DateTime(2026, 12, 10),
        hari: 'Kamis',
        ruang: 'R1',
        jamMulai: '08:00',
        jamSelesai: '10:00',
        noKursi: 5,
        noRef: 42,
        cekMbkm: true,
        jenis: 'uas',
      );
      final decoded = UjianItem.fromJson(item.toJson(), jenis: 'uas');
      expect(decoded.kodeMk, item.kodeMk);
      expect(decoded.tanggalDate, DateTime(2026, 12, 10));
      expect(decoded.noKursi, 5);
      expect(decoded.cekMbkm, isTrue);
      expect(decoded.jenis, 'uas');
    });
  });
}
