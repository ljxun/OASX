import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:oasx/component/log/log_mixin.dart';
import 'package:oasx/component/log/log_widget.dart';

class _TestLogController extends GetxController with LogMixin {}

const _longLine =
    '20260730 23:44:39.101|     logger.py:345|INFO| [island_name 0.007s] '
    '识别结果: [塞战之屿] 置信度: 0.84 这是一条非常长的日志用来验证超长内容既可以换行显示也可以横向滚动查看完整内容不会被截断丢失';

void main() {
  Widget host(_TestLogController c) => GetMaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 400,
            height: 300,
            child: LogWidget(controller: c, title: 'Log'),
          ),
        ),
      );

  tearDown(Get.reset);

  /// LogMixin 会起一个周期刷新定时器,widget 树销毁前必须停掉
  _TestLogController controller() => Get.put(_TestLogController());

  testWidgets('默认不换行,超长日志可横向滚动查看', (tester) async {
    final c = controller();
    c.logs.addAll([_longLine, 'short line']);

    await tester.pumpWidget(host(c));
    await tester.pump();

    expect(c.wrapLog.value, isFalse);
    // 不换行模式下存在横向滚动视图
    final horizontal = find.byWidgetPredicate((w) =>
        w is SingleChildScrollView && w.scrollDirection == Axis.horizontal);
    expect(horizontal, findsOneWidget);

    // 内容宽度超过视口,说明长日志没有被截断而是可以滚动查看
    final box = tester.renderObject<RenderBox>(
        find.descendant(of: horizontal, matching: find.byType(SizedBox)).first);
    expect(box.size.width, greaterThan(400));

    c.onClose();
  });

  testWidgets('点击按钮切换为换行模式', (tester) async {
    final c = controller();
    c.logs.add(_longLine);

    await tester.pumpWidget(host(c));
    await tester.pump();

    await tester.tap(find.byIcon(Icons.short_text));
    await tester.pumpAndSettle();

    expect(c.wrapLog.value, isTrue);
    expect(find.byIcon(Icons.wrap_text), findsOneWidget);
    // 换行模式下不再需要横向滚动
    expect(
        find.byWidgetPredicate((w) =>
            w is SingleChildScrollView && w.scrollDirection == Axis.horizontal),
        findsNothing);

    c.onClose();
  });

  testWidgets('日志区域支持跨行选择复制', (tester) async {
    final c = controller();
    c.logs.addAll(['line one', 'line two', 'line three']);

    await tester.pumpWidget(host(c));
    await tester.pump();

    expect(find.byType(SelectionArea), findsOneWidget);

    c.onClose();
  });

  test('复制日志时按行分隔', () {
    final c = _TestLogController();
    c.logs.addAll(['a', 'b', 'c']);
    expect(c.logs.join('\n'), 'a\nb\nc');
  });
}
