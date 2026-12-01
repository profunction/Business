// 第八步第 4 期：询价（列表、建立、邀请、发出）、报价比较、还价、选中标、竞价实时看板。
// 示范模式（本机数据库导出的真实样本），电脑（1280）和手机（400）宽度、三种语言都不能 overflow。
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jb_procure/app/router.dart';
import 'package:jb_procure/features/rfq/rfq_edit_page.dart';

import 'harness.dart';

final _rfqs = (jsonDecode(File('../../packages/core/test/fixtures/procure_rfqs.json').readAsStringSync()) as List)
    .cast<Map<String, dynamic>>();

/// 样本里的询价单号（编号带导出的年月，所以照标题找）
String rfq(String titlePart) => _rfqs.firstWhere((r) => (r['title'] as String).contains(titlePart))['rfq_no'] as String;

Future<void> openRfq(WidgetTester tester, String titlePart) async {
  await goTo(tester, 'rfqs');
  await tapKey(tester, 'open-${rfq(titlePart)}');
}

void main() {
  test('询价的网址可以直接开；马来西亚时间的输入', () {
    expect(safeReturnTarget('/rfqs'), '/rfqs');
    expect(safeReturnTarget('/rfqs/new'), '/rfqs/new');
    expect(safeReturnTarget('/rfqs/abc-1'), '/rfqs/abc-1');
    expect(safeReturnTarget('/rfqs/abc-1/edit'), '/rfqs/abc-1/edit');
    expect(safeReturnTarget('/rfqs/abc-1/x'), '/home');
    expect(parseMyt('2026-12-05 17:00'), DateTime.utc(2026, 12, 5, 9));
    expect(parseMyt('2026-12-05 00:30'), DateTime.utc(2026, 12, 4, 16, 30));
    expect(parseMyt('5/12/2026 5pm'), isNull);
    expect(parseMyt('2026-13-05 17:00'), isNull);
    expect(parseDay('2026-12-09'), DateTime(2026, 12, 9));
    expect(parseDay('tomorrow'), isNull);
  });

  for (final size in [desktop, phone]) {
    for (final locale in ['zh', 'en', 'ms']) {
      final w = size.width.toInt();
      testWidgets('询价的页面都打得开、不 overflow（$w 宽，$locale）', (tester) async {
        await pumpProcure(tester, size: size, locale: locale);
        await goTo(tester, 'rfqs');
        expect(find.byKey(const Key('rfq-list')), findsOneWidget);
        expect(tester.takeException(), isNull, reason: 'list');
        // 每一张询价的详情（草稿、开着、密封、竞价、截止、已选中标）
        for (final r in _rfqs) {
          await goTo(tester, 'rfqs');
          await tapKey(tester, 'open-${r['rfq_no']}');
          expect(find.byKey(const Key('rfq-lines')), findsOneWidget);
          expect(tester.takeException(), isNull, reason: 'rfq ${r['rfq_no']} ${r['kind']} ${r['status']}');
        }
        // 比较表：一键选、还价的对话框
        await openRfq(tester, '保温汤桶');
        await tapKey(tester, 'pick-split');
        expect(tester.takeException(), isNull, reason: 'picked');
        await tapKey(tester, 'counter-2');
        expect(find.byKey(const Key('counter-send')), findsOneWidget);
        expect(tester.takeException(), isNull, reason: 'counter dialog');
        await tapKey(tester, 'counter-cancel');
        // 建立的表格（竞价的栏位最多）
        await goTo(tester, 'rfqs');
        await scrollTop(tester);
        await tapKey(tester, 'rfq-new');
        await tapKey(tester, 'rfq-kind-reverseAuction');
        expect(find.byKey(const Key('rfq-starts')), findsOneWidget);
        await tapKey(tester, 'rfq-line-add');
        expect(tester.takeException(), isNull, reason: 'new rfq form');
      });
    }
  }

  testWidgets('列表：筛选；密封报价截止前没有价钱、不能比较；竞价看板有倒数、名次、最低价', (tester) async {
    await pumpProcure(tester);
    await goTo(tester, 'rfqs');
    expect(find.byKey(Key('rfq-${rfq('清洁用品')}')), findsOneWidget);
    await tapKey(tester, 'rfq-filter-closed');
    expect(find.byKey(Key('rfq-${rfq('牛皮纸袋')}')), findsOneWidget);
    expect(find.byKey(Key('rfq-${rfq('清洁用品')}')), findsNothing);
    await tapKey(tester, 'rfq-filter-all');

    await openRfq(tester, '清洁用品');
    expect(find.byKey(const Key('rfq-sealed-banner')), findsOneWidget);
    expect(find.textContaining('已经有 1 家报价'), findsOneWidget);
    expect(find.text('报了（截止才看得到）'), findsOneWidget);
    expect(find.byKey(const Key('rfq-compare')), findsNothing);
    expect(find.textContaining('RM970'), findsNothing, reason: '那一家报的总价不能出现');

    await openRfq(tester, '22 安士杯');
    expect(find.byKey(const Key('auction-monitor')), findsOneWidget);
    // 示范的钟从样本导出那一刻开始走：竞价 20 分钟前开始、还有 25 分钟结束，所以倒数一定是 24:xx
    final left = tester.widget<Text>(
      find.descendant(of: find.byKey(const Key('auction-countdown')), matching: find.byType(Text)),
    );
    expect(left.data, matches(RegExp(r'^24:\d\d$')));
    expect(tester.widget<Text>(find.byKey(const Key('auction-best'))).data, 'RM22,950.00');
    expect(find.byKey(const Key('rank-1')), findsOneWidget);
    expect(find.byKey(const Key('rank-3')), findsOneWidget);
    expect(find.byKey(const Key('award-submit')), findsNothing, reason: '竞价进行中不能选中标');
    expect(find.byKey(const Key('counter-0')), findsNothing, reason: '竞价不能还价');
    expect(find.byKey(const Key('rfq-compare')), findsOneWidget, reason: '公司看得到每家现在的价钱');
  });

  testWidgets('建一张询价 → 邀请批发商 → 发出', (tester) async {
    final r = await pumpProcure(tester);
    await goTo(tester, 'rfqs');
    await tapKey(tester, 'rfq-new');
    await tapKey(tester, 'rfq-save');
    expect(find.text('第 1 行：要有货品名字和数量'), findsOneWidget);
    await tester.enterText(find.byKey(const Key('rfq-title')), '厨房纸巾半年合约');
    await tester.enterText(find.byKey(const Key('rfq-line-desc-0')), '厨房纸巾 2 层');
    await tester.enterText(find.byKey(const Key('rfq-line-qty-0')), '120');
    await tester.enterText(find.byKey(const Key('rfq-line-target-0')), '6.50');
    await tester.enterText(find.byKey(const Key('rfq-deadline')), 'next week');
    await tapKey(tester, 'rfq-save');
    expect(find.textContaining('时间格式不对'), findsOneWidget);
    await tester.enterText(find.byKey(const Key('rfq-deadline')), '2026-12-10 17:00');
    await tapKey(tester, 'rfq-save');
    expect(r.api.calls, contains('createRfq'));
    expect(find.text('厨房纸巾半年合约'), findsOneWidget);
    expect(find.text('草稿'), findsWidgets);
    expect(find.text('RM6.50'), findsOneWidget, reason: '心里的价钱公司自己看得到');
    // 没邀请人不能发出
    await tapKey(tester, 'rfq-publish');
    await tapKey(tester, 'dialog-ok');
    expect(find.text('还没邀请批发商'), findsOneWidget);
    await tapKey(tester, 'rfq-invite');
    await tapKey(tester, 'invite-pick-0');
    await tapKey(tester, 'invite-pick-1');
    await tapKey(tester, 'invite-save');
    expect(r.api.calls, contains('setRfqInvites'));
    expect(find.text('已邀请'), findsNWidgets(2));
    await tapKey(tester, 'rfq-publish');
    expect(find.textContaining('会通知 2 家批发商'), findsOneWidget);
    await tapKey(tester, 'dialog-ok');
    expect(r.api.calls, contains('publishRfq'));
    expect(find.text('进行中'), findsWidgets);
    expect(find.byKey(const Key('rfq-edit')), findsNothing, reason: '发出后不能改');
    expect(find.byKey(const Key('rfq-countdown')), findsOneWidget);
  });

  testWidgets('比较表：每行选最便宜 → 选中标 → 中标申请单等审批（选的人自己不能批）', (tester) async {
    final r = await pumpProcure(tester);
    await openRfq(tester, '牛皮纸袋');
    expect(find.byKey(const Key('rfq-compare')), findsOneWidget);
    expect(find.text('最低'), findsNWidgets(2));
    expect(find.text('还没选'), findsOneWidget);
    await tapKey(tester, 'pick-split');
    expect(find.textContaining('选了 2 / 2 行，共 RM1,988.00'), findsOneWidget);
    await tapKey(tester, 'pick-single');
    expect(find.textContaining('选了 2 / 2 行，共 RM2,010.00'), findsOneWidget);
    // 自己改：第 2 行换给第 2 家
    await tapKey(tester, 'pick-2-1');
    expect(find.textContaining('共 RM1,988.00'), findsOneWidget);
    await tapKey(tester, 'award-submit');
    expect(find.textContaining('2 行给 2 家，共 RM1,988.00'), findsOneWidget);
    await tapKey(tester, 'dialog-ok');
    expect(r.api.calls, contains('awardRfq'));
    expect(find.byKey(const Key('rfq-award-banner')), findsOneWidget);
    expect(find.textContaining('在等审批'), findsOneWidget);
    expect(find.byKey(const Key('award-submit')), findsNothing);
    // 打开中标申请单：是询价来的、行是报价的价钱；自己不能批
    await tapKey(tester, 'rfq-award-open');
    expect(find.textContaining('牛皮纸袋'), findsWidgets);
    expect(find.byKey(const Key('req-approve')), findsNothing);
    await goTo(tester, 'requisitions');
    expect(find.text('询价中标'), findsNWidgets(2), reason: '样本里的一张 + 刚才的一张');
  });

  testWidgets('还价：送出后那一家显示「等回复」；次数用完不能再还', (tester) async {
    final r = await pumpProcure(tester);
    await openRfq(tester, '保温汤桶');
    // 第 1 家（最便宜的 B）接受过一次还价，还可以 1 次
    await tapKey(tester, 'counter-0');
    await tapKey(tester, 'counter-send');
    expect(find.text('至少填一行的价钱'), findsOneWidget);
    await tester.enterText(find.byKey(const Key('counter-price-1')), '80');
    await tapKey(tester, 'counter-send');
    expect(r.api.calls, contains('sendCounterOffer'));
    expect(find.text('还价等回复'), findsNWidgets(2), reason: 'A 本来就有一份，加上刚才给 B 的');
    expect(find.text('不能再还价'), findsOneWidget);
  });

  testWidgets('finance 看得到比较表但不能选中标；requester 只看到进度，没有价钱', (tester) async {
    await pumpProcure(tester, role: 'finance');
    await openRfq(tester, '牛皮纸袋');
    expect(find.byKey(const Key('rfq-compare')), findsOneWidget);
    expect(find.byKey(const Key('award-submit')), findsNothing);
    expect(find.byKey(const Key('rfq-cancel')), findsNothing);
  });

  testWidgets('requester 只看到进度，没有价钱、没有心里的价钱', (tester) async {
    await pumpProcure(tester, role: 'requester');
    await goTo(tester, 'rfqs');
    expect(find.byKey(const Key('rfq-new')), findsNothing);
    expect(find.byKey(Key('rfq-${rfq('不锈钢用具')}')), findsNothing, reason: '草稿只有 admin / finance 看得到');
    await tapKey(tester, 'open-${rfq('牛皮纸袋')}');
    expect(find.textContaining('价钱只有公司管理员和财务看得到'), findsOneWidget);
    expect(find.byKey(const Key('rfq-compare')), findsNothing);
    expect(find.textContaining('RM2,010'), findsNothing);
    expect(find.textContaining('RM32.00'), findsNothing, reason: '心里的价钱');
  });
}
