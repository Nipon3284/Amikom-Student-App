import 'package:flutter_test/flutter_test.dart';
import 'package:amikom_student/core/utils/jadwal_parser.dart';

// Fixture HTML dummy (data fiktif, bukan data mahasiswa nyata).
const _jadwalHtml = '''
<table class="krsTable">
  <thead>
    <tr><th>No</th><th>Kode</th><th>Mata Kuliah</th><th>Dosen</th><th>SKS</th>
        <th>B</th><th>Tipe</th><th>Hari</th><th>Ruang</th><th>Jam</th></tr>
  </thead>
  <tbody>
    <tr>
      <td>1</td><td>IF1101</td>
      <td>Pemrograman Web<br>Kelas A</td>
      <td>Dra. Dewi</td><td>3</td><td>B</td>
      <td>Teori</td><td>Senin</td><td>G1 - R.2.1</td><td>08.00-09.40</td>
    </tr>
    <tr>
      <td>Praktek</td><td>Senin</td><td>G1 - Lab.2</td><td>10.00-11.40</td>
    </tr>
    <tr>
      <td>2</td><td>IF2202</td>
      <td>Basis Data<br>Kelas B</td>
      <td>Budi S.</td><td>4</td><td>U</td>
      <td>Teori</td><td>Rabu</td><td>G2 - R.1.0</td><td>12.30-14.10</td>
    </tr>
  </tbody>
</table>
''';

void main() {
  test('parse baris utama + baris praktikum inheriting data MK', () {
    final items = JadwalParser.parse(_jadwalHtml);
    expect(items.length, 3);

    // Baris utama 1
    expect(items[0].kodeMk, 'IF1101');
    expect(items[0].namaMk, 'Pemrograman Web');
    expect(items[0].kelas, 'Kelas A');
    expect(items[0].dosen, 'Dra. Dewi');
    expect(items[0].sks, 3);
    expect(items[0].statusBu, 'B');
    expect(items[0].tipe, 'Teori');
    expect(items[0].hari, 'Senin');
    expect(items[0].ruang, 'G1 - R.2.1');
    expect(items[0].jam, '08.00-09.40');

    // Baris praktikum mewarisi kode/nama MK dari baris utama
    expect(items[1].kodeMk, 'IF1101');
    expect(items[1].namaMk, 'Pemrograman Web');
    expect(items[1].tipe, 'Praktek');
    expect(items[1].ruang, 'G1 - Lab.2');
    expect(items[1].jam, '10.00-11.40');

    // Baris utama 2
    expect(items[2].kodeMk, 'IF2202');
    expect(items[2].namaMk, 'Basis Data');
    expect(items[2].statusBu, 'U');
  });

  test('html kosong menghasilkan daftar kosong', () {
    expect(JadwalParser.parse('<div>tanpa tabel</div>'), isEmpty);
  });
}
