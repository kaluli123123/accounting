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

/// 完整结构化备份服务，直接共享组合根中的同一数据库连接。

@ProviderFor(structuredBackupService)
final structuredBackupServiceProvider = StructuredBackupServiceProvider._();

/// 完整结构化备份服务，直接共享组合根中的同一数据库连接。

final class StructuredBackupServiceProvider
    extends
        $FunctionalProvider<
          StructuredBackupService,
          StructuredBackupService,
          StructuredBackupService
        >
    with $Provider<StructuredBackupService> {
  /// 完整结构化备份服务，直接共享组合根中的同一数据库连接。
  StructuredBackupServiceProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'structuredBackupServiceProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$structuredBackupServiceHash();

  @$internal
  @override
  $ProviderElement<StructuredBackupService> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  StructuredBackupService create(Ref ref) {
    return structuredBackupService(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(StructuredBackupService value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<StructuredBackupService>(value),
    );
  }
}

String _$structuredBackupServiceHash() =>
    r'68a6893f1aedec393f4d8bf04db4293cf3b5317a';
