import 'package:absenrfid_mobile/core/app_info.dart';
import 'package:absenrfid_mobile/services/update_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Pembaruan aplikasi Android', () {
    test('server default memakai domain sekolah', () {
      expect(AppVersion.defaultServer, 'https://absen.smpn6sudimoro-pct.sch.id');
      expect(AppVersion.label, 'V.26.12.2');
      expect(AppVersion.name, '26.12.2');
      expect(AppVersion.build, 261202);
    });

    test('parse versi dari tag rilis', () {
      expect(parseVersion('26.12.1'), [26, 12, 1]);
      expect(parseVersion('V.26.12.1'), [26, 12, 1]);
      expect(parseVersion('mobile-v26.12.2'), [26, 12, 2]);
    });

    test('bandingkan versi dengan benar', () {
      expect(isNewerVersion('26.12.1', '26.12.0'), isTrue);
      expect(isNewerVersion('26.12.1', '26.12.1'), isFalse);
      expect(isNewerVersion('26.13.0', '26.12.9'), isTrue);
      expect(isNewerVersion('26.12.2', '26.12.1'), isTrue);
      expect(isNewerVersion('1.0.0', '26.12.1'), isFalse);
      expect(isNewerVersion('26.12', '26.12.0'), isFalse);
    });

    test('pilih APK sesuai ABI perangkat', () {
      expect(assetNameForAbi('arm64-v8a'), 'absenrfid-v8.apk');
      expect(assetNameForAbi('aarch64'), 'absenrfid-v8.apk');
      expect(assetNameForAbi('armeabi-v7a'), 'absenrfid-v7.apk');
      expect(assetNameForAbi('armv7l'), 'absenrfid-v7.apk');
      expect(assetNameForAbi('x86_64'), 'absenrfid-x64.apk');
      expect(assetNameForAbi('mips64'), isNull);
    });
  });
}
