import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:accounting/app/app.dart' show kDesignSize;
import 'package:accounting/core/theme/app_theme.dart';

void main() {
  Future<void> pumpScaffold(WidgetTester tester, Key fabKey) {
    return tester.pumpWidget(
      ScreenUtilInit(
        designSize: kDesignSize,
        builder: (context, child) => MaterialApp(
          theme: AppTheme.light(),
          home: Scaffold(
            floatingActionButton: FloatingActionButton(
              key: fabKey,
              onPressed: () {},
              child: const Icon(Icons.add),
            ),
            floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
            bottomNavigationBar: BottomAppBar(
              shape: const CircularNotchedRectangle(),
              child: const SizedBox(height: 64),
            ),
            body: const SizedBox.expand(),
          ),
        ),
      ),
    );
  }

  testWidgets('显示 SnackBar 时不会把 centerDocked 悬浮按钮顶上去', (tester) async {
    const fabKey = Key('fab');
    await pumpScaffold(tester, fabKey);
    await tester.pumpAndSettle();
    final beforeY = tester.getTopLeft(find.byKey(fabKey)).dy;

    ScaffoldMessenger.of(tester.element(find.byType(Scaffold))).showSnackBar(
      const SnackBar(content: Text('已保存这笔记账')),
    );
    await tester.pumpAndSettle();

    final afterY = tester.getTopLeft(find.byKey(fabKey)).dy;
    expect(afterY, beforeY);
  });
}
