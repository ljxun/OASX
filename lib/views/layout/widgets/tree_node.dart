import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:oasx/api/api_client.dart';
import 'package:oasx/component/copy_to_config_dialog.dart';
import 'package:oasx/component/task_actions.dart';
import 'package:oasx/service/theme_service.dart';
import 'package:oasx/translation/i18n_content.dart';
import 'package:oasx/views/nav/view_nav.dart';
import 'package:oasx/views/overview/overview_view.dart';
import 'package:styled_widget/styled_widget.dart';

// 第一级 节点
class TreeNode1 extends StatefulWidget {
  final String title;
  final void Function(String title)? onTap;
  final List<String> children;

  const TreeNode1(
      {super.key,
      required this.title,
      required this.onTap,
      required this.children});

  @override
  TreeNode1State createState() => TreeNode1State();
}

class TreeNode1State extends State<TreeNode1> {
  // 判断是否没有后续节点
  bool get _isLeaf {
    return widget.children.isEmpty || widget.children == [];
  }

  // 判断是否已经打开
  bool _isExpanded = false;

  // 鼠标是否在这个区域内
  bool _isHover = false;

  @override
  Widget build(BuildContext context) {
    Icon icon = _isExpanded
        ? const Icon(Icons.expand_more)
        : const Icon(Icons.chevron_right);
    Text title = _isHover
        ? Text(widget.title.tr, style: const TextStyle(color: Colors.blue))
        : Text(widget.title.tr);
    return Column(
      children: [
        MouseRegion(
                // 鼠标进入的时候 高亮
                onEnter: (event) {
                  setState(() {
                    _isHover = true;
                  });
                },
                // 鼠标离开的时候 正常
                onExit: (event) {
                  setState(() {
                    _isHover = false;
                  });
                },
                child: buildChild(context, title, icon))
            // .alignment(Alignment.centerLeft)
            .constrained(width: 180)
            .alignment(Alignment.topLeft),
        if (_isExpanded && !_isLeaf)
          Column(
            children: widget.children
                .map((e) => TreeNode1(
                      title: e,
                      onTap: widget.onTap,
                      children: const [],
                    ))
                .toList(),
          ),
      ],
    );
  }

  final notTaskList = ['Overview', 'Home', 'Script', 'Restart', 'GlobalGame'];

  Widget buildChild(BuildContext context, Text title, Icon icon) {
    if (_isLeaf && !notTaskList.contains(widget.title)) {
      return Obx(() {
        return LongPressDraggable<Map<String, dynamic>>(
          data: {
            'model': TaskItemModel(
                Get.find<NavCtrl>().selectedScript.value, widget.title, ''),
            'source': 'treeNode'
          },
          feedback: _buildFeedback(context),
          child: GestureDetector(
            onSecondaryTapUp: (details) =>
                _showContextMenu(context, details.globalPosition),
            child: TextButton(
              style: ButtonStyle(
                padding:
                    WidgetStateProperty.all(const EdgeInsets.only(left: 20)),
                alignment: Alignment.centerLeft,
              ),
              onPressed: onPressed,
              child: title,
            ),
          ),
        );
      });
    }
    return _isLeaf
        ? TextButton(
            style: ButtonStyle(
              padding:
                  MaterialStateProperty.all(const EdgeInsets.only(left: 20)),
              alignment: Alignment.centerLeft,
            ),
            onPressed: onPressed,
            child: title)
        : TextButton.icon(
            style: const ButtonStyle(alignment: Alignment.centerLeft),
            onPressed: onPressed,
            icon: icon,
            label: title);
  }

  void Function()? onPressed() {
    widget.onTap!(widget.title);
    setState(() => _isExpanded = !_isExpanded);
    return null;
  }

  Widget _buildFeedback(BuildContext context) {
    final themeService = Get.find<ThemeService>();
    return Material(
      color: Colors.transparent,
      child:
          Text(widget.title.tr, style: Theme.of(context).textTheme.titleMedium)
              .decorated(
                color: themeService.isDarkMode
                    ? Colors.blueGrey.shade700
                    : Colors.blueGrey.shade100,
                borderRadius: BorderRadius.circular(8),
                boxShadow: const [
                  BoxShadow(
                    color: Colors.black26,
                    blurRadius: 6,
                    offset: Offset(2, 2),
                  ),
                ],
              )
              .width(150)
              .height(30)
              .paddingAll(8)
              .opacity(0.8),
    );
  }

  // 显示右键菜单
  void _showContextMenu(BuildContext context, Offset position) {
    final scriptName = Get.find<NavCtrl>().selectedScript.value;
    final taskName = widget.title;

    PopupMenuItem<void> item(
        IconData icon, String label, Future<void> Function() onTap,
        {Color? color}) {
      return PopupMenuItem<void>(
        height: 36,
        onTap: onTap,
        child: <Widget>[
          Icon(icon, size: 18, color: color),
          const SizedBox(width: 6),
          Text(label, style: TextStyle(color: color)),
        ].toRow(mainAxisSize: MainAxisSize.min),
      );
    }

    showMenu<void>(
      context: context,
      position: RelativeRect.fromLTRB(
          position.dx, position.dy, position.dx + 5, position.dy + 5),
      items: [
        item(
            Icons.flash_on,
            I18n.run_now.tr,
            () async =>
                showTaskActionResult(await runTaskNow(scriptName, taskName))),
        item(
            Icons.access_time,
            I18n.run_later.tr,
            () async =>
                showTaskActionResult(await runTaskLater(scriptName, taskName))),
        item(
            Icons.disabled_by_default_outlined,
            I18n.close_task.tr,
            () async =>
                showTaskActionResult(await closeTask(scriptName, taskName)),
            color: Colors.red),
        const PopupMenuDivider(),
        item(Icons.content_copy, I18n.copy_to.tr, () async {
          showCopyToConfigDialog(scriptName: scriptName, taskName: taskName);
        }),
      ],
    );
  }
}

// 第二级 节点 ------------------------------------------------------------------
// class TreeNode2 extends StatefulWidget {
//   final String title;
//   final void Function(String title)? onTap;

//   const TreeNode2({super.key, required this.title, required this.onTap});

//   @override
//   TreeNode2State createState() => TreeNode2State();
// }

// class TreeNode2State extends State<TreeNode1> {
//   @override
//   Widget build(BuildContext context) {}
// }
