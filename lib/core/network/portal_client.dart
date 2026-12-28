import 'dart:convert';
import 'package:cookie_jar/cookie_jar.dart';
import 'package:dio/dio.dart';
import 'package:dio_cookie_manager/dio_cookie_manager.dart';
import 'package:flutter/foundation.dart' show debugPrint;
import 'package:html/parser.dart' as html_parser;
import '../utils/jadwal_parser.dart';
import '../utils/profile_parser.dart';
import '../utils/ujian_parser.dart';
import '../models/app_error.dart';
import '../models/student_profile.dart';
import '../models/jadwal_item.dart';
import '../models/krs_item.dart';
import '../models/khs_item.dart';
import '../models/presensi_model.dart';
import '../models/ujian_item.dart';

class PortalClient {
  static const String baseUrl = 'https://student.amikompurwokerto.ac.id';
  late final Dio _dio;
  late final CookieJar _cookieJar;

  /// Sesi masih valid (bukan redirect ke halaman login).
  bool _isAuthed = true;

  void _markAuthed() => _isAuthed = true;

  bool get isSessionValid => _isAuthed;

  /// Mendeteksi apakah portal mengembalikan halaman login (sesi berakhir).
  bool _looksLikeLoginPage(String body) {
    final b = body.toLowerCase();
    return b.contains('/auth/toenter') ||
        (b.contains('student service center') && b.contains('enter npm'));
  }

  /// Log error terstruktur tanpa pernah mencetak password atau cookie.
  void _log(String tag, AppErrorType type, Object e) {
    debugPrint('[PortalClient:$tag] ${type.name}: ${AppError.from(e).message}');
  }

  PortalClient({CookieJar? cookieJar}) {
    _cookieJar = cookieJar ?? CookieJar();
    _dio = Dio(
      BaseOptions(
        baseUrl: baseUrl,
        connectTimeout: const Duration(seconds: 15),
        receiveTimeout: const Duration(seconds: 20),
        headers: {
          'User-Agent':
              'Mozilla/5.0 (Linux; Android 14; Mobile) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/124.0.0.0 Mobile Safari/537.36',
          'Accept':
              'text/html,application/xhtml+xml,application/xml;q=0.9,image/avif,image/webp,*/*;q=0.8',
          'Accept-Language': 'id-ID,id;q=0.9,en-US;q=0.8,en;q=0.7',
        },
        followRedirects: true,
        validateStatus: (status) => status != null && status < 500,
      ),
    );
    _dio.interceptors.add(CookieManager(_cookieJar));
  }

  /// Authenticate against Amikom Purwokerto Student Portal
  Future<bool> login(String npm, String password) async {
    try {
      final response = await _dio.post(
        '/auth/toenter',
        data: {
          'pengguna': npm.trim(),
          'passw': password.trim(),
        },
        options: Options(
          contentType: Headers.formUrlEncodedContentType,
        ),
      );

      final body = response.data.toString().trim();
      final ok = body == '111';
      _markAuthed();
      if (!ok) {
        debugPrint('[PortalClient:login] kredensial ditolak portal');
      }
      return ok;
    } catch (e) {
      _log('login', AppErrorType.network, e);
      return false;
    }
  }

  /// Scrape Dashboard & Profile details from /main
  Future<StudentProfile> fetchProfile(String npm) async {
    final response = await _dio.get('/main');
    final raw = response.data.toString();
    if (_looksLikeLoginPage(raw)) {
      _isAuthed = false;
      throw AppError(AppErrorType.sessionExpired, 'Sesi portal berakhir');
    }
    return ProfileParser.parse(raw, npm: npm, baseUrl: baseUrl);
  }

  /// Fetch Enrolled Course Plan (KRS)
  Future<List<KrsItem>> fetchKRS() async {
    final response = await _dio.get('/akademik/makul_pengajuan_diambil');
    final dynamic data = response.data is String ? jsonDecode(response.data) : response.data;
    if (data is List) {
      return data.map((e) => KrsItem.fromJson(e as Map<String, dynamic>)).toList();
    }
    return [];
  }

  /// Scrape Jadwal Kuliah table from /akademik/get_jadwal?mod=kuliah
  Future<List<JadwalItem>> fetchJadwal() async {
    final response = await _dio.get('/akademik/get_jadwal?mod=kuliah');
    final raw = response.data.toString();
    if (_looksLikeLoginPage(raw)) {
      _isAuthed = false;
      throw AppError(AppErrorType.sessionExpired, 'Sesi portal berakhir');
    }
    return JadwalParser.parse(raw);
  }

