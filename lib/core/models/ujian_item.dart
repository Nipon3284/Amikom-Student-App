/// Satu baris jadwal ujian dari portal
/// (`/akademik/get_jadwal?mod=uts|uas|skripsi`, format JSON terverifikasi 27 Des 2026).
class UjianItem {
  final String kodeMk;
  final String namaMk;
  final String tanggal; // mentah: "24-11-2026" (dd-mm-yyyy)
  final DateTime? tanggalDate;
  final String hari; // "Selasa"
  final String ruang; // "Gedung 1 - R.2.3"
  final String jamMulai; // "12:30"
  final String jamSelesai; // "14:00"
  final int noKursi;
  final int noRef;
  final bool cekMbkm;
  final String jenis; // 'uts' | 'uas' | 'skripsi'

  const UjianItem({
    required this.kodeMk,
    required this.namaMk,
    required this.tanggal,
    this.tanggalDate,
    required this.hari,
    required this.ruang,
    required this.jamMulai,
    required this.jamSelesai,
    required this.noKursi,
    required this.noRef,
    required this.cekMbkm,
    required this.jenis,
  });

  String get jam => '$jamMulai-$jamSelesai';

  /// Sudah lewat (tanggal ujian < tanggal hari ini).
  bool isPast(DateTime now) =>
      tanggalDate != null && tanggalDate!.isBefore(_startOfDay(now));

  static DateTime _startOfDay(DateTime d) => DateTime(d.year, d.month, d.day);

  Map<String, dynamic> toJson() => {
        'kodeMk': kodeMk,
        'namaMk': namaMk,
        'tanggal': tanggal,
        'tanggalDate': tanggalDate?.toIso8601String(),
        'hari': hari,
        'ruang': ruang,
        'jamMulai': jamMulai,
        'jamSelesai': jamSelesai,
        'noKursi': noKursi,
        'noRef': noRef,
        'cekMbkm': cekMbkm,
        'jenis': jenis,
      };

  factory UjianItem.fromJson(Map<String, dynamic> json, {String jenis = ''}) {
    final rawTanggal = (json['tanggal'] as String? ??
            (json['TANGGAL'] as String? ?? ''))
        .trim();
    return UjianItem(
      kodeMk: ((json['kodeMk'] as String?) ?? (json['KODE'] as String?) ?? '')
          .trim(),
      namaMk: ((json['namaMk'] as String?) ?? (json['MKL'] as String?) ?? '')
          .trim(),
      tanggal: rawTanggal,
      tanggalDate: parseTanggal(rawTanggal),
      hari: (json['hari'] as String?) ?? (json['HARI'] as String?) ?? '',
      ruang: (json['ruang'] as String?) ?? (json['RUANG'] as String?) ?? '',
      jamMulai: (json['jamMulai'] as String?) ??
          (json['JAM_MULAI'] as String?) ??
          '-',
      jamSelesai: (json['jamSelesai'] as String?) ??
          (json['JAM_SELESEI'] as String?) ??
          '-',
      noKursi: (json['noKursi'] as num?)?.toInt() ??
          (json['NOKURSI'] as num?)?.toInt() ??
          0,
      noRef: (json['noRef'] as num?)?.toInt() ??
          (json['NOREF'] as num?)?.toInt() ??
          0,
      cekMbkm: (json['cekMbkm'] as bool?) ?? (json['cek_mbkm'] as bool?) ?? false,
      jenis: (jenis.isNotEmpty
          ? jenis
          : (json['jenis'] as String? ?? ''))
              .trim()
              .toLowerCase(),
    );
  }

  /// Parse "24-11-2026" (dd-mm-yyyy) → DateTime, atau null jika tidak valid.
  static DateTime? parseTanggal(String raw) {
    final parts = raw.trim().split('-');
    if (parts.length != 3) return null;
    final d = int.tryParse(parts[0]);
    final m = int.tryParse(parts[1]);
    final y = int.tryParse(parts[2]);
    if (d == null || m == null || y == null) return null;
    if (m < 1 || m > 12 || d < 1 || d > 31) return null;
    return DateTime(y, m, d);
  }
}
