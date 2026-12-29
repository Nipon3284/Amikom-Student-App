import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:amikom_student/core/utils/apk_integrity_verifier.dart';

void main() {
  late Directory tempDir;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('apk_integrity_test');
  });

  tearDown(() async {
    if (await tempDir.exists()) {
      await tempDir.delete(recursive: true);
    }
  });

  group('extractExpectedHash', () {
    test('mengambil hash dari format release workflow', () {
      const notes = '''
## What's new
- Perbaikan bug

## Verifikasi integritas APK

Berkas: `amikom-student-v1.2.0.apk`
SHA-256: `b94d27b9934d3e08a52e52d7da7dabfac484efe37a5380ee9088f7ace2efcde9`
''';
      expect(
          ApkIntegrityVerifier.extractExpectedHash(notes),
          'b94d27b9934d3e08a52e52d7da7dabfac484efe37a5380ee9088f7ace2efcde9');
    });

    test('hanya menerima hash 64 karakter hex', () {
      expect(ApkIntegrityVerifier.extractExpectedHash('SHA-256: abc123'),
          isNull);
      // 64 karakter tapi bukan hex (mengandung 'g')
      final notHex = 'g' * 64;
      expect(ApkIntegrityVerifier.extractExpectedHash('SHA-256: `$notHex`'),
          isNull);
    });

    test('release notes tanpa hash -> null', () {
      expect(ApkIntegrityVerifier.extractExpectedHash('## Changelog'), isNull);
      expect(ApkIntegrityVerifier.extractExpectedHash(''), isNull);
    });
  });

  group('verify', () {
    Future<String> writeTestFile(String content) async {
      final f = File('${tempDir.path}/test.apk');
      await f.writeAsString(content);
      return f.path;
    }

    test('hash cocok -> ok', () async {
      // SHA-256('hello world') - nilai publik yang diketahui
      const file = 'hello world';
      final path = await writeTestFile(file);
      const notes =
          'SHA-256: `b94d27b9934d3e08a52e52d7da7dabfac484efe37a5380ee9088f7ace2efcde9`';
      final result = await ApkIntegrityVerifier.verify(
        file: File(path),
        releaseNotes: notes,
      );
      expect(result, ApkIntegrity.ok);
    });

    test('hash tidak cocok -> mismatch', () async {
      final path = await writeTestFile('hello world');
      const notes =
          'SHA-256: `0000000000000000000000000000000000000000000000000000000000000000`';
      final result = await ApkIntegrityVerifier.verify(
        file: File(path),
        releaseNotes: notes,
      );
      expect(result, ApkIntegrity.mismatch);
    });

    test('tanpa hash dipublikasi -> notPublished', () async {
      final path = await writeTestFile('hello world');
      final result = await ApkIntegrityVerifier.verify(
        file: File(path),
        releaseNotes: '## Changelog tanpa hash',
      );
      expect(result, ApkIntegrity.notPublished);
    });
  });
}
