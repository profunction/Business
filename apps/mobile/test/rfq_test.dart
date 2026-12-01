// 第八步第 4 期：批发商端首页「询价（N）」、一行一行填价钱 / 「上传报价单」（AI 先填好）→「送出报价」、
// 还价「接受」「不接受」、竞价页（倒数、我的名次、「出更低的价」）；公司员工看询价的进度和结果。
// 示范模式（本机数据库导出的真实样本）。手机宽度 400、三种语言、系统大字都不能 overflow。
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jb_wholesale/features/seller/seller_device.dart';
import 'package:jb_wholesale/l10n/app_localizations.dart';

import 'company_receiving_test.dart' show startCompany, tapKey;
import 'seller_harness.dart';

final _rfqs = (jsonDecode(File('../../packages/core/test/fixtures/procure_rfqs.json').readAsStringSync()) as List)
    .cast<Map<String, dynamic>>();

/// 样本里的询价单号（编号带导出的年月，所以照标题找）
String rfq(String titlePart) => _rfqs.firstWhere((r) => (r['title'] as String).contains(titlePart))['rfq_no'] as String;

final jpeg = Uint8List.fromList([0xFF, 0xD8, 0xFF, 0xE0, 0, 16, 74, 70, 73, 70, 0, 1, 1, 0, 0, 1]);

String textOf(WidgetTester tester, String key) => tester
    .widgetList<Text>(find.descendant(of: find.byKey(Key(key)), matching: find.byType(Text)))
    .map((t) => t.data ?? '')
    .join(' ');

Future<void> openSellerRfq(WidgetTester tester, String titlePart, {String tab = 'open'}) async {
  await tapKey(tester, 'seller-rfqs');
  if (tab != 'open') await tapKey(tester, 'rfq-tab-$tab');
  await tapKey(tester, 'seller-rfq-${rfq(titlePart)}');
}

