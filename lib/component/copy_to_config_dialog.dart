import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:oasx/translation/i18n_content.dart';
import 'package:oasx/views/nav/view_nav.dart';
import 'package:oasx/views/overview/overview_view.dart';

/// 复制任务/分组到其他配置的对话框
void showCopyToConfigDialog({
  required String scriptName,
  required String taskName,
  String? groupName,
}) {
  final navController = Get.find<NavCtrl>();
  final configList = navController.navNameList
      .where((name) => name != scriptName && name != 'Home')
      .toList();

  if (configList.isEmpty) {
    Get.snackbar(I18n.tip.tr, I18n.no_other_config.tr,
        duration: const Duration(seconds: 2));
    return;
  }

  final selectedConfigs = <String>{}.obs;

  Get.defaultDialog(
    title: I18n.copy_to.tr,
    content: SizedBox(
      width: 320,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Obx(() {
            final count = selectedConfigs.length;
            final isAll = count == configList.length;
            return Row(children: [
              Checkbox(
                visualDensity: VisualDensity.compact,
                materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                tristate: true,
                value: count == 0 ? false : (isAll ? true : null),
                onChanged: (_) => isAll
                    ? selectedConfigs.clear()
                    : selectedConfigs.addAll(configList),
              ),
              Flexible(
                child: Text(I18n.select_all.tr,
                    overflow: TextOverflow.ellipsis, softWrap: false),
              ),
              const SizedBox(width: 8),
              Text('$count/${configList.length}'),
              TextButton(
                onPressed: () {
                  final inverted = configList
                      .where((e) => !selectedConfigs.contains(e))
                      .toSet();
                  selectedConfigs.assignAll(inverted);
                },
                child: Text(I18n.invert_selection.tr,
                    overflow: TextOverflow.ellipsis, softWrap: false),
              ),
            ]);
          }),
          const Divider(height: 1),
          ConstrainedBox(
            constraints: BoxConstraints(maxHeight: Get.height * 0.4),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: configList
                    .map((configName) => Obx(() => CheckboxListTile(
                          value: selectedConfigs.contains(configName),
                          onChanged: (value) => value == true
                              ? selectedConfigs.add(configName)
                              : selectedConfigs.remove(configName),
                          title: Text(configName.tr),
                          contentPadding:
                              const EdgeInsets.symmetric(horizontal: 8),
                        )))
                    .toList(),
              ),
            ),
          ),
        ],
      ),
    ),
    textConfirm: I18n.confirm.tr,
    textCancel: I18n.cancel.tr,
    onConfirm: () async {
      final targets = selectedConfigs.toList();
      if (targets.isEmpty) {
        Get.back();
        return;
      }
      final model =
          TaskItemModel(scriptName, taskName, '', groupName: groupName);

      int successCount = 0;
      for (final targetConfig in targets) {
        if (await navController.copyTask(model, targetConfig)) {
          successCount++;
        }
      }
      Get.back();

      if (successCount > 0) {
        final group =
            (groupName == null || groupName.isEmpty) ? '' : '[${groupName.tr}]';
        final tipMsg =
            '$scriptName-[${taskName.tr}]$group -> ${targets.join(', ')}';
        Get.snackbar(
          I18n.copy_success.tr,
          '$tipMsg $successCount/${targets.length}',
          duration: const Duration(seconds: 2),
        );
      }
    },
    onCancel: () => Get.back(),
  );
}
