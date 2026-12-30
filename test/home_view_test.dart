import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tunebox/ui/home_view.dart';
import 'package:tunebox/ui/theme.dart';

void main() {
  HomeView home({
    bool expert = false,
    VoidCallback? onExpert,
    ValueChanged<int>? onGoTab,
  }) {
    return HomeView(
      appDir: r'C:\tmp',
      states: const [],
      expert: expert,
      onGoTab: onGoTab ?? (_) {},
      onExpert: onExpert ?? () {},
    );
  }

  Widget wrap(Widget child) => MaterialApp(
        theme: buildDarkTheme(),
        home: Scaffold(body: child),
      );

  testWidgets('简单模式：点击「进入专家模式」触发回调', (tester) async {
    tester.view.physicalSize = const Size(1600, 1100);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    var expertTapped = 0;
    await tester.pumpWidget(wrap(home(onExpert: () => expertTapped++)));
    await tester.pump();

    final btn = find.text('进入专家模式');
    expect(btn, findsOneWidget);
    await tester.ensureVisible(btn);
    await tester.tap(btn);
    await tester.pump();
    expect(expertTapped, 1);
  });

  testWidgets('专家模式：卡片显示已开启，按钮跳转进阶调优', (tester) async {
    tester.view.physicalSize = const Size(1600, 1100);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    var tab = -1;
    await tester.pumpWidget(wrap(home(expert: true, onGoTab: (i) => tab = i)));
    await tester.pump();

    expect(find.text('专家模式已开启'), findsOneWidget);
    expect(find.text('进入专家模式'), findsNothing);
    final btn = find.text('打开进阶调优');
    await tester.ensureVisible(btn);
    await tester.tap(btn);
    await tester.pump();
    expect(tab, 4);
  });
}
