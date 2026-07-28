import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:freerasp/freerasp.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'rasp_controller.g.dart';

const _watcherMail = String.fromEnvironment(
  'TALSEC_WATCHER_MAIL',
  defaultValue: 'you@example.com',
);
const _androidCertHashes = String.fromEnvironment(
  'TALSEC_ANDROID_CERT_HASHES',
  defaultValue: 'AOWtm7Nkhr/uXbBIM+rGRZHIuh1d4HzlgBk6uvQ1MFY=',
);

/// freeRASP 检测到的风险类型。低风险环境信号保留在设置页，高风险信号
/// 额外显示全局告警，但任何类型都不会触发退出或数据删除。
enum SecurityThreat {
  hooks,
  debugger,
  noPasscode,
  simulator,
  appIntegrity,
  obfuscation,
  deviceBinding,
  unofficialStore,
  privilegedAccess,
  secureHardwareUnavailable,
  systemVpn,
  developerMode,
  adbEnabled,
  malware,
  screenRecording,
  multipleInstances,
  insecureWifi,
  timeSpoofing,
  locationSpoofing,
  automation,
}

extension SecurityThreatSeverity on SecurityThreat {
  bool get isActionable => switch (this) {
    SecurityThreat.hooks ||
    SecurityThreat.appIntegrity ||
    SecurityThreat.deviceBinding ||
    SecurityThreat.privilegedAccess ||
    SecurityThreat.malware ||
    SecurityThreat.timeSpoofing ||
    SecurityThreat.locationSpoofing ||
    SecurityThreat.automation => true,
    _ => false,
  };
}

class RaspState {
  const RaspState({
    required this.isSupported,
    required this.isRunning,
    this.startFailed = false,
    this.detectedThreats = const {},
    this.acknowledgedThreats = const {},
  });

  final bool isSupported;
  final bool isRunning;
  final bool startFailed;
  final Set<SecurityThreat> detectedThreats;
  final Set<SecurityThreat> acknowledgedThreats;

  Set<SecurityThreat> get unacknowledgedActionableThreats => detectedThreats
      .where(
        (threat) =>
            threat.isActionable && !acknowledgedThreats.contains(threat),
      )
      .toSet();

  RaspState copyWith({
    bool? isSupported,
    bool? isRunning,
    bool? startFailed,
    Set<SecurityThreat>? detectedThreats,
    Set<SecurityThreat>? acknowledgedThreats,
  }) {
    return RaspState(
      isSupported: isSupported ?? this.isSupported,
      isRunning: isRunning ?? this.isRunning,
      startFailed: startFailed ?? this.startFailed,
      detectedThreats: detectedThreats ?? this.detectedThreats,
      acknowledgedThreats: acknowledgedThreats ?? this.acknowledgedThreats,
    );
  }
}

/// 启动 freeRASP 并把原生威胁回调转换成可展示的响应式状态。
@Riverpod(keepAlive: true)
class RaspController extends _$RaspController {
  final Set<SecurityThreat> _pendingThreats = {};

  @override
  Future<RaspState> build() async {
    if (kIsWeb ||
        (defaultTargetPlatform != TargetPlatform.android &&
            defaultTargetPlatform != TargetPlatform.iOS)) {
      return const RaspState(isSupported: false, isRunning: false);
    }

    final callback = ThreatCallback(
      onHooks: () => _record(SecurityThreat.hooks),
      onDebug: () => _record(SecurityThreat.debugger),
      onPasscode: () => _record(SecurityThreat.noPasscode),
      onSimulator: () => _record(SecurityThreat.simulator),
      onAppIntegrity: () => _record(SecurityThreat.appIntegrity),
      onObfuscationIssues: () => _record(SecurityThreat.obfuscation),
      onDeviceBinding: () => _record(SecurityThreat.deviceBinding),
      onUnofficialStore: () => _record(SecurityThreat.unofficialStore),
      onPrivilegedAccess: () => _record(SecurityThreat.privilegedAccess),
      onSecureHardwareNotAvailable: () =>
          _record(SecurityThreat.secureHardwareUnavailable),
      onSystemVPN: () => _record(SecurityThreat.systemVpn),
      onDevMode: () => _record(SecurityThreat.developerMode),
      onADBEnabled: () => _record(SecurityThreat.adbEnabled),
      onMalware: (_) => _record(SecurityThreat.malware),
      onScreenRecording: () => _record(SecurityThreat.screenRecording),
      onMultiInstance: () => _record(SecurityThreat.multipleInstances),
      onUnsecureWiFi: () => _record(SecurityThreat.insecureWifi),
      onTimeSpoofing: () => _record(SecurityThreat.timeSpoofing),
      onLocationSpoofing: () => _record(SecurityThreat.locationSpoofing),
      onAutomation: () => _record(SecurityThreat.automation),
    );

    try {
      await Talsec.instance.attachListener(callback);
      ref.onDispose(() => unawaited(Talsec.instance.detachListener()));
      await Talsec.instance.start(
        TalsecConfig(
          watcherMail: _watcherMail,
          isProd: kReleaseMode,
          killOnBypass: false,
          androidConfig: AndroidConfig(
            packageName: 'com.hhkkuu.accounting',
            signingCertHashes: _androidCertHashes
                .split(',')
                .map((hash) => hash.trim())
                .where((hash) => hash.isNotEmpty)
                .toList(),
          ),
          iosConfig: IOSConfig(
            bundleIds: const ['com.hhkkuu.accounting'],
            teamId: '6FRNWVUC4A',
          ),
        ),
      );
      return RaspState(
        isSupported: true,
        isRunning: true,
        detectedThreats: Set.unmodifiable(_pendingThreats),
      );
    } catch (_) {
      return RaspState(
        isSupported: true,
        isRunning: false,
        startFailed: true,
        detectedThreats: Set.unmodifiable(_pendingThreats),
      );
    }
  }

  /// 标记当前高风险告警已由用户查看；检测历史仍保留在设置页。
  void acknowledgeActionableThreats() {
    final current = state.value;
    if (current == null) {
      return;
    }
    state = AsyncData(
      current.copyWith(
        acknowledgedThreats: {
          ...current.acknowledgedThreats,
          ...current.unacknowledgedActionableThreats,
        },
      ),
    );
  }

  void _record(SecurityThreat threat) {
    if (kDebugMode &&
        {
          SecurityThreat.debugger,
          SecurityThreat.simulator,
          SecurityThreat.obfuscation,
          SecurityThreat.unofficialStore,
          SecurityThreat.developerMode,
          SecurityThreat.adbEnabled,
          SecurityThreat.automation,
        }.contains(threat)) {
      return;
    }
    _pendingThreats.add(threat);
    final current = state.value;
    if (current == null) {
      return;
    }
    state = AsyncData(
      current.copyWith(
        detectedThreats: Set.unmodifiable({...current.detectedThreats, threat}),
      ),
    );
  }
}
