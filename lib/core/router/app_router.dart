import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/app_shell.dart';
import '../../features/accounts/presentation/account_management_page.dart';
import '../../features/accounts/presentation/balance_adjustment_history_page.dart';
import '../../features/auth/application/auth_controller.dart';
import '../../features/auth/presentation/login_page.dart';
import '../../features/budgets/presentation/budget_page.dart';
import '../../features/households/presentation/family_page.dart';
import '../../features/planning/presentation/planning_page.dart';
import '../../features/reports/presentation/reports_page.dart';
import '../../features/settings/presentation/category_management_page.dart';
import '../../features/settings/presentation/csv_transfer_page.dart';
import '../../features/settings/presentation/excel_export_page.dart';
import '../../features/settings/presentation/settings_page.dart';
import '../../features/sync/presentation/sync_status_page.dart';
import '../../features/transactions/presentation/home_page.dart';

abstract final class AppRoutes {
  static const login = '/login';
  static const home = '/home';
  static const reports = '/reports';
  static const budget = '/budget';
  static const family = '/family';
  static const settings = '/settings';
  static const categoryManagement = '/settings/categories';
  static const accountManagement = '/settings/accounts';
  static const balanceAdjustmentHistory = '/settings/accounts/history';
  static const csvTransfer = '/settings/csv-transfer';
  static const excelExport = '/settings/excel-export';
  static const planning = '/settings/planning';
  static const syncStatus = '/settings/sync';
}

/// 登录态守卫：未登录访问非 /login 路由会被打回登录页，已登录访问 /login
/// 会被直接送去首页，让浏览器刷新/重新打开 App 后的行为和真实登录一样
/// 持久，而不是每次都要重新走一遍登录流程。
final appRouterProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    initialLocation: AppRoutes.login,
    redirect: (context, state) async {
      final session = await ref.read(authControllerProvider.future);
      final loggedIn = session != null;
      final loggingIn = state.matchedLocation == AppRoutes.login;
      if (!loggedIn && !loggingIn) return AppRoutes.login;
      if (loggedIn && loggingIn) return AppRoutes.home;
      return null;
    },
    routes: [
      GoRoute(
        path: AppRoutes.login,
        builder: (context, state) => const LoginPage(),
      ),
      ShellRoute(
        builder: (context, state, child) => AppShell(child: child),
        routes: [
          GoRoute(
            path: AppRoutes.home,
            builder: (context, state) => const HomePage(),
          ),
          GoRoute(
            path: AppRoutes.reports,
            builder: (context, state) => const ReportsPage(),
          ),
          GoRoute(
            path: AppRoutes.budget,
            builder: (context, state) => const BudgetPage(),
          ),
          GoRoute(
            path: AppRoutes.family,
            builder: (context, state) => const FamilyPage(),
          ),
        ],
      ),
      GoRoute(
        path: AppRoutes.settings,
        builder: (context, state) => const SettingsPage(),
      ),
      GoRoute(
        path: AppRoutes.categoryManagement,
        builder: (context, state) => const CategoryManagementPage(),
      ),
      GoRoute(
        path: AppRoutes.accountManagement,
        builder: (context, state) => const AccountManagementPage(),
      ),
      GoRoute(
        path: AppRoutes.balanceAdjustmentHistory,
        builder: (context, state) => const BalanceAdjustmentHistoryPage(),
      ),
      GoRoute(
        path: AppRoutes.csvTransfer,
        builder: (context, state) => const CsvTransferPage(),
      ),
      GoRoute(
        path: AppRoutes.excelExport,
        builder: (context, state) => const ExcelExportPage(),
      ),
      GoRoute(
        path: AppRoutes.planning,
        builder: (context, state) => PlanningPage(
          initialTab: state.uri.queryParameters['tab'] == 'rules' ? 1 : 0,
        ),
      ),
      GoRoute(
        path: AppRoutes.syncStatus,
        builder: (context, state) => const SyncStatusPage(),
      ),
    ],
  );
});
