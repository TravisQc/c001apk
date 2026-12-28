import '../../../../components/expressive_loading_indicator.dart';
import '../../../../components/expressive_refresh_indicator.dart';
import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart' hide Response;

import '../../../../components/cards/app_update_card.dart';
import '../../../../logic/network/network_repo.dart';
import '../../../../logic/network/api_failure.dart';
import '../../../../logic/model/check_update/check_update.dart';
import '../../../../logic/model/check_update/datum.dart';
import '../../../../logic/state/loading_state.dart';
import '../../../../pages/home/app/app_list_controller.dart';
import '../../../../utils/extensions.dart';
import '../../../../utils/token_util.dart';

class AppUpdatePage extends StatefulWidget {
  const AppUpdatePage({super.key});

  @override
  State<AppUpdatePage> createState() => _AppUpdatePageState();
}

class _AppUpdatePageState extends State<AppUpdatePage> {
  late List<String> _packageNames;
  late List<String> _versionNames;
  late List<String> _versionCodes;
  String? _pkgs;

  final AppListController _appListController = Get.find<AppListController>();
  LoadingState? _loadingState;
  int? _length;

  @override
  void initState() {
    super.initState();

    _packageNames =
        _appListController.state?.map((info) => info.packageName).toList() ??
            [];
    _versionNames =
        _appListController.state?.map((info) => info.versionName).toList() ??
            [];
    _versionCodes =
        _appListController.state?.map((info) => info.versionCode).toList() ??
            [];
  }

  void _confirmUpdateCheck() {
    final versions = _versionCodes.map((version) => '0,$version,0');
    final packages = Map<String, String>.fromIterables(_packageNames, versions);
    _pkgs = TokenUtils.getBase64(jsonEncode(packages));
    setState(() => _loadingState = LoadingState.loading());
    _getData();
  }

  Future<void> _getData() async {
    final packages = _pkgs;
    if (packages == null) return;
    try {
      Response response = await NetworkRepo.getAppsUpdate(packages);
      if (!mounted) return;
      if (response.statusCode == HttpStatus.ok) {
        CheckUpdate responseData = CheckUpdate.fromJson(response.data);
        if (!responseData.message.isNullOrEmpty) {
          setState(
              () => _loadingState = LoadingState.error(responseData.message!));
        } else {
          if (!responseData.data.isNullOrEmpty) {
            setState(() {
              _length = responseData.data!.length;
              _loadingState = LoadingState.success(responseData.data);
            });
          } else {
            setState(() => _loadingState = LoadingState.empty());
          }
        }
      } else {
        setState(() => _loadingState =
            LoadingState.error(ApiFailure.http(response.statusCode).message));
      }
    } catch (e) {
      if (!mounted) return;
      setState(() =>
          _loadingState = LoadingState.error(ApiFailure.fromError(e).message));
    }
  }

  Widget _buildBody() {
    switch (_loadingState) {
      case null:
        return SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('检查更新会将列表中 ${_packageNames.length} 个应用的包名和版本号发送给酷安。',
                  textAlign: TextAlign.center),
              const SizedBox(height: 16),
              FilledButton.icon(
                icon: const Icon(Icons.update),
                label: const Text('确认检查更新'),
                onPressed: _confirmUpdateCheck,
              ),
            ],
          ),
        );
      case Empty():
        return GestureDetector(
          onTap: () {
            setState(() => _loadingState = LoadingState.loading());
            _getData();
          },
          child: const Padding(
            padding: EdgeInsets.all(10.0),
            child: Text('暂无内容'),
          ),
        );
      case Error():
        return GestureDetector(
          onTap: () {
            setState(() => _loadingState = LoadingState.loading());
            _getData();
          },
          child: Padding(
            padding: const EdgeInsets.all(10.0),
            child: Text((_loadingState as Error).errMsg),
          ),
        );
      case Success():
        List<Datum> dataList =
            (_loadingState as Success).response as List<Datum>;
        return ListView.separated(
          physics: const AlwaysScrollableScrollPhysics(
            parent: BouncingScrollPhysics(),
          ),
          padding: EdgeInsets.only(
              left: 10,
              top: 10,
              right: 10,
              bottom: 10 + MediaQuery.of(context).padding.bottom),
          itemCount: dataList.length,
          itemBuilder: (_, index) {
            int pos = _packageNames.indexOf(dataList[index].packageName ?? '');
            return AppUpdateCard(
              data: dataList[index],
              versionName: pos < 0 ? null : _versionNames[pos],
              versionCode: pos < 0 ? null : _versionCodes[pos],
            );
          },
          separatorBuilder: (_, index) => const SizedBox(height: 10),
        );
    }
    return const ExpressiveLoadingIndicator();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('更新${_length != null ? '：$_length' : ''}'),
        bottom: const PreferredSize(
          preferredSize: Size.zero,
          child: Divider(height: 1),
        ),
      ),
      body: _loadingState is Success
          ? ExpressiveRefreshIndicator(
              onRefresh: () async {
                await _getData();
              },
              child: _buildBody(),
            )
          : Center(child: _buildBody()),
    );
  }
}
