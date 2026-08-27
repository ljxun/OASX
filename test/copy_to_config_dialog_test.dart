import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:oasx/component/copy_to_config_dialog.dart';
import 'package:oasx/views/nav/view_nav.dart';
import 'package:oasx/views/overview/overview_view.dart';

class _FakeNavCtrl extends NavCtrl {
  final copied = <String>[];

  /// 屏蔽真实的后端请求,不能调 super 否则会走真实 API
  @override
  // ignore: must_call_super
  Future<void> onInit() async {}

  @override
  // ignore: must_call_super
  Future<void> onReady() async {}

  @override
  Future<bool> copyTask(TaskItemModel model, String copyConfigName) async {
    copied.add(copyConfigName);
    return true;
  }
}

void main() {
  tearDown(Get.reset);

  Future<_FakeNavCtrl> open(WidgetTester tester,
      {List<String> configs = const ['Home', 'oas1', 'oas2', 'oas3']}) async {
    final nav = Get.put<NavCtrl>(_FakeNavCtrl()) as _FakeNavCtrl;
    nav.navNameList.assignAll(configs);

    await tester.pumpWidget(const GetMaterialApp(home: Scaffold()));
    showCopyToConfigDialog(scriptName: 'oas1', taskName: 'Restart');
    await tester.pumpAndSettle();
    return nav;
  }

  /// 除当前配置 oas1 和 Home 外,剩下 oas2 / oas3 可选
  Finder itemCheckbox(String name) => find.descendant(
      of: find.widgetWithText(CheckboxListTile, name),
      matching: find.byType(Checkbox));

  bool? checked(WidgetTester tester, String name) =>
      tester.widget<Checkbox>(itemCheckbox(name)).value;

  testWidgets('全选勾上所有可选配置', (tester) async {
    await open(tester);

    expect(find.byType(CheckboxListTile), findsNWidgets(2));
    expect(find.text('0/2'), findsOneWidget);

    await tester.tap(find.byType(Checkbox).first); // 顶部全选框
    await tester.pumpAndSettle();

    expect(checked(tester, 'oas2'), isTrue);
    expect(checked(tester, 'oas3'), isTrue);
    expect(find.text('2/2'), findsOneWidget);
  });

  testWidgets('全选状态下再次点击全选则清空', (tester) async {
    await open(tester);

    await tester.tap(find.byType(Checkbox).first);
    await tester.pumpAndSettle();
    await tester.tap(find.byType(Checkbox).first);
    await tester.pumpAndSettle();

    expect(checked(tester, 'oas2'), isFalse);
    expect(find.text('0/2'), findsOneWidget);
  });

  testWidgets('反选翻转当前选中项', (tester) async {
    await open(tester);

    await tester.tap(itemCheckbox('oas2'));
    await tester.pumpAndSettle();
    expect(find.text('1/2'), findsOneWidget);

    await tester.tap(find.widgetWithText(TextButton, 'Invert'));
    await tester.pumpAndSettle();

    expect(checked(tester, 'oas2'), isFalse);
    expect(checked(tester, 'oas3'), isTrue);
    expect(find.text('1/2'), findsOneWidget);
  });

  testWidgets('确认后复制到所有选中的配置', (tester) async {
    final nav = await open(tester);

    await tester.tap(find.byType(Checkbox).first);
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(TextButton, 'Confirm'));
    await tester.pumpAndSettle();

    expect(nav.copied, ['oas2', 'oas3']);

    // 等待成功提示的 snackbar 计时器结束,避免 pending timer 报错
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
  });

  testWidgets('配置很多时列表可滚动,全选栏保持可见', (tester) async {
    await open(tester, configs: [
      'Home',
      'oas1',
      for (var i = 2; i <= 30; i++) 'oas$i',
    ]);

    expect(find.text('0/29'), findsOneWidget);
    final list = find.descendant(
        of: find.byType(AlertDialog),
        matching: find.byType(SingleChildScrollView));
    expect(list, findsOneWidget);

    await tester.drag(list, const Offset(0, -300));
    await tester.pumpAndSettle();

    // 滚动后全选栏依然在,不随列表滚走
    expect(find.text('0/29'), findsOneWidget);
  });
}
