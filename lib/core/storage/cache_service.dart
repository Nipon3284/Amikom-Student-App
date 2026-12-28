import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/student_profile.dart';
import '../models/jadwal_item.dart';
import '../models/krs_item.dart';
import '../models/khs_item.dart';
import '../models/ujian_item.dart';

/// Cache data akademik per NPM dan per periode, dengan metadata
/// `lastUpdated` agar UI bisa menampilkan kapan data terakhir disinkronkan.
class CacheService {
  final SharedPreferences _prefs;

  CacheService(this._prefs);

  static const String _keyThemeMode = 'app_theme_mode';

  static String _sanitize(String npm) {
    final clean = npm.trim().toUpperCase().replaceAll(RegExp(r'[^A-Z0-9]'), '_');
    return clean.isEmpty ? 'anon' : clean;
  }

  // ---- Envelope helper -------------------------------------------------
  String? _write(String key, Object value) {
    final envelope = {'data': value, 'lastUpdated': DateTime.now().toIso8601String()};
    _prefs.setString(key, jsonEncode(envelope));
    return key;
  }

  _EnvelopeRaw _read(String key) {
    final raw = _prefs.getString(key);
    if (raw == null) return const _EnvelopeRaw.empty();
    try {
      final map = jsonDecode(raw) as Map<String, dynamic>;
      final ts = DateTime.tryParse(map['lastUpdated'] as String? ?? '') ?? DateTime.now();
      return _EnvelopeRaw(map['data'], ts);
    } catch (_) {
      return const _EnvelopeRaw.empty();
    }
  }

  // ---- Profile ---------------------------------------------------------
  Future<void> saveProfile(StudentProfile profile) async {
    _write('cache_profile_${_sanitize(profile.npm)}', profile.toJson());
  }

  StudentProfile? getProfile(String npm) {
    final env = _read('cache_profile_${_sanitize(npm)}');
    if (env.data == null) return null;
    try {
      return StudentProfile.fromJson(env.data! as Map<String, dynamic>);
    } catch (_) {
      return null;
    }
  }

  DateTime? getProfileUpdated(String npm) =>
      _read('cache_profile_${_sanitize(npm)}').lastUpdatedOrNull;

  // ---- Jadwal ----------------------------------------------------------
  Future<void> saveJadwal(String npm, List<JadwalItem> items) async {
    _write('cache_jadwal_${_sanitize(npm)}', items.map((e) => e.toJson()).toList());
  }

  List<JadwalItem>? getJadwal(String npm) {
    final env = _read('cache_jadwal_${_sanitize(npm)}');
    if (env.data == null) return null;
    try {
      final list = env.data! as List<dynamic>;
      return list.map((e) => JadwalItem.fromJson(e as Map<String, dynamic>)).toList();
    } catch (_) {
      return null;
    }
  }

  DateTime? getJadwalUpdated(String npm) =>
      _read('cache_jadwal_${_sanitize(npm)}').lastUpdatedOrNull;

  // ---- Jadwal Ujian (per jenis) ---------------------------------------
  Future<void> saveJadwalUjian(String npm, String jenis, List<UjianItem> items) async {
    _write('cache_ujian_${_sanitize(npm)}_${jenis.toLowerCase()}',
        items.map((e) => e.toJson()).toList());
  }

  List<UjianItem>? getJadwalUjian(String npm, {required String jenis}) {
    final env = _read('cache_ujian_${_sanitize(npm)}_${jenis.toLowerCase()}');
    if (env.data == null) return null;
    try {
      final list = env.data! as List<dynamic>;
      return list
          .map((e) => UjianItem.fromJson(e as Map<String, dynamic>))
          .toList();
    } catch (_) {
      return null;
    }
  }

  DateTime? getJadwalUjianUpdated(String npm, {required String jenis}) =>
      _read('cache_ujian_${_sanitize(npm)}_${jenis.toLowerCase()}').lastUpdatedOrNull;

  // ---- KRS -------------------------------------------------------------
  Future<void> saveKrs(String npm, List<KrsItem> items) async {
    _write('cache_krs_${_sanitize(npm)}', items.map((e) => e.toJson()).toList());
  }

  List<KrsItem>? getKrs(String npm) {
    final env = _read('cache_krs_${_sanitize(npm)}');
    if (env.data == null) return null;
    try {
      final list = env.data! as List<dynamic>;
      return list.map((e) => KrsItem.fromJson(e as Map<String, dynamic>)).toList();
    } catch (_) {
      return null;
    }
  }

  // ---- KHS (per tahun + semester) -------------------------------------
  String _khsKey(String npm, String thn, int smt) =>
      'cache_khs_${_sanitize(npm)}_${thn}_$smt';

  Future<void> saveKhs(String npm, KhsResult khs) async {
    _write(_khsKey(npm, khs.tahunAkademik, khs.semester), khs.toJson());
  }

  KhsResult? getKhs(String npm, {required String thn, required int smt}) {
    final env = _read(_khsKey(npm, thn, smt));
    if (env.data == null) return null;
    try {
      return KhsResult.fromJson(env.data! as Map<String, dynamic>);
    } catch (_) {
      return null;
    }
  }

  // ---- Theme Mode ------------------------------------------------------
  Future<void> setThemeMode(String mode) async =>
      _prefs.setString(_keyThemeMode, mode);

  String getThemeMode() => _prefs.getString(_keyThemeMode) ?? 'system';

  // ---- Per-user cleanup ------------------------------------------------
  /// Menghapus semua cache milik [npm] (dipanggil saat logout).
  Future<void> clearUser(String npm) async {
    final prefix = _sanitize(npm);
    final keys = _prefs
        .getKeys()
        .where((k) => k.startsWith('cache_') && k.contains(prefix))
        .toList();
    for (final k in keys) {
      await _prefs.remove(k);
    }
  }

  /// Hapus semua cache akademik (key tema tidak ikut terhapus).
  Future<void> clearAll() async {
    final keys = _prefs.getKeys().where((k) => k.startsWith('cache_')).toList();
    for (final k in keys) {
      await _prefs.remove(k);
    }
  }
}

/// Struktur pembungkus hasil baca (data + lastUpdated).
class _EnvelopeRaw {
  final Object? data;
  final DateTime? _lastUpdated;

  const _EnvelopeRaw(this.data, this._lastUpdated);
  const _EnvelopeRaw.empty() : this(null, null);

  DateTime? get lastUpdatedOrNull => _lastUpdated;
}
