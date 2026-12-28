import 'package:html/parser.dart' as html_parser;
import '../models/jadwal_item.dart';

/// Parser tabel jadwal kuliah portal (memisahkan logika scraping dari [PortalClient]
/// agar mudah diuji unit).
///
/// Baris dengan >= 10 kolom adalah data utama mata kuliah; baris dengan
/// >= 4 kolom adalah baris tambahan (mis. praktikum) yang mewarisi data di atasnya.
class JadwalParser {
  JadwalParser._();

  static List<JadwalItem> parse(String html) {
    final document = html_parser.parse(html);
    final rows = document.querySelectorAll('table.krsTable tr');

    final List<JadwalItem> result = [];
    int currentNo = 0;
    String currentKode = '';
    String currentNamaMk = '';
    String currentKelas = '';
    String currentDosen = '';
    int currentSks = 0;
    String currentBu = 'B';

    for (final row in rows) {
      final ths = row.querySelectorAll('th');
      if (ths.isNotEmpty) continue; // header

      final tds = row.querySelectorAll('td');
      if (tds.isEmpty) continue;

      if (tds.length >= 10) {
        currentNo = int.tryParse(tds[0].text.trim()) ?? (result.length + 1);
        currentKode = tds[1].text.trim();
        final rawMk = tds[2].innerHtml;
        final mkParts = rawMk.split(RegExp(r'<br\s*/?>', caseSensitive: false));
        currentNamaMk = html_parser.parse(mkParts[0]).body?.text.trim() ??
            tds[2].text.trim();
        currentKelas = mkParts.length > 1
            ? html_parser.parse(mkParts[1]).body?.text.trim() ??
                ''
            : '';
        currentDosen = tds[3].text.trim();
        currentSks = int.tryParse(tds[4].text.trim()) ?? 0;
        currentBu = tds[5].text.trim();

        final tipe = tds[6].text.trim();
        final hari = tds[7].text.trim();
        final ruang = tds[8].text.trim();
        final jam = tds[9].text.trim();

        result.add(
          JadwalItem(
            no: currentNo,
            kodeMk: currentKode,
            namaMk: currentNamaMk,
            kelas: currentKelas,
            dosen: currentDosen,
            sks: currentSks,
            statusBu: currentBu,
            tipe: tipe,
            hari: hari,
            ruang: ruang,
            jam: jam,
          ),
        );
      } else if (tds.length >= 4) {
        final tipe = tds[0].text.trim();
        final hari = tds[1].text.trim();
        final ruang = tds[2].text.trim();
        final jam = tds[3].text.trim();

        result.add(
          JadwalItem(
            no: currentNo,
            kodeMk: currentKode,
            namaMk: currentNamaMk,
            kelas: currentKelas,
            dosen: currentDosen,
            sks: currentSks,
            statusBu: currentBu,
            tipe: tipe,
            hari: hari,
            ruang: ruang,
            jam: jam,
          ),
        );
      }
    }

    return result;
  }
}
