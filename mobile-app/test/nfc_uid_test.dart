import 'package:absenrfid_mobile/services/nfc_service.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Kunci RFID little-endian / reverse (8H10D & 6H8D)', () {
    test('853392AA → reverse AA923385 = 2861708165 (8H10D, 10 digit)', () {
      const tag = NfcTag(uidHex: '853392AA', byteLength: 4);
      expect(tag.key, '2861708165');
      expect(tag.decimal, '2861708165');
      expect(tag.formatLabel, '8H10D');
      expect(tag.isTenDigits, isTrue);
      expect(tag.decimalBigEndian, '2234749610');
      expect(tag.hexTampil, '85 33 92 AA');
      expect(tag.hexTerbalikTampil, 'AA 92 33 85');
    });

    test('UID 4 byte dengan byte belakang kecil dipadankan ke 10 digit', () {
      const tag = NfcTag(uidHex: '01020304', byteLength: 4);
      expect(tag.key, '0067305985');
      expect(tag.formatLabel, '8H10D');
      expect(tag.decimalBigEndian, '16909060');
    });

    test('UID 4 byte 04A1B2C3 → reverse C3B2A104 = 3283263748', () {
      expect(uidToDecimalReversed('04A1B2C3'), '3283263748');
      expect(uidToDecimal('04A1B2C3'), '77705923');
    });

    test('UID 3 byte A1B2C3 → reverse C3B2A1 = 12825249 (6H8D, 8 digit)', () {
      const tag = NfcTag(uidHex: 'A1B2C3', byteLength: 3);
      expect(tag.key, '12825249');
      expect(tag.formatLabel, '6H8D');
      expect(tag.isEightDigits, isTrue);
      expect(tag.decimalBigEndian, '10597059');
      expect(tag.hexTerbalikTampil, 'C3 B2 A1');
    });

    test('UID 3 byte dengan hasil pendek dipadankan ke 8 digit', () {
      const tag = NfcTag(uidHex: '010203', byteLength: 3);
      expect(tag.key, '00197121');
      expect(tag.formatLabel, '6H8D');
    });

    test('UID 7 byte tetap didukung dan dikonversi little-endian', () {
      const tag = NfcTag(uidHex: '04A1B2C3D4E5F6', byteLength: 7);
      expect(tag.key, '69495546249912580');
      expect(tag.formatLabel, '14H17D');
      expect(tag.decimalBigEndian, '1303689068602870');
    });

    test('tanpa pad (pad: false) untuk perbandingan', () {
      expect(uidToDecimalReversed('01020304', pad: false), '67305985');
    });

    test('validasi kunci 6–25 digit angka', () {
      expect(isValidRfidKey('12825249'), isTrue);
      expect(isValidRfidKey('2861708165'), isTrue);
      expect(isValidRfidKey('12345'), isFalse);
      expect(isValidRfidKey('12345678901234567890123456'), isFalse);
      expect(isValidRfidKey('12 34'), isFalse);
    });

    test('hex kosong ditolak', () {
      expect(() => uidToDecimal(''), throwsFormatException);
      expect(() => uidToDecimalReversed(''), throwsFormatException);
      const tag = NfcTag(uidHex: '', byteLength: 0);
      expect(() => tag.key, throwsFormatException);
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
