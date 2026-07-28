import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart' as fb;
import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter_facebook_auth/flutter_facebook_auth.dart';
import 'package:fluwx/fluwx.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sign_in_with_apple/sign_in_with_apple.dart';

import '../domain/auth_repository.dart';
import '../domain/auth_session.dart';

/// 公开给 LoginPage 用于预填输入框，两边共用同一份常量，避免各自硬编码走偏。
const demoLoginEmail = 'demo@example.com';
const demoLoginPassword = 'demo1234';
const _demoSessionPrefsKey = 'auth.demo_session_email';
const _guestSessionPrefsKey = 'auth.guest_session';

/// [AuthRepository] 的具体实现：Firebase Auth + 本地 SharedPreferences
/// (demo/访客会话持久化)。
///
/// `currentSession()` 只读本地 SharedPreferences，不触碰 FirebaseAuth：
/// Firebase 项目还没跑 `flutterfire configure`，一旦在这里访问
/// FirebaseAuth.instance 会导致整个 App 启动即崩。真正的 Firebase 调用
/// 只发生在用户主动点击各登录按钮之后。
class FirebaseAuthRepository implements AuthRepository {
  bool _googleInitialized = false;

  /// 读取本地已持久化的会话(demo 或访客)，用于 App 启动/路由守卫判断是否已登录。
  @override
  Future<AuthSession?> currentSession() async {
    final prefs = await SharedPreferences.getInstance();
    final demoEmail = prefs.getString(_demoSessionPrefsKey);
    if (demoEmail != null) {
      return AuthSession(label: demoEmail, email: demoEmail, isDemo: true);
    }
    if (prefs.getBool(_guestSessionPrefsKey) ?? false) {
      return const AuthSession(label: '', isAnonymous: true);
    }
    return null;
  }

  /// 把 Firebase 的 `User` 转成对外统一的 [AuthSession]。匿名或未知用户不在
  /// data 层固化展示文案，由 presentation 层按当前语言生成；真实用户优先使用
  /// 邮箱，没有邮箱时再退到显示名或 uid。
  AuthSession _fromFirebaseUser(fb.User? user) {
    if (user == null) {
      return const AuthSession(label: '');
    }
    if (user.isAnonymous) {
      return const AuthSession(label: '', isAnonymous: true);
    }
    return AuthSession(
      label: user.email ?? user.displayName ?? user.uid,
      email: user.email,
    );
  }

