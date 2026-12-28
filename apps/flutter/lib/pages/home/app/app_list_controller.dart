import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../../../logic/model/app_info/app_info.dart';

class AppListController extends GetxController with StateMixin<List<AppInfo>> {
  static const platform = MethodChannel('samples.flutter.dev/channel');

  Future<void> onReload([bool isRefresh = false]) async {
    if (isClosed) return;
    if (!isRefresh) {
      change(null, status: RxStatus.loading());
    }
    try {
      List<dynamic> installedApps =
          await platform.invokeMethod('getInstalledApps');
      if (isClosed) return;
      List<AppInfo> parseList = AppInfo.parseList(installedApps);
      if (parseList.isNotEmpty) {
        change(parseList, status: RxStatus.success());
      } else {
        change(null, status: RxStatus.empty());
      }
    } on PlatformException catch (e) {
      if (isClosed) return;
      change(null, status: RxStatus.error(e.message));
      return;
    }
  }
}
