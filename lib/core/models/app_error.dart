/// Kategori error aplikasi agar UI dan log bisa membedakan penyebabnya
/// (sebelumnya banyak kegagalan ditelan oleh `catch (_) {}`).
enum AppErrorType {
  network,
  sessionExpired,
  parsingFailed,
  emptyData,
  portalMaintenance,
  unknown,
}

/// Error terstruktur pengganti `throw e` / `catch (_)` mentah.
class AppError implements Exception {
  final AppErrorType type;
  final String message;
  final Object? cause;
  final StackTrace? stackTrace;

  AppError(
    this.type,
    this.message, {
    this.cause,
    StackTrace? stackTrace,
  }) : stackTrace = stackTrace ?? StackTrace.current;

  /// Membuat [AppError] dari error Dart apa pun.
  static AppError from(Object e) {
    if (e is AppError) return e;
    final msg = e.toString();
    final lower = msg.toLowerCase();

    if (lower.contains('socket') ||
        lower.contains('connection') ||
        lower.contains('timeout') ||
        lower.contains('dioexception') ||
        lower.contains('handshake') ||
        lower.contains('unreachable') ||
        lower.contains('eof occurred')) {
      return AppError(AppErrorType.network, msg, cause: e);
    }
    return AppError(AppErrorType.unknown, msg, cause: e);
  }

  /// Pesan ramah pengguna untuk tiap tipe error.
  String get userMessage {
    switch (type) {
      case AppErrorType.network:
        return 'Gagal terhubung ke server Amikom. Periksa koneksi internet Anda.';
      case AppErrorType.sessionExpired:
        return 'Sesi portal berakhir. Silakan login kembali.';
      case AppErrorType.parsingFailed:
        return 'Gagal membaca data dari portal. Silakan refresh.';
      case AppErrorType.emptyData:
        return 'Tidak ada data untuk periode ini.';
      case AppErrorType.portalMaintenance:
        return 'Portal sedang tidak dapat diakses.';
      case AppErrorType.unknown:
        return message.isNotEmpty ? message : 'Terjadi kesalahan tak terduga.';
    }
  }

  @override
  String toString() => 'AppError(${type.name}): $message';
}

/// Hasil operasi yang bisa sukses atau gagal, agar alur error eksplisit.
sealed class AppResult<T> {
  const AppResult();

  T? get valueOrNull => switch (this) {
        Success<T>(:final value) => value,
        Failure<T>() => null,
      };

  AppError? get errorOrNull => switch (this) {
        Success<T>() => null,
        Failure<T>(:final error) => error,
      };

  R fold<R>({
    required R Function(T value) onSuccess,
    required R Function(AppError error) onFailure,
  }) =>
      switch (this) {
        Success<T>(:final value) => onSuccess(value),
        Failure<T>(:final error) => onFailure(error),
      };
}

class Success<T> extends AppResult<T> {
  final T value;
  const Success(this.value);
}

class Failure<T> extends AppResult<T> {
  final AppError error;
  const Failure(this.error);
}
