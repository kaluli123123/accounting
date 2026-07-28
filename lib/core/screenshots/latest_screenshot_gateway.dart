import 'dart:typed_data';

import 'package:photo_manager/photo_manager.dart';

import 'screenshot_suggestion.dart';

/// 相册里用来判断"这是系统截图相册"的名称关键词，不区分大小写。
/// iOS 系统智能相册在不同语言下分别叫 "Screenshots"/"截屏"；
/// 多数 Android 厂商把截图存在名为 "Screenshots"/"截屏"/"截图" 的文件夹里。
/// 找不到任何一个匹配的相册时按需求约定不做兜底（不退化成"任意最近照片"）。
const _screenshotAlbumKeywords = ['screenshot', '截屏', '截图'];

/// 封装 `photo_manager` 的调用细节：请求相册权限、在系统截图相册里找最新
/// 一张图并取出缩略图。只有这一种实现，不需要抽象接口/get_it 注册
/// （比照 core/theme/theme_mode_controller.dart 直接调用第三方 SDK 的先例）。
class LatestScreenshotGateway {
  const LatestScreenshotGateway();

  /// 请求相册只读权限。iOS/Android 对已经拒绝过的权限再次调用本方法
  /// 系统不会重复弹窗，调用方不需要自己维护"已经问过一次"的状态。
  Future<PermissionState> requestAccess() {
    return PhotoManager.requestPermissionExtend();
  }

  /// 在系统截图相册里取创建时间最新的一张，找不到匹配相册或没有
  /// 有效创建时间时返回 null。调用前需确保已拿到相册访问权限。
  Future<ScreenshotSuggestion?> fetchLatestScreenshot() async {
    final albums = await PhotoManager.getAssetPathList(
      type: RequestType.image,
      hasAll: false,
      filterOption: FilterOptionGroup(
        orders: [OrderOption(type: OrderOptionType.createDate, asc: false)],
      ),
    );

    AssetPathEntity? screenshotAlbum;
    for (final album in albums) {
      final name = album.name.toLowerCase();
      if (_screenshotAlbumKeywords.any((keyword) => name.contains(keyword))) {
        screenshotAlbum = album;
        break;
      }
    }
    if (screenshotAlbum == null) return null;

    final assets = await screenshotAlbum.getAssetListPaged(page: 0, size: 1);
    if (assets.isEmpty) return null;

    final asset = assets.first;
    final createSecond = asset.createDateSecond;
    if (createSecond == null) return null;

    final thumbnail = await asset.thumbnailDataWithSize(
      const ThumbnailSize.square(200),
    );

    return ScreenshotSuggestion(
      assetId: asset.id,
      createdAt: DateTime.fromMillisecondsSinceEpoch(createSecond * 1000),
      thumbnail: thumbnail,
    );
  }

  /// 用户确认使用截图后再按资源 ID 读取原图，避免检测阶段长期占用大块内存。
  Future<({Uint8List bytes, String mimeType})?> fetchOriginalBytes(
    String assetId,
  ) async {
    final asset = await AssetEntity.fromId(assetId);
    if (asset == null) return null;
    final bytes = await asset.originBytes;
    if (bytes == null) return null;
    return (bytes: bytes, mimeType: await asset.mimeTypeAsync ?? 'image/jpeg');
  }
}
