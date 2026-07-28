// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'household_controller.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// 家庭空间的响应式编排层。没有 Firebase/云 UID 时返回 `null`，不会影响
/// 本地个人账本；所有成员权限与事务校验由 Repository 和 Rules 双重执行。

@ProviderFor(HouseholdController)
final householdControllerProvider = HouseholdControllerProvider._();

/// 家庭空间的响应式编排层。没有 Firebase/云 UID 时返回 `null`，不会影响
/// 本地个人账本；所有成员权限与事务校验由 Repository 和 Rules 双重执行。
final class HouseholdControllerProvider
    extends $StreamNotifierProvider<HouseholdController, HouseholdSnapshot?> {
  /// 家庭空间的响应式编排层。没有 Firebase/云 UID 时返回 `null`，不会影响
  /// 本地个人账本；所有成员权限与事务校验由 Repository 和 Rules 双重执行。
  HouseholdControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'householdControllerProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$householdControllerHash();

  @$internal
  @override
  HouseholdController create() => HouseholdController();
}

String _$householdControllerHash() =>
    r'0cbd2d0fade99e346f777db49acf2e670b2322b1';

/// 家庭空间的响应式编排层。没有 Firebase/云 UID 时返回 `null`，不会影响
/// 本地个人账本；所有成员权限与事务校验由 Repository 和 Rules 双重执行。

abstract class _$HouseholdController
    extends $StreamNotifier<HouseholdSnapshot?> {
  Stream<HouseholdSnapshot?> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref =
        this.ref as $Ref<AsyncValue<HouseholdSnapshot?>, HouseholdSnapshot?>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<HouseholdSnapshot?>, HouseholdSnapshot?>,
              AsyncValue<HouseholdSnapshot?>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
