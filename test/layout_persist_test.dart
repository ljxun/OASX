import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_storage/get_storage.dart';
import 'package:oasx/utils/storage_utils.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory dir;

  setUp(() {
    dir = Directory.systemTemp.createTempSync('oasx_storage');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('plugins.flutter.io/path_provider'),
      (call) async => dir.path,
    );
  });

  /// 模拟"进程此刻退出":直接读磁盘,不给异步落盘任何额外时间
  Map<String, dynamic>? onDisk(String container) {
    final f = File('${dir.path}${Platform.pathSeparator}$container.gs');
    if (!f.existsSync()) return null;
    String raw;
    try {
      raw = f.readAsStringSync();
    } on FileSystemException {
      return null; // 落盘进行中,文件被锁
    }
    if (raw.isEmpty) return null;
    return jsonDecode(raw) as Map<String, dynamic>;
  }

  const layout = '{"topMargin":30.0,"hMargin":120.0}';

  test('write() 返回后立刻退出会丢设置', () async {
    await GetStorage.init('PlainWrite');
    final s = GetStorage('PlainWrite');
    await s.write('homeLayout', layout);
    expect(onDisk('PlainWrite')?['homeLayout'], isNull);
  });

  test('writeDurable() 返回后设置已经落盘', () async {
    await GetStorage.init('DurableWrite');
    final s = GetStorage('DurableWrite');
    await s.writeDurable('homeLayout', layout);

    final persisted = onDisk('DurableWrite');
    expect(persisted?['homeLayout'], layout);

    final map = jsonDecode(persisted!['homeLayout'] as String)
        as Map<String, dynamic>;
    expect((map['topMargin'] as num?)?.toDouble(), 30.0);
    expect((map['hMargin'] as num?)?.toDouble(), 120.0);
  });
}
