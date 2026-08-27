import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';
import 'package:oasx/service/theme_service.dart';
import 'package:oasx/views/args/args_view.dart';
import 'package:oasx/views/layout/widgets/tree_node.dart';
import 'package:oasx/views/nav/view_nav.dart';

class _FakeNavCtrl extends NavCtrl {
  @override
  // ignore: must_call_super
  Future<void> onInit() async {}

  @override
  // ignore: must_call_super
  Future<void> onReady() async {}
}

class _FakeArgsController extends ArgsController {
  final calls = <String>[];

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
    dir = Directory.systemTemp.createTempSync('oasx_tree_menu');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('plugins.flutter.io/path_provider'),
      (call) async => dir.path,
    );
    await GetStorage.init();

    Get.put<ThemeService>(ThemeService());
    final nav = Get.put<NavCtrl>(_FakeNavCtrl()) as _FakeNavCtrl;
    nav.selectedScript.value = 'oas1';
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

  Future<void> openMenu(WidgetTester tester) async {
    await tester.pumpWidget(const GetMaterialApp(
      home: Scaffold(
        body: TreeNode1(title: 'Exploration', onTap: null, children: []),
      ),
    ));
    await tester.pump();

    // 模拟鼠标右键
    final gesture = await tester.startGesture(
        tester.getCenter(find.text('Exploration')),
        buttons: kSecondaryMouseButton);
    await gesture.up();
    await tester.pumpAndSettle();
  }

  /// 等待菜单项的 onTap 回调,PopupMenuItem 是在菜单关闭动画后才执行的
  Future<void> tapMenuItem(WidgetTester tester, String label) async {
    await tester.tap(find.text(label));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
  }

  testWidgets('右键任务节点弹出四个菜单项', (tester) async {
    await openMenu(tester);

    expect(find.text('Run now'), findsOneWidget);
    expect(find.text('Run later'), findsOneWidget);
    expect(find.text('Close task'), findsOneWidget);
    expect(find.text('Copy to...'), findsOneWidget);
  });

  testWidgets('点击立即运行会启用任务并提前下次运行时间', (tester) async {
    await openMenu(tester);
    await tapMenuItem(tester, 'Run now');

    expect(args.calls,
        ['enable:oas1/Exploration=true', 'nextRun:oas1/Exploration']);
  });

  testWidgets('点击稍后运行会启用任务并重新同步时间', (tester) async {
    await openMenu(tester);
    await tapMenuItem(tester, 'Run later');

    expect(
        args.calls, ['enable:oas1/Exploration=true', 'sync:oas1/Exploration']);
  });

  testWidgets('点击关闭任务会把 enable 置为 false', (tester) async {
    await openMenu(tester);
    await tapMenuItem(tester, 'Close task');

    expect(args.calls, ['enable:oas1/Exploration=false']);
  });

  testWidgets('非任务节点不响应右键', (tester) async {
    await tester.pumpWidget(const GetMaterialApp(
      home: Scaffold(
        body: TreeNode1(title: 'Overview', onTap: null, children: []),
      ),
    ));
    await tester.pump();

    final gesture = await tester.startGesture(
        tester.getCenter(find.text('Overview')),
        buttons: kSecondaryMouseButton);
    await gesture.up();
    await tester.pumpAndSettle();

    expect(find.text('Run now'), findsNothing);
  });
}
