import 'dart:async';

import 'package:flutter/services.dart';

/// Hasil pembacaan UID kartu NFC.
///
/// [uidHex] adalah byte UID apa adanya dari kartu (big-endian / urutan baca
/// kartu). Konversi ke desimal memakai [uidToDecimal] agar sama persis dengan
/// firmware RC522: `uid = (uid << 8) | uidByte[i]`, lalu dicetak `%llu`.
class NfcTag {
  final String uidHex;
  final int byteLength;

  const NfcTag({required this.uidHex, required this.byteLength});

  String get decimal => uidToDecimal(uidHex);

  bool get isTenDigits => decimal.length == 10;

  String get hexTampil {
    final bersih = uidHex.toUpperCase();
    final buffer = StringBuffer();
    for (var i = 0; i < bersih.length; i += 2) {
      if (i > 0) buffer.write(' ');
      buffer.write(bersih.substring(i, i + 2));
    }
    return buffer.toString();
  }
}

/// Konversi UID hex big-endian ke angka desimal tanpa nol di depan.
///
/// Contoh: `853392AA` -> `2234749610` (sama dengan keluaran RC522 MFRC522).
String uidToDecimal(String hex) {
  final bersih = hex.replaceAll(RegExp(r'[^0-9A-Fa-f]'), '');
  if (bersih.isEmpty) {
    throw const FormatException('UID kartu kosong.');
  }
  return BigInt.parse(bersih, radix: 16).toString();
}

class NfcException implements Exception {
  final String code;
  final String message;

  const NfcException(this.code, this.message);

  @override
  String toString() => message;
}

class NfcService {
  static const MethodChannel _channel = MethodChannel('id.sekolah.absenrfid/nfc');

  /// Status NFC perangkat: `ok`, `disabled`, atau `unsupported`.
  Future<String> status() async {
    try {
      final s = await _channel.invokeMethod<String>('status');
      return s ?? 'unsupported';
    } on PlatformException {
      return 'unsupported';
    } on MissingPluginException {
      return 'unsupported';
    }
  }

  /// Mulai scan satu kartu. Future selesai saat kartu terbaca, dibatalkan,
  /// atau melewati [timeout].
  Future<NfcTag> scan({Duration timeout = const Duration(seconds: 30)}) {
    final completer = Completer<NfcTag>();
    Timer? timer;

    void selesai() {
      timer?.cancel();
    }

    timer = Timer(timeout, () async {
      if (completer.isCompleted) return;
      selesai();
      try {
        await _channel.invokeMethod('stopScan');
      } catch (_) {
        // abaikan
      }
      if (!completer.isCompleted) {
        completer.completeError(
          const NfcException(
            'TIMEOUT',
            'Waktu scan habis. Tekan Scan Kartu NFC lalu tempelkan kartu ke belakang HP.',
          ),
        );
      }
    });

    _channel.invokeMethod<Map<Object?, Object?>>('startScan').then((raw) {
      if (completer.isCompleted) return;
      selesai();
      final hex = (raw?['uidHex'] ?? '').toString();
      final len = (raw?['byteLength'] as num?)?.toInt() ?? 0;
      try {
        final tag = NfcTag(uidHex: hex, byteLength: len);
        // Validasi konversi lebih awal.
        tag.decimal;
        completer.complete(tag);
      } catch (_) {
        completer.completeError(
          const NfcException('READ_ERROR', 'UID kartu tidak bisa dibaca. Coba tempel ulang.'),
        );
      }
    }).catchError((Object e) {
      if (completer.isCompleted) return;
      selesai();
      completer.completeError(mapNfcError(e));
    });

    return completer.future;
  }

  Future<void> stop() async {
    try {
      await _channel.invokeMethod('stopScan');
    } catch (_) {
      // abaikan
    }
  }

  static NfcException mapNfcError(Object e) {
    if (e is NfcException) return e;
    if (e is PlatformException) {
      switch (e.code) {
        case 'UNSUPPORTED':
          return const NfcException('UNSUPPORTED', 'Perangkat ini tidak memiliki fitur NFC.');
        case 'NFC_OFF':
          return const NfcException(
            'NFC_OFF',
            'NFC sedang nonaktif. Aktifkan NFC di Pengaturan HP lalu coba lagi.',
          );
        case 'CANCELLED':
          return const NfcException('CANCELLED', 'Scan dibatalkan.');
        case 'READ_ERROR':
          return const NfcException('READ_ERROR', 'Kartu tidak terbaca. Tempel ulang kartu.');
      }
      return NfcException(
        e.code,
        'Gagal scan NFC: ${e.message ?? 'kesalahan tidak dikenal'}',
      );
    }
    return const NfcException('UNKNOWN', 'Gagal scan NFC. Coba lagi.');
  }
}
