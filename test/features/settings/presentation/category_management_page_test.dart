import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:accounting/app/app.dart' show kDesignSize;
import 'package:accounting/core/categories/data/in_memory_category_repository.dart';
import 'package:accounting/core/categories/domain/category_repository.dart';
import 'package:accounting/core/di/service_locator.dart';
import 'package:accounting/features/settings/presentation/category_management_page.dart';
import 'package:accounting/l10n/app_localizations.dart';

Future<void> _pumpPage(WidgetTester tester) async {
  tester.view.physicalSize = const Size(1200, 2400);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    ProviderScope(
      child: MaterialApp(
        locale: const Locale('zh'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: ScreenUtilInit(
          designSize: kDesignSize,
          builder: (context, child) => const CategoryManagementPage(),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Finder _inDialog(String text) =>
    find.descendant(of: find.byType(AlertDialog), matching: find.text(text));

void main() {
  setUp(() {
    getIt.registerLazySingleton<CategoryRepository>(() => InMemoryCategoryRepository());
  });

  tearDown(() => getIt.reset());

  testWidgets('新增一级分类后出现在分类列表中', (tester) async {
    await _pumpPage(tester);

    await tester.tap(find.text('+ 一级分类'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), '测试新分类');
    await tester.tap(_inDialog('添加'));
    await tester.pumpAndSettle();

    expect(find.text('测试新分类'), findsOneWidget);
  });

  testWidgets('非编辑态不显示删除入口，点击编辑后删除一级分类会从列表中移除', (tester) async {
    await _pumpPage(tester);

    expect(find.byIcon(Icons.remove_circle), findsNothing);

    // 编辑态下抖动动画是无限 repeat 的，pumpAndSettle 永远不会"稳定"，
    // 进入编辑态之后一律用 pump() 手动推进帧，不用 pumpAndSettle。
    await tester.tap(find.text('编辑'));
    await tester.pump();

    await tester.tap(
      find.descendant(
        of: find.ancestor(of: find.text('食品酒水'), matching: find.byType(Stack)).first,
        matching: find.byIcon(Icons.remove_circle),
      ),
    );
    await tester.pump();
    await tester.tap(_inDialog('删除'));
    await tester.pump();

    expect(find.text('食品酒水'), findsNothing);
  });

  testWidgets('新增二级分类后出现在子分类列表中', (tester) async {
    await _pumpPage(tester);

    await tester.tap(find.text('+ 二级分类'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), '测试子分类');
    await tester.tap(_inDialog('添加'));
    await tester.pumpAndSettle();

    expect(find.text('测试子分类'), findsOneWidget);
  });

  testWidgets('非编辑态不显示删除入口，点击编辑后删除二级分类会从子分类列表中移除', (tester) async {
    await _pumpPage(tester);

    expect(find.byIcon(Icons.cancel), findsNothing);

    await tester.tap(find.text('编辑'));
    await tester.pump();

    await tester.tap(
      find.descendant(
        of: find.ancestor(of: find.text('水果零食'), matching: find.byType(Chip)),
        matching: find.byIcon(Icons.cancel),
      ),
    );
    await tester.pump();
    await tester.tap(_inDialog('删除'));
    await tester.pump();

    expect(find.text('水果零食'), findsNothing);
  });
}
