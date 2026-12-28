import 'dart:io';

import 'package:c001apk_flutter/utils/download_util.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:xml/xml.dart';

void main() {
  test('Android only declares network access and legacy storage writes', () {
    const android = 'http://schemas.android.com/apk/res/android';
    final file = File('android/app/src/main/AndroidManifest.xml');
    final manifest = XmlDocument.parse(file.readAsStringSync());
    final permissions = manifest.findAllElements('uses-permission');
    expect(
      {
        for (final entry in permissions)
          entry.getAttribute('name', namespace: android):
              entry.getAttribute('maxSdkVersion', namespace: android),
      },
      {
        'android.permission.INTERNET': null,
        'android.permission.ACCESS_NETWORK_STATE': null,
        'android.permission.WRITE_EXTERNAL_STORAGE': '28',
      },
    );
  });

  test('only pre-Android 10 gallery writes request storage', () {
    for (final sdk in [24, 28]) {
      expect(DownloadUtils.imageSavePermission(androidSdk: sdk),
          Permission.storage);
    }
    for (final sdk in [29, 32, 33, 37]) {
      expect(DownloadUtils.imageSavePermission(androidSdk: sdk), isNull);
    }
  });

  test('iOS retains its photo library permission', () {
    expect(
        DownloadUtils.imageSavePermission(androidSdk: null), Permission.photos);
  });
}
