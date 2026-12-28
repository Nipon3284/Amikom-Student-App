import 'package:flutter_test/flutter_test.dart';
import 'package:amikom_student/core/models/class_time.dart';

void main() {
  group('ClassTimeParser.tryParse', () {
    test('menangani format titik "12.30-14.10"', () {
      final t = ClassTimeParser.tryParse('12.30-14.10');
      expect(t, isNotNull);
      expect(t!.startMinutes, 12 * 60 + 30);
      expect(t.endMinutes, 14 * 60 + 10);
      expect(t.valid, isTrue);
    });

    test('menangani format titik dua + spasi "08:00 - 09.30 WIB"', () {
      final t = ClassTimeParser.tryParse('08:00 - 09.30 WIB');
      expect(t, isNotNull);
      expect(t!.startMinutes, 8 * 60);
      expect(t.endMinutes, 9 * 60 + 30);
    });

    test('label range format 2 digit jam + menit', () {
      final t = ClassTimeParser.tryParse('09.00-10.15');
      expect(t!.startLabel, '09:00');
      expect(t.endLabel, '10:15');
      expect(t.rangeLabel, '09:00 - 10:15');
    });

    test('return null untuk input kosong/invalid', () {
      expect(ClassTimeParser.tryParse(null), isNull);
      expect(ClassTimeParser.tryParse(''), isNull);
      expect(ClassTimeParser.tryParse('Belum Dijadwalkan'), isNull);
      // Hanya satu waktu -> tidak valid sebagai rentang
      expect(ClassTimeParser.tryParse('10.00'), isNull);
    });
  });

  group('ClassTimeParser.statusNow', () {
    final t = ClassTimeParser.tryParse('10.00-12.00')!;

    test('sebelum mulai -> upcoming dengan hitung mundur', () {
      final now = DateTime(2026, 12, 27, 9, 30);
      final s = ClassTimeParser.statusNow(t, now);
      expect(s.status, ClassStatus.upcoming);
      expect(s.startInMinutes, 30);
      expect(s.countdownLabel, 'Mulai dalam 30 menit');
    });

    test('saat berlangsung -> inProgress', () {
      final now = DateTime(2026, 12, 27, 10, 30);
      final s = ClassTimeParser.statusNow(t, now);
      expect(s.status, ClassStatus.inProgress);
      expect(s.countdownLabel, 'Sedang berlangsung');
    });

    test('setelah selesai -> finished', () {
      final now = DateTime(2026, 12, 27, 13, 0);
      final s = ClassTimeParser.statusNow(t, now);
      expect(s.status, ClassStatus.finished);
      expect(s.countdownLabel, 'Sudah selesai');
    });

    test('hitung mundur berjam', () {
      final now = DateTime(2026, 12, 27, 6, 0);
      final s = ClassTimeParser.statusNow(t, now);
      expect(s.status, ClassStatus.upcoming);
      expect(s.startInMinutes, 4 * 60);
      expect(s.countdownLabel, 'Mulai dalam 4 jam 0 menit');
    });
  });
}
