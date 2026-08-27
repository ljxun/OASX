import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:oasx/component/task_actions.dart';
import 'package:oasx/views/args/args_view.dart';

/// 记录下发到服务端的调度器改动,不真正发请求
class _FakeArgsController extends ArgsController {
  final calls = <String>[];
  bool enableResult = true;
  bool nextRunResult = true;
  bool syncResult = true;

  @override
  Future<bool> updateScriptTask(String config, String task, bool enable) async {
    calls.add('enable:$config/$task=$enable');
    return enableResult;
  }

  @override
  Future<bool> updateScriptTaskNextRun(
      String config, String task, String nextRun) async {
    calls.add('nextRun:$config/$task=$nextRun');
    return nextRunResult;
  }

  @override
  Future<bool> syncScriptTaskNextRun(String config, String task) async {
    calls.add('sync:$config/$task');
    return syncResult;
  }
}

void main() {
  late _FakeArgsController args;

  setUp(() {
    args =
        Get.put<ArgsController>(_FakeArgsController()) as _FakeArgsController;
  });
  tearDown(Get.reset);

  group('立即运行', () {
    test('先启用任务,再把下次运行时间提前', () async {
      final before = DateTime.now();
      expect(await runTaskNow('oas1', 'Restart'), isTrue);

      expect(args.calls.length, 2);
      expect(args.calls[0], 'enable:oas1/Restart=true');
      expect(args.calls[1], startsWith('nextRun:oas1/Restart='));

      // 下次运行时间必须早于当前,否则不会被立刻调度
      final nextRun = DateTime.parse(args.calls[1].split('=').last);
      expect(nextRun.isBefore(before), isTrue);
    });

    test('启用失败则不再改下次运行时间', () async {
      args.enableResult = false;
      expect(await runTaskNow('oas1', 'Restart'), isFalse);
      expect(args.calls, ['enable:oas1/Restart=true']);
    });

    test('改时间失败时返回 false', () async {
      args.nextRunResult = false;
      expect(await runTaskNow('oas1', 'Restart'), isFalse);
    });
  });

  group('稍后运行', () {
    test('启用任务后按任务自身配置重算时间', () async {
      expect(await runTaskLater('oas1', 'Restart'), isTrue);
      expect(args.calls, ['enable:oas1/Restart=true', 'sync:oas1/Restart']);
    });

    test('启用失败则不发起同步', () async {
      args.enableResult = false;
      expect(await runTaskLater('oas1', 'Restart'), isFalse);
      expect(args.calls, ['enable:oas1/Restart=true']);
    });

    test('同步失败时返回 false', () async {
      args.syncResult = false;
      expect(await runTaskLater('oas1', 'Restart'), isFalse);
    });
  });

  group('关闭任务', () {
    test('把 enable 置为 false,不动下次运行时间', () async {
      expect(await closeTask('oas1', 'Restart'), isTrue);
      expect(args.calls, ['enable:oas1/Restart=false']);
    });

    test('失败时返回 false', () async {
      args.enableResult = false;
      expect(await closeTask('oas1', 'Restart'), isFalse);
    });
  });

  testWidgets('成功和失败给出不同提示', (tester) async {
    await tester.pumpWidget(const GetMaterialApp(home: Scaffold()));

    showTaskActionResult(true);
    await tester.pump();
    expect(find.text('Success'), findsOneWidget);
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();

    showTaskActionResult(false);
    await tester.pump();
    expect(find.text('Fail'), findsOneWidget);
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
  });
}
