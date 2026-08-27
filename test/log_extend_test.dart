import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:oasx/component/log/log_mixin.dart';
import 'package:oasx/component/log/log_widget.dart';

class _TestLogController extends GetxController with LogMixin {}

void main() {
  tearDown(Get.reset);

  testWidgets('超长日志可以一直往右延伸并完整看到结尾', (tester) async {
    final c = Get.put(_TestLogController());
    const tail = 'THE-VERY-END-OF-THIS-LINE';
    final longLine =
        '20260731 15:22:38.206|logger.py:345|INFO| ${'识别结果 置信度 0.85 ' * 30}$tail';
    c.logs.addAll([longLine, '短日志']);

    await tester.pumpWidget(GetMaterialApp(
      home: Scaffold(
        body: SizedBox(
          width: 400,
          height: 300,
          child: LogWidget(controller: c, title: 'Log'),
        ),
      ),
    ));
    await tester.pumpAndSettle();

    final horizontal = find.byWidgetPredicate((w) =>
        w is SingleChildScrollView && w.scrollDirection == Axis.horizontal);
    final scrollable = tester.widget<SingleChildScrollView>(horizontal);
    final pos = scrollable.controller!.position;

    // 内容宽度必须显著超过视口,才能一直往右滚
    expect(pos.maxScrollExtent, greaterThan(0));
    print('viewport=400 maxScrollExtent=${pos.maxScrollExtent.toStringAsFixed(0)}');

    // 滚到最右端,行尾必须完整可见而不是被裁掉
    scrollable.controller!.jumpTo(pos.maxScrollExtent);
    await tester.pumpAndSettle();

    final textFinder = find.textContaining(tail, findRichText: true);
    expect(textFinder, findsOneWidget,
        reason: '滚到最右应能看到行尾内容');

    final box = tester.renderObject<RenderBox>(textFinder.first);
    final right = box.localToGlobal(Offset(box.size.width, 0)).dx;
    expect(right, lessThanOrEqualTo(400 + 1),
        reason: '行尾应落在视口内,说明内容宽度测量足够');

    c.onClose();
  });
}
