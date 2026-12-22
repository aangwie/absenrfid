import 'dart:async';

import 'package:flutter/services.dart';

/// Hasil pembacaan UID kartu NFC.
///
/// [uidHex] adalah byte UID apa adanya dari kartu (urutan baca kartu /
/// big-endian). Kunci utama RFID ([key]) memakai urutan **reverse /
/// little-endian** sehingga cocok dengan mode baca 8H10D (UID 4 byte → 10
/// digit) dan 6H8D (UID 3 byte → 8 digit). [decimalBigEndian] tetap tersedia
/// untuk kompatibilitas dengan data lama hasil reader RC522.
class NfcTag {
  final String uidHex;
  final int byteLength;

  const NfcTag({required this.uidHex, required this.byteLength});

  String get _bersih => uidHex.replaceAll(RegExp(r'[^0-9A-Fa-f]'), '').toUpperCase();

  /// Byte UID dalam urutan terbalik (little-endian), tanpa spasi.
  String get reversedHex {
    final bersih = _bersih;
    if (bersih.isEmpty || bersih.length.isOdd) {
      throw const FormatException('UID kartu kosong.');
    }
    final bytes = <String>[];
    for (var i = 0; i < bersih.length; i += 2) {
      bytes.add(bersih.substring(i, i + 2));
    }
    return bytes.reversed.join();
  }

  /// Kunci utama RFID: desimal little-endian, dipadankan ke panjang
  /// 10 digit untuk kartu 4 byte (8H10D) dan 8 digit untuk kartu 3 byte
  /// (6H8D). Kartu dengan UID lebih panjang (mis. 7 byte) juga didukung.
  String get key => uidToDecimalReversed(uidHex, byteLength: byteLength);

  /// Alias [key] agar pemanggil lama tetap membaca kunci utama little-endian.
  String get decimal => key;

  /// Desimal big-endian (format lama RC522), tanpa nol di depan.
  String get decimalBigEndian => uidToDecimal(uidHex);

  /// Label format kartu, mis. `8H10D`, `6H8D`, atau `14H17D`.
  String get formatLabel => '${_bersih.length}H${key.length}D';

  bool get isTenDigits => key.length == 10;
  bool get isEightDigits => key.length == 8;
  bool get isSupported => byteLength >= 1 && byteLength <= 10;

  String get hexTampil => _formatHex(_bersih);

  String get hexTerbalikTampil => _formatHex(reversedHex);

  static String _formatHex(String bersih) {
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

/// Konversi UID hex ke desimal **little-endian** (byte dibalik).
///
/// Contoh: `853392AA` -> `AA923385` -> `2861708165` (8H10D).
/// UID 3 byte `A1B2C3` -> `C3B2A1` -> `12825249` (6H8D, 8 digit).
/// Hasil dipadankan dengan nol di depan sesuai panjang maksimum desimal
/// kartu (10 digit untuk 4 byte, 8 digit untuk 3 byte, 17 digit untuk 7 byte)
/// agar kunci konsisten.
String uidToDecimalReversed(String hex, {int? byteLength, bool pad = true}) {
  final bersih = hex.replaceAll(RegExp(r'[^0-9A-Fa-f]'), '');
  if (bersih.isEmpty || bersih.length.isOdd) {
    throw const FormatException('UID kartu kosong.');
  }
  final bytes = <String>[];
  for (var i = 0; i < bersih.length; i += 2) {
    bytes.add(bersih.substring(i, i + 2));
  }
  final reversed = bytes.reversed.join();
  final dec = BigInt.parse(reversed, radix: 16).toString();
  final len = byteLength ?? (bersih.length ~/ 2);
  final maxDigits = _maxDigitsForBytes(len);
  if (pad && maxDigits > dec.length) {
    return dec.padLeft(maxDigits, '0');
  }
  return dec;
}

int _maxDigitsForBytes(int bytes) {
  if (bytes <= 0) return 0;
  // ceil(hexLength * log10(16)); 8 hex -> 10 digit, 6 hex -> 8 digit.
  return ((bytes * 2) * 1.2041199826559248).ceil();
}

/// Validasi kunci RFID hasil scan: 6–25 digit angka (mendukung 6H8D, 8H10D,
/// dan UID kartu yang lebih panjang).
bool isValidRfidKey(String value) {
  final t = value.replaceAll(RegExp(r'[^0-9]'), '');
  return t == value.trim() && t.length >= 6 && t.length <= 25;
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
        if (tag.key.isEmpty) {
          throw const FormatException('UID kartu kosong.');
        }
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
