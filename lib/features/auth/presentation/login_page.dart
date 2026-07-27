import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';

import '../../../core/router/app_router.dart';
import '../../../core/theme/app_theme.dart';
import '../application/auth_controller.dart';
import '../data/firebase_auth_repository.dart' show demoLoginEmail, demoLoginPassword;

/// 登录页，对齐低保真原型的 #auth 区块：邮箱密码 + 第三方登录 + 先离线使用。
/// 所有按钮都调用真实的 AuthController 方法；Firebase 项目配置好之前，
/// 除了邮箱登录的 demo 测试账号(见 AuthController)和"先离线使用"会真正
/// 产生一个可持久化的会话外，其余渠道点击后会看到清晰的失败提示，而不是
/// 静默无反应或崩溃。
class LoginPage extends ConsumerStatefulWidget {
  const LoginPage({super.key});

  @override
  ConsumerState<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends ConsumerState<LoginPage> {
  // 默认预填 demo 测试账号，仅 debug 构建：打开页面直接点"登录"就能用。
  // release 构建里 AuthRepository 已经不认这个账号了(kDebugMode 门禁)，
  // 这里预填了也只会导致一次注定失败的真实 Firebase 调用，所以不填。
  final _emailController = TextEditingController(text: kDebugMode ? demoLoginEmail : null);
  final _passwordController = TextEditingController(text: kDebugMode ? demoLoginPassword : null);
  bool _busy = false;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _run(Future<void> Function() action) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await action();
      if (mounted) context.go(AppRoutes.home);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('登录失败：$e')),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _signInWithEmail() async {
    await _run(() => ref
        .read(authControllerProvider.notifier)
        .signInWithEmail(_emailController.text.trim(), _passwordController.text));
  }

  Future<void> _useOffline() => _run(() => ref.read(authControllerProvider.notifier).signInAsGuest());

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(24.w, 48.h, 24.w, 24.h),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 58.w,
                height: 58.w,
                decoration: BoxDecoration(
                  color: AppColors.ink,
                  borderRadius: BorderRadius.circular(18.r),
                ),
                alignment: Alignment.center,
                child: Text('¥',
                    style: TextStyle(color: Colors.white, fontSize: 28.sp, fontWeight: FontWeight.w700)),
              ),
              SizedBox(height: 20.h),
              Text('欢迎回来', style: TextStyle(fontSize: 28.sp, fontWeight: FontWeight.w700)),
              SizedBox(height: 8.h),
              Text('记录自己的生活，也可以和家人、朋友一起记。',
                  style: TextStyle(color: AppColors.muted, fontSize: 14.sp)),
              SizedBox(height: 24.h),
              TextField(
                controller: _emailController,
                keyboardType: TextInputType.emailAddress,
                style: TextStyle(fontSize: 14.sp),
                decoration: const InputDecoration(
                  labelText: '邮箱',
                  hintText: 'you@example.com',
                  border: OutlineInputBorder(),
                ),
              ),
              SizedBox(height: 12.h),
              TextField(
                controller: _passwordController,
                obscureText: true,
                style: TextStyle(fontSize: 14.sp),
                decoration: const InputDecoration(
                  labelText: '密码',
                  hintText: '至少 8 位',
                  border: OutlineInputBorder(),
                ),
              ),
              SizedBox(height: 8.h),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  TextButton(onPressed: () {}, child: Text('忘记密码？', style: TextStyle(fontSize: 14.sp))),
                  Text('登录即表示同意隐私政策',
                      style: TextStyle(color: AppColors.muted, fontSize: 12.sp)),
                ],
              ),
              SizedBox(height: 8.h),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: _busy ? null : _signInWithEmail,
                  child: Text('登录', style: TextStyle(fontSize: 14.sp)),
                ),
              ),
              if (kDebugMode) ...[
                SizedBox(height: 6.h),
                Text('已预填测试账号，直接点"登录"即可（仅 debug 构建可用）',
                    style: TextStyle(color: AppColors.muted, fontSize: 12.sp)),
              ],
              SizedBox(height: 20.h),
              Row(
                children: [
                  const Expanded(child: Divider()),
                  Padding(
                    padding: EdgeInsets.symmetric(horizontal: 10.w),
                    child: Text('其他方式', style: TextStyle(color: AppColors.muted, fontSize: 12.sp)),
                  ),
                  const Expanded(child: Divider()),
                ],
              ),
              SizedBox(height: 14.h),
              Wrap(
                spacing: 10.w,
                runSpacing: 10.h,
                children: [
                  _ProviderButton(
                    label: 'Apple',
                    onPressed: _busy
                        ? null
                        : () => _run(() => ref.read(authControllerProvider.notifier).signInWithApple()),
                  ),
                  _ProviderButton(
                    label: 'Google',
                    onPressed: _busy
                        ? null
                        : () => _run(() => ref.read(authControllerProvider.notifier).signInWithGoogle()),
                  ),
                  _ProviderButton(
                    label: 'Facebook',
                    onPressed: _busy
                        ? null
                        : () =>
                            _run(() => ref.read(authControllerProvider.notifier).signInWithFacebook()),
                  ),
                  _ProviderButton(
                    label: 'X',
                    onPressed: _busy
                        ? null
                        : () => _run(() => ref.read(authControllerProvider.notifier).signInWithX()),
                  ),
                  _ProviderButton(
                    label: '微信',
                    onPressed: _busy
                        ? null
                        : () =>
                            _run(() => ref.read(authControllerProvider.notifier).signInWithWeChat()),
                  ),
                ],
              ),
              SizedBox(height: 14.h),
              SizedBox(
                width: double.infinity,
                child: FilledButton.tonal(
                  onPressed: _busy ? null : _useOffline,
                  child: Text('先离线使用', style: TextStyle(fontSize: 14.sp)),
                ),
              ),
              SizedBox(height: 24.h),
              Center(
                child: Text('已有账号？登录后可跨设备同步个人与共享账本',
                    style: TextStyle(color: AppColors.muted, fontSize: 12.sp)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ProviderButton extends StatelessWidget {
  const _ProviderButton({required this.label, required this.onPressed});
  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return OutlinedButton(onPressed: onPressed, child: Text(label, style: TextStyle(fontSize: 14.sp)));
  }
}
