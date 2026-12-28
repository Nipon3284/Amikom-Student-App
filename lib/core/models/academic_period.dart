/// Periode akademik yang sedang dipakai (tahun ajaran + semester).
///
/// Tahun ajaran memakai format portal, mis. `2026/2027`.
/// Semester `1` = Ganjil, `2` = Genap.
class AcademicPeriod {
  final String tahunAkademik;
  final int semester;
  final bool isActive;

  const AcademicPeriod({
    required this.tahunAkademik,
    required this.semester,
    this.isActive = false,
  });

  bool get isGanjil => semester == 1;

  String get labelSemester => semester == 1 ? 'Ganjil' : 'Genap';

  String get label => '$tahunAkademik • $labelSemester';

  @override
  String toString() => label;

  /// Kunci unik untuk cache / state, mis. `2026/2027-1`.
  String get id => '$tahunAkademik-$semester';

  bool matches(String tahun, int smt) =>
      tahun == tahunAkademik && smt == semester;

  @override
  bool operator ==(Object other) =>
      other is AcademicPeriod &&
      other.tahunAkademik == tahunAkademik &&
      other.semester == semester;

  @override
  int get hashCode => Object.hash(tahunAkademik, semester);

  Map<String, dynamic> toJson() => {
        'tahunAkademik': tahunAkademik,
        'semester': semester,
        'isActive': isActive,
      };

  factory AcademicPeriod.fromJson(Map<String, dynamic> json) => AcademicPeriod(
        tahunAkademik: json['tahunAkademik'] as String? ?? '',
        semester: (json['semester'] as num?)?.toInt() ?? 1,
        isActive: json['isActive'] as bool? ?? false,
      );
}