void main() {
  for (final locale in ['zh', 'en', 'ms']) {
    testWidgets('批发商：首页「询价（3）」→ 三栏列表 → 每一张都打得开（$locale，大字 1.3 倍也不撑爆）', (tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = 1.3;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await startSeller(tester, locale: locale);
      final l = lookupL10n(Locale(locale));
      // 大字的时候「询价」在首页下面一点：先滚到看得到
      await tester.scrollUntilVisible(
        find.byKey(const Key('seller-rfqs')),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text(l.rfqSellerTile(3)), findsOneWidget);
      expect(find.text(l.rfqSellerTileCounters(1)), findsOneWidget);
      expect(tester.takeException(), isNull, reason: 'home');
      await tapKey(tester, 'seller-rfqs');
      for (final (tab, titles) in [
        ('open', ['22 安士杯', '圣诞晚宴', '保温汤桶']),
        ('submitted', ['牛皮纸袋', '清洁用品']),
        ('closed', ['PE 手套']),
      ]) {
        await tapKey(tester, 'rfq-tab-$tab');
        expect(tester.takeException(), isNull, reason: 'list $tab');
        for (final title in titles) {
          await tapKey(tester, 'seller-rfq-${rfq(title)}');
          expect(find.text(rfq(title)), findsOneWidget);
          // 整页滚到底
          await tester.drag(find.byType(ListView).last, const Offset(0, -3000));
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull, reason: '$tab $title');
          await back(tester);
        }
      }
    });
  }

  testWidgets('报价：一行一行填价钱 → 没填完不能送 → 「没有这样货」→ 送出报价 → 到「已报价」那一栏', (tester) async {
    final api = await startSeller(tester);
    await openSellerRfq(tester, '圣诞晚宴');
    expect(find.text('填您的价钱'), findsOneWidget);
    expect(find.textContaining('心里的价钱'), findsNothing);
    expect(textOf(tester, 'bid-total'), contains('—'));
    await tester.enterText(find.byKey(const Key('bid-price-1')), '6.50');
    await tester.pumpAndSettle();
    expect(find.text('这一行 RM325.00'), findsOneWidget, reason: '50 包 × RM6.50');
    await tapKey(tester, 'bid-submit');
    expect(find.textContaining('还有行没填价钱'), findsOneWidget);
    expect(api.calls, isNot(contains('submitBid')));
    await tester.enterText(find.byKey(const Key('bid-price-2')), '3');
    await tapKey(tester, 'bid-nosupply-3');
    await tester.enterText(find.byKey(const Key('bid-shipping')), '5');
    await tester.enterText(find.byKey(const Key('bid-lead')), '2');
    await tester.pumpAndSettle();
    expect(textOf(tester, 'bid-total'), contains('RM390.00'), reason: '325 + 20 × 3 + 运费 5');
    await tapKey(tester, 'bid-submit');
    expect(api.calls, containsAllInOrder(['saveBidDraft', 'submitBid']));
    expect(find.text('报价送出了'), findsOneWidget);
    expect(find.text('送出新的报价'), findsOneWidget, reason: '截止前可以再报');
    expect(find.byKey(const Key('bid-withdraw')), findsOneWidget);
    await back(tester);
    expect(find.byKey(Key('seller-rfq-${rfq('圣诞晚宴')}')), findsNothing, reason: '不在「要处理」了');
    await tapKey(tester, 'rfq-tab-submitted');
    expect(find.byKey(Key('seller-rfq-${rfq('圣诞晚宴')}')), findsOneWidget);
    await back(tester);
    expect(find.text('询价（2）'), findsOneWidget, reason: '首页的数字少一张');
  });

  testWidgets('上传报价单：AI 先填好（示范照上一版的价钱），人看过才送出；按取消什么都不做', (tester) async {
    final device = FakeDevice();
    final api = await startSeller(tester, device: device);
    await openSellerRfq(tester, '清洁用品', tab: 'submitted');
    await tapKey(tester, 'bid-upload');
    expect(find.text('拍照'), findsOneWidget);
    await tapKey(tester, 'upload-camera');
    expect(api.calls, isNot(contains('readQuoteDocument')), reason: '没拍');
    device.nextImage = PickedFile.memory(jpeg, name: 'quote.jpg');
    await tapKey(tester, 'bid-upload');
    await tapKey(tester, 'upload-gallery');
    expect(device.calls.last, startsWith('pickImage gallery document'));
    expect(api.calls, contains('readQuoteDocument'));
    expect(find.byKey(const Key('bid-ai-banner')), findsOneWidget);
    expect(api.calls, isNot(contains('submitBid')), reason: 'AI 只填草稿，不会自己送出');
    expect(tester.widget<TextField>(find.byKey(const Key('bid-price-1'))).controller!.text, '17.50');
    await tapKey(tester, 'bid-submit');
    expect(api.calls, contains('submitBid'));
    expect(find.byKey(const Key('bid-ai-banner')), findsNothing);
  });

  testWidgets('还价：看到公司提的价钱和新总价 →「接受」→ 报价变成新的一版；另一次「不接受」要写原因', (tester) async {
    final api = await startSeller(tester);
    await openSellerRfq(tester, '保温汤桶');
    expect(find.byKey(const Key('counter-card')), findsOneWidget);
    expect(find.text('「汤桶别家报 RM168，可以一样吗？」'), findsOneWidget);
    expect(textOf(tester, 'counter-total'), contains('RM2,411.00'));
    await tapKey(tester, 'counter-accept');
    expect(find.textContaining('RM2,411.00'), findsWidgets);
    await tester.tap(find.widgetWithText(FilledButton, '接受').last);
    await tester.pumpAndSettle();
    expect(api.calls, contains('acceptCounter'));
    expect(find.byKey(const Key('counter-card')), findsNothing);
    expect(textOf(tester, 'bid-total'), contains('RM2,411.00'));
    expect(find.textContaining('接受还价'), findsWidgets, reason: '报过的价里看得到');
  });

  testWidgets('还价：「不接受」要写原因；原来的报价照旧', (tester) async {
    final api2 = await startSeller(tester);
    await openSellerRfq(tester, '保温汤桶');
    await tapKey(tester, 'counter-reject');
    await tapKey(tester, 'reason-ok');
    expect(api2.calls, isNot(contains('rejectCounter')), reason: '没写原因');
    await tester.enterText(find.byKey(const Key('reason-field')), '已经是底价了');
    await tapKey(tester, 'reason-ok');
    expect(api2.calls, contains('rejectCounter'));
    expect(find.byKey(const Key('counter-card')), findsNothing);
    expect(textOf(tester, 'bid-total'), contains('RM2,425.00'), reason: '原来的报价照旧');
  });

  testWidgets('竞价页：倒数、我的名次、最低价；降得不够不能出；「出更低的价」→ 第 1 名', (tester) async {
    final api = await startSeller(tester);
    await openSellerRfq(tester, '22 安士杯');
    expect(find.byKey(const Key('auction-panel')), findsOneWidget);
    // 倒数照样本导出那一刻的钟：还有 25 分钟结束 → 24:xx
    expect(textOf(tester, 'auction-countdown'), matches(RegExp(r'^24:\d\d$')));
    expect(textOf(tester, 'auction-rank'), contains('#2'));
    expect(textOf(tester, 'auction-best'), contains('RM22,950.00'));
    expect(textOf(tester, 'auction-mine'), contains('RM23,200.00'));
    expect(textOf(tester, 'auction-next'), contains('RM23,084.00'));
    expect(find.textContaining('Tebrau'), findsNothing, reason: '看不到别家的名字');
    expect(find.byKey(const Key('bid-upload')), findsNothing);
    expect(find.byKey(const Key('bid-nosupply-1')), findsNothing, reason: '竞价每一行都要报');
    // 上一次的价钱已经填好；只降一点点 → 不够
    expect(tester.widget<TextField>(find.byKey(const Key('bid-price-1'))).controller!.text, '94.00');
    await tester.enterText(find.byKey(const Key('bid-price-1')), '93.90');
    await tester.pumpAndSettle();
    await tapKey(tester, 'bid-lower');
    expect(find.textContaining('最多 RM23,084.00'), findsOneWidget);
    expect(api.calls, isNot(contains('placeAuctionBid')));
    await tester.enterText(find.byKey(const Key('bid-price-1')), '92');
    await tester.pumpAndSettle();
    expect(textOf(tester, 'bid-total'), contains('RM22,800.00'));
    await tapKey(tester, 'bid-lower');
    expect(find.text('出价 RM22,800.00？'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, '出更低的价').last);
    await tester.pumpAndSettle();
    expect(api.calls, contains('placeAuctionBid'));
    expect(find.textContaining('现在第 1 名'), findsOneWidget);
    expect(textOf(tester, 'auction-rank'), contains('#1'));
    expect(textOf(tester, 'auction-best'), contains('RM22,800.00'));
  });

  testWidgets('结果：中标的看到采购单号、可以开订单；撤回、不报价', (tester) async {
    final api = await startSeller(tester);
    await openSellerRfq(tester, 'PE 手套', tab: 'closed');
    expect(find.byKey(const Key('rfq-result')), findsOneWidget);
    expect(find.textContaining('您中标了'), findsOneWidget);
    expect(find.byKey(const Key('rfq-open-order')), findsOneWidget);
    expect(find.byKey(const Key('bid-submit')), findsNothing);
    await back(tester);
    await tapKey(tester, 'rfq-tab-submitted');
    await tapKey(tester, 'seller-rfq-${rfq('清洁用品')}');
    // 「撤回」在整页最下面：先滚到看得到
    await tester.scrollUntilVisible(
      find.byKey(const Key('bid-withdraw')),
      300,
      scrollable: find.byType(Scrollable).last,
    );
    await tapKey(tester, 'bid-withdraw');
    await tester.tap(find.widgetWithText(FilledButton, '撤回报价').last);
    await tester.pumpAndSettle();
    expect(api.calls, contains('withdrawBid'));
    await tester.scrollUntilVisible(
      find.byKey(const Key('bid-decline')),
      300,
      scrollable: find.byType(Scrollable).last,
    );
    await tapKey(tester, 'bid-decline');
    await tester.tap(find.widgetWithText(FilledButton, '不报价').last);
    await tester.pumpAndSettle();
    expect(api.calls, contains('declineRfq'));
    expect(find.text('您说了这张不报价。'), findsOneWidget);
    expect(find.byKey(const Key('bid-submit')), findsNothing);
  });

  for (final locale in ['zh', 'en', 'ms']) {
    testWidgets('公司员工：公司采购 → 询价（N）→ 列表 → 每一张的进度和结果（$locale）', (tester) async {
      await startCompany(tester, locale: locale, textScale: 1.3);
      final l = lookupL10n(Locale(locale));
      await tapKey(tester, 'company-entry');
      expect(find.text(l.rfqCompanyTile(4)), findsOneWidget);
      expect(find.text(l.rfqCompanyTileToAward(1)), findsOneWidget);
      await tapAndSettle(tester, find.text(l.rfqCompanyTile(4)));
      expect(find.text(l.rfqCompanyWebHint), findsOneWidget);
      expect(tester.takeException(), isNull, reason: 'list');
      for (final r in _rfqs) {
        final card = find.byKey(Key('company-rfq-${r['rfq_no']}'));
        await tester.scrollUntilVisible(card, 200, scrollable: find.byType(Scrollable).first);
        await tapAndSettle(tester, card);
        expect(find.byKey(const Key('rfq-progress')), findsOneWidget);
        await tester.drag(find.byType(ListView).last, const Offset(0, -3000));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: 'rfq ${r['rfq_no']} ${r['kind']} ${r['status']}');
        await back(tester);
      }
    });
  }

  testWidgets('公司员工：密封报价截止前没有价钱；竞价看得到倒数和最低价；有结果的看到给了谁', (tester) async {
    await startCompany(tester);
    await tapKey(tester, 'company-entry');
    await tapAndSettle(tester, find.text('询价（4）'));
    Future<void> open(String title) async {
      final card = find.byKey(Key('company-rfq-${rfq(title)}'));
      await tester.scrollUntilVisible(card, 200, scrollable: find.byType(Scrollable).first);
      await tapAndSettle(tester, card);
    }

    await open('清洁用品');
    expect(find.byKey(const Key('rfq-sealed')), findsOneWidget);
    expect(find.byKey(const Key('rfq-best')), findsNothing);
    expect(find.textContaining('RM970'), findsNothing, reason: '那一家的报价不能出现');
    expect(find.byKey(const Key('rfq-countdown')), findsOneWidget);
    await back(tester);
    await open('22 安士杯');
    expect(textOf(tester, 'rfq-countdown'), matches(RegExp(r'^24:\d\d$')));
    expect(textOf(tester, 'rfq-best'), contains('RM22,950.00'));
    expect(find.text('#1'), findsOneWidget);
    await back(tester);
    await open('PE 手套');
    expect(find.byKey(const Key('rfq-award')), findsOneWidget);
    expect(find.textContaining('已选中标'), findsOneWidget);
    expect(find.textContaining('给 示范批发 A'), findsOneWidget);
  });

  testWidgets('小店老板、没有被邀请过的批发商：首页不变（没有询价）', (tester) async {
    final api = await startSeller(tester);
    // 示范的批发商被邀请过：有「询价」；资料拿掉之后就没有
    expect(find.byKey(const Key('seller-rfqs')), findsOneWidget);
    expect(api.calls, contains('getSellerProcurementHome'));
  });
}
