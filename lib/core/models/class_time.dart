/// Hasil parsing rentang jam kelas, mis. `12.30-14.10` menjadi menit dari tengah malam.
class ClassTime {
  final int startMinutes;
  final int endMinutes;

  const ClassTime({
    required this.startMinutes,
    required this.endMinutes,
  });

  bool get valid => startMinutes >= 0 && endMinutes >= startMinutes;

  String get startLabel => _format(startMinutes);
  String get endLabel => _format(endMinutes);
  String get rangeLabel => '$startLabel - $endLabel';

  static String _format(int minutes) {
    final h = (minutes ~/ 60) % 24;
    final m = minutes % 60;
    return '${h.toString().padLeft(2, '0')}:${m.toString().padLeft(2, '0')}';
  }
}

/// Status sebuah kelas relatif terhadap waktu sekarang.
enum ClassStatus { upcoming, inProgress, finished }

/// Hasil evaluasi satu kelas pada waktu tertentu.
class ClassStatusInfo {
  final ClassStatus status;
  final ClassTime time;

  /// Menit menuju mulai (berlaku saat [ClassStatus.upcoming]).
  final int startInMinutes;

  const ClassStatusInfo({
    required this.status,
    required this.time,
    this.startInMinutes = 0,
  });

  /// Label hitung mundur singkat, mis. "Mulai dalam 25 menit".
  String get countdownLabel {
    if (status == ClassStatus.inProgress) return 'Sedang berlangsung';
    if (status == ClassStatus.finished) return 'Sudah selesai';
    final minutes = startInMinutes;
    if (minutes < 1) return 'Sedikit lagi';
    final h = minutes ~/ 60;
    final m = minutes % 60;
    if (h > 0) return 'Mulai dalam $h jam $m menit';
    return 'Mulai dalam $m menit';
  }
}

/// Parser rentang jam yang toleran terhadap variasi format portal:
/// `12.30-14.10`, `12:30 - 14:10`, `08.00 - 10.00 WIB`.
class ClassTimeParser {
  static final RegExp _timeRe = RegExp(r'(\d{1,2})[:.](\d{2})');

  ClassTimeParser._();

  /// Mengembalikan [ClassTime] yang valid, atau `null` jika tidak dapat dibaca.
  static ClassTime? tryParse(String? raw) {
    if (raw == null) return null;
    final s = raw.trim();
    if (s.isEmpty) return null;

    final matches = _timeRe.allMatches(s).toList();
    if (matches.length < 2) return null;

    final start = _minutes(matches.first);
    final end = _minutes(matches.last);
    if (start < 0 || end < 0) return null;

    final parsed = ClassTime(startMinutes: start, endMinutes: end);
    return parsed.valid ? parsed : null;
  }

  /// Evaluasi status [time] pada waktu [now].
  static ClassStatusInfo statusNow(ClassTime time, DateTime now) {
    final nowMinutes = now.hour * 60 + now.minute;
    if (nowMinutes < time.startMinutes) {
      return ClassStatusInfo(
        status: ClassStatus.upcoming,
        time: time,
        startInMinutes: time.startMinutes - nowMinutes,
      );
    }
    if (nowMinutes < time.endMinutes) {
      return ClassStatusInfo(status: ClassStatus.inProgress, time: time);
    }
    return ClassStatusInfo(status: ClassStatus.finished, time: time);
  }

  static int _minutes(RegExpMatch m) {
    final h = int.tryParse(m.group(1)!) ?? -1;
    final min = int.tryParse(m.group(2)!) ?? -1;
    if (h < 0 || h > 23) return -1;
    if (min < 0 || min > 59) return -1;
    return h * 60 + min;
  }
}
