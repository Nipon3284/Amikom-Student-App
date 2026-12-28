import 'package:html/parser.dart' as html_parser;
import '../models/student_profile.dart';

/// Parser detail profil mahasiswa dari halaman `/main`.
class ProfileParser {
  ProfileParser._();

  static StudentProfile parse(String html, {required String npm, String baseUrl = 'https://student.amikompurwokerto.ac.id'}) {
    final document = html_parser.parse(html);

    String nama = '';
    String noHp = '';
    String email = '';
    String fakultas = '';
    String prodi = '';
    String angkatan = '';
    String dpa = '';
    String status = 'Aktif';
    double ipk = 0.0;
    int totalSks = 0;
    int sksSekarang = 0;

    // Parse form groups inside profile panel
    final formGroups = document.querySelectorAll('.form-horizontal .form-group');
    for (final fg in formGroups) {
      final label = fg.querySelector('label.col-sm-4')?.text.trim() ?? '';
      final valEl = fg.querySelector('label.col-sm-8');
      String val = valEl?.text.trim() ?? '';
      if (val.startsWith(':')) {
        val = val.substring(1).trim();
      }

      if (label.contains('Nama')) {
        nama = val;
      } else if (label.contains('No Hp')) {
        noHp = val;
      } else if (label.contains('Email')) {
        email = val;
      } else if (label.contains('Fakultas')) {
        fakultas = val;
      } else if (label.contains('Prodi')) {
        prodi = val;
      } else if (label.contains('Angkatan')) {
        angkatan = val;
      } else if (label.contains('Pembimbing')) {
        dpa = val;
      }
    }

    // Parse Tile Stats (Total SKS, IPK, SKS Sekarang)
    final tiles = document.querySelectorAll('.tile-box');
    for (final tile in tiles) {
      final header = tile.querySelector('.tile-header')?.text.trim() ?? '';
      final content = tile.querySelector('.tile-content-wrapper')?.text.trim() ?? '';

      if (header.contains('Total SKS')) {
        totalSks = int.tryParse(content.replaceAll(RegExp(r'[^0-9]'), '')) ?? totalSks;
      } else if (header.contains('IPK')) {
        ipk = double.tryParse(content.trim()) ?? ipk;
      } else if (header.contains('SKS sekarang')) {
        sksSekarang = int.tryParse(content.replaceAll(RegExp(r'[^0-9]'), '')) ?? sksSekarang;
      }
    }

    // Parse Status
    final ribbon = document.querySelector('.ribbon .bg-primary');
    if (ribbon != null) {
      status = ribbon.text.trim();
    }

    final fotoUrl = '$baseUrl/foto_siswa/${npm.trim().toUpperCase()}.jpg';

    return StudentProfile(
      npm: npm.trim().toUpperCase(),
      nama: nama.isNotEmpty ? nama : 'Mahasiswa Amikom',
      noHp: noHp,
      email: email,
      fakultas: fakultas.isNotEmpty ? fakultas : 'Ilmu Komputer',
      prodi: prodi.isNotEmpty ? prodi : 'Sistem Informasi S1',
      angkatan: angkatan.isNotEmpty ? angkatan : '2023',
      dpa: dpa,
      fotoUrl: fotoUrl,
      ipk: ipk,
      totalSks: totalSks,
      sksSekarang: sksSekarang,
      status: status,
    );
  }
}
