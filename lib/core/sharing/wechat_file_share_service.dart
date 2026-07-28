import 'dart:typed_data';

import 'package:fluwx/fluwx.dart';

import '../wechat/wechat_runtime.dart';

enum WeChatFileShareFailure { unavailable, notInstalled, launchRejected }

/// 微信文件分享在拉起客户端前可区分的失败原因。
class WeChatFileShareException implements Exception {
  const WeChatFileShareException(this.reason);

  final WeChatFileShareFailure reason;
}

/// 将导出的数据文件发送到微信会话。微信 SDK 明确不支持把任意文件直接发到
/// 朋友圈，因此这里固定使用 session，不能用一个没有附件的朋友圈文本冒充成功。
final class WeChatFileShareService {
  const WeChatFileShareService();

  /// 检查 SDK 注册与微信安装状态后拉起文件发送；返回只表示微信接收了分享
  /// 请求，最终发送仍由用户在微信内确认。
  Future<void> share({
    required List<int> bytes,
    required String fileName,
  }) async {
    if (!WeChatRuntime.isRegistered) {
      throw const WeChatFileShareException(WeChatFileShareFailure.unavailable);
    }
    if (!await WeChatRuntime.client.isWeChatInstalled) {
      throw const WeChatFileShareException(WeChatFileShareFailure.notInstalled);
    }
    final suffixStart = fileName.lastIndexOf('.');
    final suffix = suffixStart < 0 ? '.txt' : fileName.substring(suffixStart);
    final launched = await WeChatRuntime.client.share(
      WeChatShareFileModel(
        WeChatFile.binary(Uint8List.fromList(bytes), suffix: suffix),
        title: fileName,
        scene: WeChatScene.session,
      ),
    );
    if (!launched) {
      throw const WeChatFileShareException(
        WeChatFileShareFailure.launchRejected,
      );
    }
  }
}
