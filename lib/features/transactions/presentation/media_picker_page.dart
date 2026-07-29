import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:photo_manager/photo_manager.dart';

import '../../../l10n/app_localizations.dart';

/// 选中或拍出的一张图片，调用方拿去构造附件草稿。
class PickedImage {
  const PickedImage({
    required this.bytes,
    required this.fileName,
    required this.mimeType,
  });

  final Uint8List bytes;
  final String fileName;
  final String mimeType;
}

/// 仿微信的自定义选图页：首格是拍照，其余是相册缩略图网格，按屏幕宽度
/// 自适应 3-4 列。[multiSelect] 为 false 时点一张就立即返回；为 true 时
/// 勾选多张后点右上角"完成"才返回。
class MediaPickerPage extends StatefulWidget {
  const MediaPickerPage({super.key, this.multiSelect = false});

  final bool multiSelect;

  static Future<List<PickedImage>?> open(
    BuildContext context, {
    bool multiSelect = false,
  }) {
    return Navigator.of(context).push<List<PickedImage>>(
      MaterialPageRoute(
        builder: (_) => MediaPickerPage(multiSelect: multiSelect),
      ),
    );
  }

  @override
  State<MediaPickerPage> createState() => _MediaPickerPageState();
}

class _MediaPickerPageState extends State<MediaPickerPage> {
  List<AssetEntity> _assets = [];
  final Map<String, Future<Uint8List?>> _thumbnails = {};
  final Set<String> _selectedIds = {};
  bool _loading = true;
  bool _denied = false;

  @override
  void initState() {
    super.initState();
    unawaited(_loadAssets());
  }

  Future<void> _loadAssets() async {
    final permission = await PhotoManager.requestPermissionExtend();
    if (!permission.hasAccess) {
      if (!mounted) return;
      setState(() {
        _denied = true;
        _loading = false;
      });
      return;
    }
    final albums = await PhotoManager.getAssetPathList(
      type: RequestType.image,
      hasAll: true,
      filterOption: FilterOptionGroup(
        orders: [OrderOption(type: OrderOptionType.createDate, asc: false)],
      ),
    );
    if (albums.isEmpty) {
      if (!mounted) return;
      setState(() => _loading = false);
      return;
    }
    final assets = await albums.first.getAssetListPaged(page: 0, size: 200);
    if (!mounted) return;
    setState(() {
      _assets = assets;
      _loading = false;
      for (final asset in assets) {
        _thumbnails[asset.id] = asset.thumbnailDataWithSize(
          const ThumbnailSize.square(200),
        );
      }
    });
  }

  Future<void> _capture() async {
    final photo = await ImagePicker().pickImage(
      source: ImageSource.camera,
      imageQuality: 85,
    );
    if (photo == null || !mounted) return;
    final bytes = await photo.readAsBytes();
    if (!mounted) return;
    Navigator.of(context).pop([
      PickedImage(
        bytes: bytes,
        fileName: photo.name,
        mimeType: _mimeTypeFromFileName(photo.name),
      ),
    ]);
  }

  Future<void> _tapAsset(AssetEntity asset) async {
    if (!widget.multiSelect) {
      final bytes = await asset.originBytes;
      if (bytes == null) return;
      final mimeType = await asset.mimeTypeAsync ?? 'image/jpeg';
      if (!mounted) return;
      Navigator.of(context).pop([
        PickedImage(
          bytes: bytes,
          fileName: '${asset.id}.${_extensionForMimeType(mimeType)}',
          mimeType: mimeType,
        ),
      ]);
      return;
    }
    setState(() {
      if (!_selectedIds.remove(asset.id)) {
        _selectedIds.add(asset.id);
      }
    });
  }

  Future<void> _confirmMultiSelect() async {
    final picked = <PickedImage>[];
    for (final asset in _assets.where((a) => _selectedIds.contains(a.id))) {
      final bytes = await asset.originBytes;
      if (bytes == null) continue;
      final mimeType = await asset.mimeTypeAsync ?? 'image/jpeg';
      picked.add(
        PickedImage(
          bytes: bytes,
          fileName: '${asset.id}.${_extensionForMimeType(mimeType)}',
          mimeType: mimeType,
        ),
      );
    }
    if (!mounted) return;
    Navigator.of(context).pop(picked);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final width = MediaQuery.of(context).size.width;
    final crossAxisCount = (width / 110).floor().clamp(3, 4);
    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.multiSelect
              ? l10n.mediaPickerMultiTitle
              : l10n.mediaPickerSingleTitle,
        ),
        actions: [
          if (widget.multiSelect && _selectedIds.isNotEmpty)
            TextButton(
              onPressed: _confirmMultiSelect,
              child: Text(l10n.mediaPickerConfirm(_selectedIds.length)),
            ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _denied
          ? Center(child: Text(l10n.mediaPickerPermissionDenied))
          : GridView.builder(
              padding: const EdgeInsets.all(2),
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: crossAxisCount,
                crossAxisSpacing: 2,
                mainAxisSpacing: 2,
              ),
              itemCount: _assets.length + 1,
              itemBuilder: (context, index) {
                if (index == 0) {
                  return InkWell(
                    onTap: _capture,
                    child: Container(
                      color: const Color(0xFFEDEFEC),
                      child: const Icon(Icons.photo_camera, size: 32),
                    ),
                  );
                }
                final asset = _assets[index - 1];
                final selected = _selectedIds.contains(asset.id);
                return GestureDetector(
                  onTap: () => _tapAsset(asset),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      FutureBuilder<Uint8List?>(
                        future: _thumbnails[asset.id],
                        builder: (context, snapshot) {
                          final data = snapshot.data;
                          if (data == null) {
                            return Container(color: const Color(0xFFEDEFEC));
                          }
                          return Image.memory(data, fit: BoxFit.cover);
                        },
                      ),
                      if (widget.multiSelect)
                        Positioned(
                          right: 4,
                          top: 4,
                          child: Icon(
                            selected
                                ? Icons.check_circle
                                : Icons.circle_outlined,
                            color: selected ? Colors.blue : Colors.white,
                          ),
                        ),
                    ],
                  ),
                );
              },
            ),
    );
  }
}

String _mimeTypeFromFileName(String name) {
  final extension = name.split('.').last.toLowerCase();
  return switch (extension) {
    'png' => 'image/png',
    'webp' => 'image/webp',
    _ => 'image/jpeg',
  };
}

String _extensionForMimeType(String mimeType) => switch (mimeType) {
  'image/png' => 'png',
  'image/webp' => 'webp',
  _ => 'jpg',
};
