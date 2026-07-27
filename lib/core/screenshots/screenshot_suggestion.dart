import 'dart:typed_data';

/// 一次"检测到的截图"的不可变快照：相册资源 id、创建时间、缩略图字节。
/// 纯 Dart 值对象，不依赖 Flutter Widget，方便在 gateway/controller/UI 三层间传递。
class ScreenshotSuggestion {
  const ScreenshotSuggestion({
    required this.assetId,
    required this.createdAt,
    required this.thumbnail,
  });

  /// photo_manager `AssetEntity.id`：Android 对应 MediaStore `_id`，
  /// iOS/macOS 对应 PhotoKit `localIdentifier`，用于去重判断是否已处理过。
  final String assetId;

  /// 由 `AssetEntity.createDateSecond`（epoch 秒）换算得到，
  /// 用于和 App 切后台的时间点比较，判断这张截图是不是"切后台期间新产生的"。
  final DateTime createdAt;

  /// 缩略图字节，取不到时为 null（此时 UI 层不展示这张建议，见 banner 组件）。
  final Uint8List? thumbnail;
}
