import 'dart:io';
import 'dart:typed_data';

import 'package:device_info_plus/device_info_plus.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:saver_gallery/saver_gallery.dart';

/// From Pilipala
class DownloadUtils {
  // MediaStore accepts new images without library access from Android 10.
  static Permission? imageSavePermission({required int? androidSdk}) {
    if (androidSdk == null) return Permission.photos;
    return androidSdk < 29 ? Permission.storage : null;
  }

  static Future<bool> _requestPermission(Permission permission) async {
    final status = await permission.request();
    if (status.isGranted || status.isLimited) return true;
    final label = permission == Permission.storage ? '存储' : '相册';
    if (!status.isPermanentlyDenied) {
      SmartDialog.showToast('未获得$label权限，未保存图片');
      return false;
    }
    SmartDialog.show(
      useSystem: true,
      animationType: SmartAnimationType.centerFade_otherSlide,
      builder: (context) => AlertDialog(
        title: const Text('无法保存图片'),
        content: Text('保存图片需要$label权限，可在系统设置中开启。'),
        actions: [
          TextButton(
            onPressed: () => SmartDialog.dismiss(),
            child: const Text('取消'),
          ),
          TextButton(
            onPressed: () {
              SmartDialog.dismiss();
              openAppSettings();
            },
            child: const Text('打开设置'),
          ),
        ],
      ),
    );
    return false;
  }

  static Future<void> downloadImg(List<String> urlList) async {
    if (Platform.isWindows || Platform.isLinux) {
      SmartDialog.showToast('当前平台暂不支持直接保存图片，请在浏览器中保存');
      return;
    }
    try {
      final permission = imageSavePermission(
        androidSdk: Platform.isAndroid
            ? (await DeviceInfoPlugin().androidInfo).version.sdkInt
            : null,
      );
      if (permission != null && !await _requestPermission(permission)) return;
      SmartDialog.showLoading(msg: '保存中');
      Dio dio = Dio();
      for (int index = 0; index < urlList.length; index++) {
        final Response response = await dio.get(urlList[index],
            options: Options(responseType: ResponseType.bytes));
        final String picName = urlList[index].split('/').last;
        final SaveResult result = await SaverGallery.saveImage(
          Uint8List.fromList(response.data),
          name: picName,
          androidRelativePath: "Pictures/c001apk",
          // Avoid querying other apps' images for duplicates on modern Android.
          androidExistNotSave: permission == Permission.storage,
        );
        if (result.errorMessage != null) {
          SmartDialog.dismiss();
          SmartDialog.showToast('第 ${index + 1} 张图片保存失败');
        }
        if (index == urlList.length - 1) {
          SmartDialog.dismiss();
          if (result.isSuccess) {
            SmartDialog.showToast('已保存');
          }
        }
      }
    } catch (err) {
      SmartDialog.dismiss();
      SmartDialog.showToast('图片保存失败，请检查网络或可用空间');
    }
  }
}
