import 'dart:convert';
import '../models/ujian_item.dart';

/// Parser murni untuk respons JSON endpoint
/// `GET /akademik/get_jadwal?mod=uts|uas|skripsi`.
///
/// Diverifikasi 27 Des 2026: respons adalah JSON array dengan key kapital
/// (`KODE`, `MKL`, `TANGGAL` dd-mm-yyyy, `HARI`, `RUANG`, `JAM_MULAI`,
/// `JAM_SELESEI`, `NOKURSI`, `NOREF`, `cek_mbkm`). `KODE` bisa punya
/// spasi trailing. Body kosong / `[]` → daftar kosong (sah, bukan error).
class UjianParser {
  const UjianParser._();

  static List<UjianItem> parse(String raw, {required String jenis}) {
    final body = raw.trim();
    if (body.isEmpty || body == '[]') return const [];
    final dynamic decoded = jsonDecode(body);
    if (decoded is! List) return const [];
    return decoded
        .whereType<Map<String, dynamic>>()
        .map((e) => UjianItem.fromJson(e, jenis: jenis))
        .toList();
  }
}
