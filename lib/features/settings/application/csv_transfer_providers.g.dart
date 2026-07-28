// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'csv_transfer_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// 组合 CSV 服务所需的仓库接口，presentation 层不直接依赖 get_it。

@ProviderFor(csvTransferService)
final csvTransferServiceProvider = CsvTransferServiceProvider._();

/// 组合 CSV 服务所需的仓库接口，presentation 层不直接依赖 get_it。

final class CsvTransferServiceProvider
    extends
        $FunctionalProvider<
          CsvTransferService,
          CsvTransferService,
          CsvTransferService
        >
    with $Provider<CsvTransferService> {
  /// 组合 CSV 服务所需的仓库接口，presentation 层不直接依赖 get_it。
  CsvTransferServiceProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'csvTransferServiceProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$csvTransferServiceHash();

  @$internal
  @override
  $ProviderElement<CsvTransferService> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  CsvTransferService create(Ref ref) {
    return csvTransferService(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(CsvTransferService value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<CsvTransferService>(value),
    );
  }
}

String _$csvTransferServiceHash() =>
    r'f1dbd2426e3588202f5a12a49a8a1a08e5c5155a';

/// 完整结构化备份导出器，直接共享组合根中的同一数据库连接。

@ProviderFor(structuredBackupExporter)
final structuredBackupExporterProvider = StructuredBackupExporterProvider._();

/// 完整结构化备份导出器，直接共享组合根中的同一数据库连接。

final class StructuredBackupExporterProvider
    extends
        $FunctionalProvider<
          StructuredBackupExporter,
          StructuredBackupExporter,
          StructuredBackupExporter
        >
    with $Provider<StructuredBackupExporter> {
  /// 完整结构化备份导出器，直接共享组合根中的同一数据库连接。
  StructuredBackupExporterProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'structuredBackupExporterProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$structuredBackupExporterHash();

  @$internal
  @override
  $ProviderElement<StructuredBackupExporter> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  StructuredBackupExporter create(Ref ref) {
    return structuredBackupExporter(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(StructuredBackupExporter value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<StructuredBackupExporter>(value),
    );
  }
}

String _$structuredBackupExporterHash() =>
    r'2be297ffdfd48e09034cfe8484ca71d94287f0fc';
