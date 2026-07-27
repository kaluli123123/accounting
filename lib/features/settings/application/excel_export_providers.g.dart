// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'excel_export_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// `ExcelExporter` 无内部状态，只是把 4 个仓库接口组合成一个导出服务，
/// 这里按架构规则从 getIt 解析具体实现，presentation 层不直接碰 getIt。

@ProviderFor(excelExporter)
final excelExporterProvider = ExcelExporterProvider._();

/// `ExcelExporter` 无内部状态，只是把 4 个仓库接口组合成一个导出服务，
/// 这里按架构规则从 getIt 解析具体实现，presentation 层不直接碰 getIt。

final class ExcelExporterProvider
    extends $FunctionalProvider<ExcelExporter, ExcelExporter, ExcelExporter>
    with $Provider<ExcelExporter> {
  /// `ExcelExporter` 无内部状态，只是把 4 个仓库接口组合成一个导出服务，
  /// 这里按架构规则从 getIt 解析具体实现，presentation 层不直接碰 getIt。
  ExcelExporterProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'excelExporterProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$excelExporterHash();

  @$internal
  @override
  $ProviderElement<ExcelExporter> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  ExcelExporter create(Ref ref) {
    return excelExporter(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(ExcelExporter value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<ExcelExporter>(value),
    );
  }
}

String _$excelExporterHash() => r'99aec71c25f6059248902d14660ad101eeed7123';