  /// Fetch Jadwal Ujian dari `/akademik/get_jadwal?mod={jenis}`.
  /// [jenis] = 'uts' | 'uas' | 'skripsi' (nilai 'ujian' TIDAK valid: body kosong).
  /// Respons berupa JSON; `[]` = belum ada jadwal (sah, bukan error).
  Future<List<UjianItem>> fetchJadwalUjian({required String jenis}) async {
    final response =
        await _dio.get('/akademik/get_jadwal?mod=${jenis.toLowerCase()}');
    final raw = response.data.toString();
    if (_looksLikeLoginPage(raw)) {
      _isAuthed = false;
      throw AppError(AppErrorType.sessionExpired, 'Sesi portal berakhir');
    }
    return UjianParser.parse(raw, jenis: jenis.toLowerCase());
  }

  /// Fetch KHS / Nilai for a given academic year and semester
  Future<KhsResult> fetchKHS({required String thn, required int smt}) async {
    final response = await _dio.post(
      '/akademik/get_khs',
      data: {
        'thn': thn,
        'smt': smt.toString(),
      },
      options: Options(contentType: Headers.formUrlEncodedContentType),
    );

    final dynamic body = response.data is String ? jsonDecode(response.data) : response.data;
    if (body is Map<String, dynamic>) {
      final finishEvaluasi = body['finish_evaluasi'] as bool? ?? true;
      final canViewSkripsi = body['can_view_skripsi'] as bool? ?? true;
      final rawList = body['data'] as List<dynamic>? ?? [];

      final items = rawList.map((e) => NilaiItem.fromJson(e as Map<String, dynamic>)).toList();

      double sumBobot = 0.0;
      int sumSks = 0;
      for (final item in items) {
        sumBobot += item.bobot;
        sumSks += item.sks;
      }
      final ips = sumSks > 0 ? (sumBobot / sumSks) : 0.0;

      return KhsResult(
        tahunAkademik: thn,
        semester: smt,
        finishEvaluasi: finishEvaluasi,
        canViewSkripsi: canViewSkripsi,
        items: items,
        ips: double.parse(ips.toStringAsFixed(2)),
        totalSks: sumSks,
      );
    }

    return KhsResult(
      tahunAkademik: thn,
      semester: smt,
      finishEvaluasi: true,
      canViewSkripsi: true,
      items: [],
      ips: 0.0,
      totalSks: 0,
    );
  }

  /// Check if there are any unvalidated courses
  Future<List<UnvalidatedCourse>> checkUnvalidatedPresensi() async {
    try {
      final response = await _dio.post(
        '/pembelajaran/list_makul_belum_validasi',
        options: Options(contentType: Headers.formUrlEncodedContentType),
      );
      final dynamic body = response.data is String ? jsonDecode(response.data) : response.data;
      if (body is Map<String, dynamic>) {
        final List<UnvalidatedCourse> list = [];
        body.forEach((key, val) {
          if (val is Map<String, dynamic>) {
            list.add(UnvalidatedCourse.fromJson(key, val));
          }
        });
        return list;
      }
    } catch (e) {
      _log('unvalidated', AppErrorType.parsingFailed, e);
    }
    return [];
  }

  /// Get semesters list for a given academic year
  Future<List<Map<String, dynamic>>> fetchPresensiSemesters(String thnAkademik) async {
    try {
      final response = await _dio.post(
        '/pembelajaran/getSem',
        data: {'thn_akademik': thnAkademik},
        options: Options(contentType: Headers.formUrlEncodedContentType),
      );
      final document = html_parser.parse(response.data);
      final options = document.querySelectorAll('option');
      final list = <Map<String, dynamic>>[];
      for (final opt in options) {
        final val = int.tryParse(opt.attributes['value'] ?? '');
        final label = opt.text.trim();
        if (val != null) {
          list.add({'value': val, 'label': label.isNotEmpty ? label : (val == 1 ? 'Ganjil' : 'Genap')});
        }
      }
      if (list.isNotEmpty) return list;
    } catch (e) {
      _log('semesters', AppErrorType.parsingFailed, e);
    }
    return [
      {'value': 1, 'label': 'Ganjil'},
      {'value': 2, 'label': 'Genap'},
    ];
  }

