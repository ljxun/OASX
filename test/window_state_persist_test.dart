import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_storage/get_storage.dart';
import 'package:oasx/model/const/storage_key.dart';
import 'package:oasx/model/window_state.dart';
import 'package:oasx/utils/storage_utils.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory dir;

  setUp(() {
    dir = Directory.systemTemp.createTempSync('oasx_window');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('plugins.flutter.io/path_provider'),
      (call) async => dir.path,
    );
  });

  /// 模拟"进程此刻退出":直接读磁盘,不给异步落盘额外时间
  Map<String, dynamic>? onDisk(String container) {
    final f = File('${dir.path}${Platform.pathSeparator}$container.gs');
    if (!f.existsSync()) return null;
    String raw;
    try {
      raw = f.readAsStringSync();
    } on FileSystemException {
      return null;
    }
    if (raw.isEmpty) return null;
    return jsonDecode(raw) as Map<String, dynamic>;
  }

  test('关闭时保存的窗口位置和大小能被下次启动读回', () async {
    await GetStorage.init('WindowState');
    final s = GetStorage('WindowState');

    final state =
        WindowStateModel(x: 825, y: 51, width: 1206, height: 830);
    await s.writeDurable(
        StorageKey.windowState.name, json.encode(state.toJson()));

    // 立刻退出,磁盘上必须已经有数据
    final persisted = onDisk('WindowState');
    expect(persisted?[StorageKey.windowState.name], isNotNull);

    // 下次启动的读取路径
    final restored = WindowStateModel.fromJson(
        json.decode(persisted![StorageKey.windowState.name] as String)
            as Map<String, dynamic>);
    expect(restored.x, 825);
    expect(restored.y, 51);
    expect(restored.width, 1206);
    expect(restored.height, 830);
  });
}
