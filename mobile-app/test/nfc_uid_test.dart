import 'package:absenrfid_mobile/services/nfc_service.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Konversi UID NFC ke desimal (format RC522)', () {
    test('853392AA menjadi 2234749610 (10 digit, cocok dengan data contoh)', () {
      const tag = NfcTag(uidHex: '853392AA', byteLength: 4);
      expect(tag.decimal, '2234749610');
      expect(tag.isTenDigits, isTrue);
      expect(tag.hexTampil, '85 33 92 AA');
    });

    test('8532A6AA menjadi 2234689194 (big-endian)', () {
      expect(uidToDecimal('8532A6AA'), '2234689194');
    });

    test('byte pertama paling signifikan', () {
      expect(uidToDecimal('01000000'), '16777216');
      expect(uidToDecimal('00000001'), '1');
      expect(uidToDecimal('FFFFFFFF'), '4294967295');
    });

    test('tanpa nol di depan, sama seperti firmware %llu', () {
      expect(uidToDecimal('04A1B2C3'), '77705923');
      const tag = NfcTag(uidHex: '04A1B2C3', byteLength: 4);
      expect(tag.decimal, '77705923');
      expect(tag.isTenDigits, isFalse);
    });

    test('UID 7 byte dikonversi sebagai unsigned big-endian', () {
      const tag = NfcTag(uidHex: '04A1B2C3D4E5F6', byteLength: 7);
      expect(tag.decimal, '1303689068602870');
      expect(tag.isTenDigits, isFalse);
    });

    test('hex kosong ditolak', () {
      expect(() => uidToDecimal(''), throwsFormatException);
      const tag = NfcTag(uidHex: '', byteLength: 0);
      expect(() => tag.decimal, throwsFormatException);
    });

    test('error platform dipetakan ke pesan Indonesia', () {
      expect(
        NfcService.mapNfcError(PlatformException(code: 'NFC_OFF')).message,
        contains('nonaktif'),
      );
      expect(
        NfcService.mapNfcError(PlatformException(code: 'UNSUPPORTED')).message,
        contains('tidak memiliki fitur NFC'),
      );
      expect(
        NfcService.mapNfcError(PlatformException(code: 'CANCELLED')).message,
        'Scan dibatalkan.',
      );
    });
  });
}
