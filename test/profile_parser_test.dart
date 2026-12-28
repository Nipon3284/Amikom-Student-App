import 'package:flutter_test/flutter_test.dart';
import 'package:amikom_student/core/utils/profile_parser.dart';

// Fixture HTML dummy (data fiktif).
const _profileHtml = '''
<div class="form-horizontal">
  <div class="form-group">
    <label class="col-sm-4">Nama</label>
    <label class="col-sm-8">: Mahasiswa Contoh</label>
  </div>
  <div class="form-group">
    <label class="col-sm-4">No Hp</label>
    <label class="col-sm-8">: 081234567890</label>
  </div>
  <div class="form-group">
    <label class="col-sm-4">Email</label>
    <label class="col-sm-8">: contoh@student.amikompurwokerto.ac.id</label>
  </div>
  <div class="form-group">
    <label class="col-sm-4">Fakultas</label>
    <label class="col-sm-8">: Ilmu Komputer</label>
  </div>
  <div class="form-group">
    <label class="col-sm-4">Prodi</label>
    <label class="col-sm-8">: Sistem Informasi</label>
  </div>
  <div class="form-group">
    <label class="col-sm-4">Angkatan</label>
    <label class="col-sm-8">: 2024</label>
  </div>
  <div class="form-group">
    <label class="col-sm-4">Pembimbing</label>
    <label class="col-sm-8">: Dr. Pembimbing Contoh</label>
  </div>
</div>

<div class="tile-box">
  <div class="tile-header">Total SKS</div>
  <div class="tile-content-wrapper">120</div>
</div>
<div class="tile-box">
  <div class="tile-header">IPK</div>
  <div class="tile-content-wrapper">3.75</div>
</div>
<div class="tile-box">
  <div class="tile-header">SKS sekarang</div>
  <div class="tile-content-wrapper">21</div>
</div>

<div class="ribbon"><span class="bg-primary">Aktif</span></div>
''';

void main() {
  test('mengekstrak profil dari form + tile + ribbon', () {
    final p = ProfileParser.parse(_profileHtml, npm: '123456');

    expect(p.npm, '123456');
    expect(p.nama, 'Mahasiswa Contoh');
    expect(p.noHp, '081234567890');
    expect(p.email, 'contoh@student.amikompurwokerto.ac.id');
    expect(p.fakultas, 'Ilmu Komputer');
    expect(p.prodi, 'Sistem Informasi');
    expect(p.angkatan, '2024');
    expect(p.dpa, 'Dr. Pembimbing Contoh');
    expect(p.status, 'Aktif');

    expect(p.totalSks, 120);
    expect(p.ipk, closeTo(3.75, 0.0001));
    expect(p.sksSekarang, 21);

    expect(p.fotoUrl,
        'https://student.amikompurwokerto.ac.id/foto_siswa/123456.jpg');
  });

  test('memakai fallback bila data kosong', () {
    final p = ProfileParser.parse('<div></div>', npm: '999');
    expect(p.nama, 'Mahasiswa Amikom');
    expect(p.prodi, 'Sistem Informasi S1');
    expect(p.angkatan, '2023');
    expect(p.ipk, 0.0);
    expect(p.status, 'Aktif');
  });
}
