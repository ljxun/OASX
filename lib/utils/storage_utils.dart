import 'package:get_storage/get_storage.dart';

extension DurableStorage on GetStorage {
  /// [write] 只是把落盘任务排进队列就返回了,进程若紧接着退出,数据会丢失。
  /// 追加一个空任务等队列跑完,确保写入真正落到磁盘。
  Future<void> writeDurable(String key, dynamic value) async {
    await write(key, value);
    await queue.add(() async {});
  }
}
