import 'package:get/get.dart';
import 'package:oasx/translation/i18n_content.dart';
import 'package:oasx/utils/time_utils.dart';
import 'package:oasx/views/args/args_view.dart';

/// 调度器任务的三个常用操作,总览页调度器按钮、任务树右键菜单、任务详情页共用这一套逻辑

/// 立即运行:启用任务并把下次运行时间提前,使其排到队列最前
Future<bool> runTaskNow(String scriptName, String taskName) async {
  final controller = Get.find<ArgsController>();
  if (!await controller.updateScriptTask(scriptName, taskName, true)) {
    return false;
  }
  final nextRun =
      formatDateTime(DateTime.now().subtract(const Duration(minutes: 1)));
  return controller.updateScriptTaskNextRun(scriptName, taskName, nextRun);
}

/// 稍后运行:启用任务并按任务自身配置重新计算下次运行时间
Future<bool> runTaskLater(String scriptName, String taskName) async {
  final controller = Get.find<ArgsController>();
  if (!await controller.updateScriptTask(scriptName, taskName, true)) {
    return false;
  }
  return controller.syncScriptTaskNextRun(scriptName, taskName);
}

/// 关闭任务:把任务从调度器中移除
Future<bool> closeTask(String scriptName, String taskName) {
  return Get.find<ArgsController>()
      .updateScriptTask(scriptName, taskName, false);
}

void showTaskActionResult(bool success) {
  Get.snackbar(
    success ? I18n.tip.tr : I18n.error.tr,
    success ? I18n.success.tr : I18n.fail.tr,
    duration: const Duration(seconds: 2),
  );
}
