// 第八步第 1 期：App 认得公司员工（只显示，没有新功能）。公司方案不在 App 卖：不叫人去哪里付钱。
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jb_wholesale/app/providers.dart';
import 'package:jb_wholesale/demo/demo_api.dart';
import 'package:jb_wholesale/demo/demo_session.dart';
import 'package:jb_wholesale/l10n/app_localizations.dart';
import 'package:jb_wholesale/main.dart';
import 'package:jb_wholesale/widgets/company_card.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wholesale_core/wholesale_core.dart';

void main() {
  final context = MyContext.fromJson(
    jsonDecode(File('../../packages/core/test/fixtures/procure_my_context.json').readAsStringSync())
        as Map<String, dynamic>,
  );

  for (final lang in ['zh', 'en', 'ms']) {
    testWidgets('公司成员卡片（$lang，400 宽）', (tester) async {
      tester.view.physicalSize = const Size(400, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          locale: Locale(lang),
          supportedLocales: L10n.supportedLocales,
          localizationsDelegates: const [
            L10n.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          home: Scaffold(body: CompanyMembershipCard(companies: context.companies)),
        ),
      );
      await tester.pumpAndSettle();
      final l = lookupL10n(Locale(lang));
      expect(find.text('Grand Hotel Johor Bahru'), findsOneWidget);
      expect(find.textContaining(l.companyRoleFinance), findsOneWidget);
      expect(find.text(l.companyPlanManaged), findsOneWidget);
      final all = tester.widgetList<Text>(find.byType(Text)).map((t) => t.data ?? '').join(' ');
      expect(
        all,
        isNot(matches(RegExp(r'付款|网页|http|pay online|website|bayar dalam talian|laman web', caseSensitive: false))),
      );
      expect(tester.takeException(), isNull);
    });
  }

  // 整个 App（示范模式）：公司员工登录后认得是哪家公司；小店老板的画面完全不变
  Future<void> start(WidgetTester tester, {bool company = true, bool newUser = false}) async {
    await tester.binding.setSurfaceSize(const Size(400, 860));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    SharedPreferences.setMockInitialValues({'locale': 'zh'});
    final prefs = await SharedPreferences.getInstance();
    final api = DemoApi(newUser: newUser, companyStaff: company);
    final session = DemoSession(api: api, prefs: prefs);
    await tester.pumpWidget(
      ProviderScope(
        retry: (_, _) => null,
        overrides: [apiProvider.overrideWithValue(api), sessionProvider.overrideWith((ref) => session)],
        child: WholesaleApp(session: session),
      ),
    );
    await tester.pumpAndSettle();
  }

  final payWords = RegExp(r'付款|网页|http', caseSensitive: false);

  testWidgets('公司员工（没有小店）：开店页显示「我的公司」、角色、方案由贵公司管理，没有付款的字', (tester) async {
    await start(tester, newUser: true);
    expect(find.text('我的公司'), findsOneWidget);
    expect(find.text('Grand Hotel Johor Bahru'), findsOneWidget);
    expect(find.textContaining('管理员'), findsOneWidget);
    expect(find.text('方案由贵公司管理'), findsOneWidget);
    expect(find.text('你的店叫什么名字？'), findsOneWidget, reason: '照样可以开自己的小店');
    final all = tester.widgetList<Text>(find.byType(Text)).map((t) => t.data ?? '').join(' ');
    expect(all, isNot(matches(payWords)));
    expect(tester.takeException(), isNull);
  });

  testWidgets('公司员工（也有小店）：「我的」页有「我的公司」；小店老板没有', (tester) async {
    await start(tester);
    await tester.tap(find.byKey(const Key('nav-me')));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.byKey(const Key('company-card')),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('我的公司'), findsOneWidget);
    expect(find.text('方案由贵公司管理'), findsOneWidget);
    expect(
      find.descendant(of: find.byKey(const Key('company-card')), matching: find.byType(ButtonStyleButton)),
      findsNothing,
      reason: '公司方案不在 App 卖：卡片里没有任何按钮',
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('小店老板：没有「我的公司」', (tester) async {
    await start(tester, company: false);
    await tester.tap(find.byKey(const Key('nav-me')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('company-card')), findsNothing);
    expect(find.text('我的公司'), findsNothing);
  });
}