  /// Get courses list for attendance
  Future<List<Map<String, String>>> fetchPresensiCourses(String thnAkademik, int semester) async {
    try {
      final response = await _dio.post(
        '/pembelajaran/getmakul',
        data: {
          'thn_akademik': thnAkademik,
          'semester': semester.toString(),
        },
        options: Options(contentType: Headers.formUrlEncodedContentType),
      );
      final document = html_parser.parse(response.data);
      final options = document.querySelectorAll('option');
      final list = <Map<String, String>>[];
      for (final opt in options) {
        final val = opt.attributes['value']?.trim() ?? '';
        final label = opt.text.trim();
        if (val.isNotEmpty && !val.contains('--Pilih--')) {
          list.add({'value': val, 'label': label});
        }
      }
      return list;
    } catch (e) {
      _log('presensiCourses', AppErrorType.parsingFailed, e);
    }
    return [];
  }

  /// Fetch full attendance table for a course
  Future<PresensiDetailData> fetchPresensiDetails({
    required String thnAkademik,
    required int semester,
    required String makulKey,
  }) async {
    try {
      final response = await _dio.post(
        '/pembelajaran/getabsenmhs',
        data: {
          'thn_akademik': thnAkademik,
          'semester': semester.toString(),
          'makul': makulKey,
        },
        options: Options(contentType: Headers.formUrlEncodedContentType),
      );

      final document = html_parser.parse(response.data);
      final tipe = document.querySelector('h3')?.text.trim() ?? 'Perkuliahan Teori';
      String namaDosen = document.querySelector('h4')?.text.trim() ?? '';
      if (namaDosen.startsWith('Nama Dosen :')) {
        namaDosen = namaDosen.replaceFirst('Nama Dosen :', '').trim();
      }

      final items = <PresensiSessionItem>[];
      int prosentaseHadir = 0;
      int prosentaseIzin = 0;
      int prosentaseTanpaKeterangan = 0;
      int prosentaseSakit = 0;
      int prosentaseBelum = 0;
      int akumulasiNilai = 0;

      final tables = document.querySelectorAll('table');
      if (tables.isNotEmpty) {
        final mainTable = tables[0];
        final rows = mainTable.querySelectorAll('tr');

        for (final row in rows) {
          final tds = row.querySelectorAll('td');
          if (tds.length == 3 && !row.text.contains('Keterangan')) {
            final tanggal = tds[0].text.trim();
            final materi = tds[1].text.trim();
            final statusTd = tds[2];
            final link = statusTd.querySelector('a');

            String status = statusTd.text.trim();
            int? editId;
            String mkl = '';
            String teori = '';
            String praktek = '';
            String jenisPilih = 'teori';

            if (link != null) {
              status = 'B';
              final onclick = link.attributes['onclick'] ?? '';
              final match = RegExp(
                r"edit_presensikehadiran\((\d+),\s*'([^']*)',\s*'([^']*)',\s*'([^']*)',\s*'([^']*)'\)",
              ).firstMatch(onclick);
              if (match != null) {
                editId = int.tryParse(match.group(1)!);
                mkl = match.group(2)!;
                teori = match.group(3)!;
                praktek = match.group(4)!;
                jenisPilih = match.group(5)!;
              }
            } else {
              final upper = status.toUpperCase();
              if (upper.contains('H')) {
                status = 'H';
              } else if (upper.contains('I')) {
                status = 'I';
              } else if (upper.contains('S')) {
                status = 'S';
              } else if (upper.contains('A')) {
                status = 'A';
              } else if (upper.contains('B')) {
                status = 'B';
              }
            }

            items.add(
              PresensiSessionItem(
                tanggal: tanggal,
                materi: materi,
                status: status,
                editId: editId,
                namaMk: mkl,
                kuliahTeori: teori,
                kuliahPraktek: praktek,
                jenisPilih: jenisPilih,
              ),
            );
          } else if (tds.length == 2) {
            final label = tds[0].text.trim().toLowerCase();
            final val = int.tryParse(tds[1].text.trim()) ?? 0;
            if (label.contains('prosentase hadir') || label.contains('persentase hadir')) {
              prosentaseHadir = val;
            } else if (label.contains('prosentase izin') || label.contains('persentase izin') || label.contains('ijin')) {
              prosentaseIzin = val;
            } else if (label.contains('tanpa keterangan') || label.contains('alpa')) {
              prosentaseTanpaKeterangan = val;
            } else if (label.contains('prosentase sakit') || label.contains('persentase sakit')) {
              prosentaseSakit = val;
            } else if (label.contains('belum validasi')) {
              prosentaseBelum = val;
            } else if (label.contains('akumulasi nilai')) {
              akumulasiNilai = val;
            }
          }
        }
      }

      if (tables.length > 1) {
        final summaryTable = tables[1];
        final rows = summaryTable.querySelectorAll('tr');
        for (final row in rows) {
          final tds = row.querySelectorAll('td');
          if (tds.length == 2) {
            final label = tds[0].text.trim().toLowerCase();
            final val = int.tryParse(tds[1].text.trim()) ?? 0;
            if (label.contains('akumulasi nilai')) {
              akumulasiNilai = val;
            } else if (label.contains('prosentase hadir') || label.contains('persentase hadir')) {
              prosentaseHadir = val;
            } else if (label.contains('prosentase izin') || label.contains('ijin')) {
              prosentaseIzin = val;
            } else if (label.contains('tanpa keterangan')) {
              prosentaseTanpaKeterangan = val;
            } else if (label.contains('prosentase sakit')) {
              prosentaseSakit = val;
            } else if (label.contains('belum validasi')) {
              prosentaseBelum = val;
            }
          }
        }
      }

      return PresensiDetailData(
        tipe: tipe,
        namaDosen: namaDosen,
        items: items,
        prosentaseHadir: prosentaseHadir,
        prosentaseIzin: prosentaseIzin,
        prosentaseTanpaKeterangan: prosentaseTanpaKeterangan,
        prosentaseSakit: prosentaseSakit,
        prosentaseBelumValidasi: prosentaseBelum,
        akumulasiNilai: akumulasiNilai,
      );
    } catch (e) {
      _log('presensiDetails', AppErrorType.parsingFailed, e);
      return PresensiDetailData.empty();
    }
  }

