import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:oasx/component/log/log_mixin.dart';
import 'package:oasx/component/log/log_widget.dart';

class _TestLogController extends GetxController with LogMixin {}

void main() {
  tearDown(Get.reset);

  Widget host(_TestLogController c) => GetMaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 400,
            height: 300,
            child: LogWidget(controller: c, title: 'Log'),
          ),
        ),
      );

  void fill(_TestLogController c) {
    for (var i = 0; i < 200; i++) {
      c.logs.add('line $i ${'x' * 200}');
    }
  }

  testWidgets('触摸拖动可以纵向翻阅日志并关闭自动滚动', (tester) async {
    final c = Get.put(_TestLogController());
    fill(c);
    await tester.pumpWidget(host(c));
    await tester.pumpAndSettle();
    expect(c.autoScroll.value, isTrue);

    await tester.dragFrom(const Offset(200, 200), const Offset(0, 400));
    await tester.pumpAndSettle();

    expect(c.autoScroll.value, isFalse,
        reason: '用户向上翻阅日志时应停止自动滚动');
    c.onClose();
  });

  testWidgets('鼠标滚轮可以纵向翻阅日志', (tester) async {
    final c = Get.put(_TestLogController());
    fill(c);
    await tester.pumpWidget(host(c));
    await tester.pumpAndSettle();

    final before = c.autoScroll.value;
    expect(before, isTrue);

    // 鼠标滚轮向上滚动
    final pointer = TestPointer(1, PointerDeviceKind.mouse);
    pointer.hover(const Offset(200, 200));
    await tester.sendEventToBinding(
        pointer.scroll(const Offset(0, -600)));
    await tester.pumpAndSettle();

    expect(c.autoScroll.value, isFalse,
        reason: '滚轮向上翻阅日志时应停止自动滚动');
    c.onClose();
  });

  testWidgets('横向滚动不会误关自动滚动', (tester) async {
    final c = Get.put(_TestLogController());
    fill(c);
    await tester.pumpWidget(host(c));
    await tester.pumpAndSettle();
    expect(c.autoScroll.value, isTrue);

    final horizontal = find.byWidgetPredicate((w) =>
        w is SingleChildScrollView && w.scrollDirection == Axis.horizontal);
    await tester.drag(horizontal, const Offset(-200, 0));
    await tester.pumpAndSettle();

    expect(c.autoScroll.value, isTrue,
        reason: '左右查看长日志不应该影响自动滚动');
    c.onClose();
  });
}
