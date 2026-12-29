import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart' show debugPrint;

/// Hasil verifikasi integritas APK.
enum ApkIntegrity {
  /// Hash cocok dengan hash yang diumumkan di release notes.
  ok,

  /// Hash tidak cocok — potensi tamper atau rilis yang hash-nya belum dipublikasi.
  mismatch,

  /// Release notes tidak memuat SHA-256 — tidak bisa diverifikasi
  /// (relatif aman, diunduh via HTTPS; keputusan ada di UI).
  notPublished,
}

/// Verifikasi integritas APK terunduh terhadap SHA-256 yang dipublikasikan
/// oleh release workflow di release notes GitHub (lihat BLUEPRINT.md 15.2).
class ApkIntegrityVerifier {
  const ApkIntegrityVerifier._();

  /// Hitung SHA-256 [file] lalu bandingkan dengan hash di [releaseNotes].
  static Future<ApkIntegrity> verify({
    required File file,
    required String releaseNotes,
  }) async {
    final expected = extractExpectedHash(releaseNotes);
    if (expected == null) return ApkIntegrity.notPublished;

    final actual = await _sha256OfFile(file);
    debugPrint('[ApkIntegrity] expected=$expected actual=$actual');
    return actual == expected ? ApkIntegrity.ok : ApkIntegrity.mismatch;
  }

  /// Ambil hash SHA-256 (64 karakter hex) pertama dari [releaseNotes] dengan
  /// format `SHA-256: <hash>` seperti yang ditulis release workflow.
  static String? extractExpectedHash(String releaseNotes) {
    final m = RegExp(
      r'SHA-?256\s*:\s*`?([0-9a-fA-F]{64})`?',
      caseSensitive: false,
    ).firstMatch(releaseNotes);
    return m?.group(1)?.toLowerCase();
  }

  static Future<String> _sha256OfFile(File file) async {
    // APK bisa 50+ MB; baca per chunk agar tidak menghabiskan memori.
    final bytes = <int>[];
    final raf = await file.open(mode: FileMode.read);
    try {
      while (true) {
        final chunk = await raf.read(64 * 1024);
        if (chunk.isEmpty) break;
        bytes.addAll(chunk);
      }
    } finally {
      await raf.close();
    }
    return sha256.convert(bytes).toString();
  }
}