  /// Fetch modal detail when student taps [ B ] button
  Future<PresensiModalDetail?> fetchPresensiModalData(
    int idPresensiDosen, {
    String jenisPilih = 'teori',
  }) async {
    try {
      final response = await _dio.get('/pembelajaran/ajax_editpresensi/$idPresensiDosen');
      final dynamic body = response.data is String ? jsonDecode(response.data) : response.data;
      if (body is Map<String, dynamic>) {
        return PresensiModalDetail.fromJson(body, jenisPilih: jenisPilih);
      }
    } catch (e) {
      _log('presensiModal', AppErrorType.parsingFailed, e);
    }
    return null;
  }

  /// Submit Presensi Validation (converts 'B' to 'H' in real-time)
  Future<bool> submitPresensiValidation({
    required String jenisPilih,
    required String idPresensiMhs,
    required String idPresensiDosen,
    required String kuliahTeori,
    required String kuliahPraktek,
    String kesesuaianPerkuliahan = '1',
    String kesesuaianMateri = '1',
    String penilaianMhs = '4',
    String kritikSaran = '',
  }) async {
    try {
      final response = await _dio.post(
        '/pembelajaran/update_presensimhs',
        data: {
          'jenispilih': jenisPilih,
          'idpresensimhstexs': idPresensiMhs,
          'idpresensidosen': idPresensiDosen,
          'kuliahteori': kuliahTeori,
          'kuliahpraktek': kuliahPraktek,
          'kesesuaian_perkuliahan': kesesuaianPerkuliahan,
          'kesesuaian_materi': kesesuaianMateri,
          'penilaianmhs': penilaianMhs,
          'kritiksaran': kritikSaran,
        },
        options: Options(contentType: Headers.formUrlEncodedContentType),
      );

      final dynamic body = response.data is String ? jsonDecode(response.data) : response.data;
      if (body is Map<String, dynamic>) {
        return body['status'] == true;
      }
      return false;
    } catch (e) {
      _log('submitValidation', AppErrorType.network, e);
      return false;
    }
  }

  Future<void> logout() async {
    try {
      await _dio.get('/main/logout');
    } catch (e) {
      // Sesi mungkin sudah berakhir; cukup bersihkan cookie lokal.
      _log('logout', AppErrorType.sessionExpired, e);
    }
    _isAuthed = false;
    await _cookieJar.deleteAll();
  }
}
