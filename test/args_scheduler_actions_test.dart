import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';
import 'package:oasx/service/theme_service.dart';
import 'package:oasx/views/args/args_view.dart';
import 'package:oasx/views/nav/view_nav.dart';

class _FakeNavCtrl extends NavCtrl {
  @override
  // ignore: must_call_super
  Future<void> onInit() async {}

  @override
  // ignore: must_call_super
  Future<void> onReady() async {}
}

/// 直接喂入分组数据,跳过真实的 /args 请求
class _FakeArgsController extends ArgsController {
  final calls = <String>[];
  List<String> fakeGroups = [ArgsController.schedulerGroup];

  @override
  Future<void> loadGroups({String config = "", String task = ""}) async {
    groupsData.value = {
      for (final g in fakeGroups)
        g: GroupsModel(groupName: g, members: <ArgumentModel>[])
    };
    groupsName.value = fakeGroups;
  }

  @override
  Future<bool> updateScriptTask(String config, String task, bool enable) async {
    calls.add('enable:$config/$task=$enable');
    return true;
  }

  @override
  Future<bool> updateScriptTaskNextRun(
      String config, String task, String nextRun) async {
    calls.add('nextRun:$config/$task');
    return true;
  }

  @override
  Future<bool> syncScriptTaskNextRun(String config, String task) async {
    calls.add('sync:$config/$task');
    return true;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late _FakeArgsController args;
  late Directory dir;

  setUp(() async {
    dir = Directory.systemTemp.createTempSync('oasx_args_actions');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('plugins.flutter.io/path_provider'),
      (call) async => dir.path,
    );
    await GetStorage.init();

    Get.put<ThemeService>(ThemeService());
    Get.put<NavCtrl>(_FakeNavCtrl());
    args =
        Get.put<ArgsController>(_FakeArgsController()) as _FakeArgsController;
  });

  tearDown(() {
    Get.reset();
    // GetStorage 仍持有文件句柄,Windows 下删不掉也无所谓
    try {
      dir.deleteSync(recursive: true);
    } on FileSystemException {
      // ignore
    }
  });

  Future<void> pumpArgs(WidgetTester tester) async {
    await args.loadGroups();
    await tester.pumpWidget(const GetMaterialApp(
      home: Scaffold(body: Args(scriptName: 'oas1', taskName: 'Exploration')),
    ));
    await tester.pumpAndSettle();
  }

  Future<void> tapAction(WidgetTester tester, IconData icon) async {
    await tester.tap(find.byIcon(icon));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
  }

  testWidgets('详情页 scheduler 分组显示立即运行/稍后运行按钮', (tester) async {
    await pumpArgs(tester);

    expect(find.byTooltip('Run now'), findsOneWidget);
    expect(find.byTooltip('Run later'), findsOneWidget);
  });

  testWidgets('点击立即运行会启用任务并提前下次运行时间', (tester) async {
    await pumpArgs(tester);
    await tapAction(tester, Icons.flash_on);

    expect(args.calls,
        ['enable:oas1/Exploration=true', 'nextRun:oas1/Exploration']);
  });

  testWidgets('点击稍后运行会启用任务并重新同步时间', (tester) async {
    await pumpArgs(tester);
    await tapAction(tester, Icons.access_time);

    expect(
        args.calls, ['enable:oas1/Exploration=true', 'sync:oas1/Exploration']);
  });

  testWidgets('非 scheduler 分组不显示这两个按钮', (tester) async {
    args.fakeGroups = ['general_battle_config'];
    await pumpArgs(tester);

    expect(find.byTooltip('Run now'), findsNothing);
    expect(find.byTooltip('Run later'), findsNothing);
    // 复制按钮仍然在每个分组上
    expect(find.byTooltip('Copy to...'), findsOneWidget);
  });

  testWidgets('多个分组时只有 scheduler 分组带调度按钮', (tester) async {
    args.fakeGroups = [ArgsController.schedulerGroup, 'general_battle_config'];
    await pumpArgs(tester);

    expect(find.byTooltip('Run now'), findsOneWidget);
    expect(find.byTooltip('Copy to...'), findsNWidgets(2));
  });
}