  /// "先离线使用"：产生一个纯本地、不依赖任何网络请求的访客会话。
  /// 离线优先的第一天体验不应该被一次云端匿名登录的网络往返卡住。
  /// 等 Firebase 配置好后，这里再升级成绑定真实匿名 UID 并 link 到
  /// 正式账号(见 docs/architecture.md 5.1 节)，目前只做本地标记。
  @override
  Future<AuthSession> signInAsGuest() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_guestSessionPrefsKey, true);
    return const AuthSession(label: '', isAnonymous: true);
  }

  /// 走真实 Firebase 的匿名登录(需要 Firebase 已配置)。当前"先离线使用"
  /// 走的是 [signInAsGuest] 这个纯本地版本，这个方法留给以后升级用。
  @override
  Future<AuthSession> signInAnonymously() async {
    final credential = await fb.FirebaseAuth.instance.signInAnonymously();
    return _fromFirebaseUser(credential.user);
  }

  /// SHORTCUT：邮箱密码额外接受一个本地测试账号(demo@example.com / demo1234)，
  /// 绕过尚未配置的 Firebase 直接产生一个持久化的会话，仅用于开发期联调 UI。
  /// 只在 `kDebugMode` 下生效，release 构建里这个分支必须走不通，不能让
  /// 默认测试账号留在正式包里当后门。
  /// 触发条件：`flutterfire configure` 完成、真实邮箱登录可用后整段移除。
  @override
  Future<AuthSession> signInWithEmail(String email, String password) async {
    if (kDebugMode &&
        email == demoLoginEmail &&
        password == demoLoginPassword) {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_demoSessionPrefsKey, email);
      return AuthSession(label: email, email: email, isDemo: true);
    }
    final credential = await fb.FirebaseAuth.instance
        .signInWithEmailAndPassword(email: email, password: password);
    return _fromFirebaseUser(credential.user);
  }

  /// Google 登录。`GoogleSignIn.instance.initialize()` 官方要求全局只调一次
  /// 且必须 await 完成后才能调用其他方法，所以用 [_googleInitialized] 挡重复初始化。
  @override
  Future<AuthSession> signInWithGoogle() async {
    if (!_googleInitialized) {
      await GoogleSignIn.instance.initialize();
      _googleInitialized = true;
    }
    final account = await GoogleSignIn.instance.authenticate();
    final idToken = account.authentication.idToken;
    final credential = fb.GoogleAuthProvider.credential(idToken: idToken);
    final userCredential = await fb.FirebaseAuth.instance.signInWithCredential(
      credential,
    );
    return _fromFirebaseUser(userCredential.user);
  }

  /// Apple 登录：拿 Apple 原生弹窗返回的 identityToken 换成 Firebase 凭据。
  @override
  Future<AuthSession> signInWithApple() async {
    final appleCredential = await SignInWithApple.getAppleIDCredential(
      scopes: [AppleIDAuthorizationScopes.email],
    );
    final credential = fb.OAuthProvider('apple.com').credential(
      idToken: appleCredential.identityToken,
      accessToken: appleCredential.authorizationCode,
    );
    final userCredential = await fb.FirebaseAuth.instance.signInWithCredential(
      credential,
    );
    return _fromFirebaseUser(userCredential.user);
  }

  /// Facebook 登录：SDK 的 `login()` 失败/取消时不抛异常而是返回状态码，
  /// 这里主动转成异常，交给上层统一的失败提示流程处理。
  @override
  Future<AuthSession> signInWithFacebook() async {
    final result = await FacebookAuth.instance.login();
    final accessToken = result.accessToken;
    if (result.status != LoginStatus.success || accessToken == null) {
      throw StateError(result.message ?? 'Facebook 登录未完成');
    }
    final credential = fb.FacebookAuthProvider.credential(
      accessToken.tokenString,
    );
    final userCredential = await fb.FirebaseAuth.instance.signInWithCredential(
      credential,
    );
    return _fromFirebaseUser(userCredential.user);
  }

  /// X(Twitter) 登录：firebase_auth 内置的 `TwitterAuthProvider` 自己处理
  /// 浏览器授权跳转，不需要额外接第三方 SDK。
  @override
  Future<AuthSession> signInWithX() async {
    final userCredential = await fb.FirebaseAuth.instance.signInWithProvider(
      fb.TwitterAuthProvider(),
    );
    return _fromFirebaseUser(userCredential.user);
  }

  /// 微信登录：拿到 WeChat 返回的 code 后，交给 Cloud Function 铸造
  /// Firebase custom token（见 docs/architecture.md 3.3 节）。
  /// 这个 Cloud Function 还没有部署，调用前两步(微信 AppID 未注册、
  /// Cloud Function 未部署)都会先失败，这是当前项目状态下的预期行为。
  @override
  Future<AuthSession> signInWithWeChat() async {
    final fluwx = Fluwx();
    final completer = Completer<WeChatAuthResponse>();
    final cancelable = fluwx.addSubscriber((response) {
      if (response is WeChatAuthResponse && !completer.isCompleted) {
        completer.complete(response);
      }
    });
    try {
      final launched = await fluwx.authBy(
        which: NormalAuth(scope: 'snsapi_userinfo'),
      );
      if (!launched) {
        throw StateError('无法拉起微信授权，请确认已安装微信且已调用 registerApi');
      }
      final response = await completer.future.timeout(
        const Duration(minutes: 2),
      );
      if (!response.isSuccessful || response.code == null) {
        throw StateError(response.errStr ?? '微信授权被取消或失败');
      }
      // TODO: 调用 cloud_functions 的 mintWeChatCustomToken，Cloud Function 部署后接通。
      throw UnimplementedError(
        '微信登录的 Cloud Function 尚未部署，见 CLAUDE.md/AGENTS.md',
      );
    } finally {
      cancelable.cancel();
    }
  }

  /// 清掉本地 demo/访客会话标记，并尽力退出 Firebase 会话(未配置 Firebase
  /// 时会抛错，这里吞掉，本地标记已经清了，退出的目的已经达到)。
  @override
  Future<void> signOut() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_demoSessionPrefsKey);
    await prefs.remove(_guestSessionPrefsKey);
    try {
      await fb.FirebaseAuth.instance.signOut();
    } catch (_) {
      // Firebase 未配置时 signOut 会抛错，忽略，本地 demo 会话已经清掉了。
    }
  }
}
