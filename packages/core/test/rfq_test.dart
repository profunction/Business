// 第八步第 4 期：询价、报价、还价、竞价、中标（本机数据库真实返回的 JSON：apps/procure_web/tool/export_fixtures.sh）、
// 送出去的请求、示范模式共用的那一份规则（DemoRfqStore：两边看到的样子要跟数据库函数给的一样）
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:supabase/supabase.dart';
import 'package:test/test.dart';
import 'package:wholesale_core/demo.dart';
import 'package:wholesale_core/wholesale_core.dart';

Object? fixture(String name) => jsonDecode(File('test/fixtures/$name.json').readAsStringSync());

const wA = '00000000-0000-4000-a000-00000000000a';
const wB = '00000000-0000-4000-a000-00000000000b';
const wC = '00000000-0000-4000-a000-00000000000c';

/// 样本导出的那一刻（get_rfq 回传的 server_now）：示范的钟从这里开始走，测试不看今天几号
final anchor = DateTime.parse('${asJsonList(fixture('procure_rfq_details')).first['server_now']}').toUtc();

List<Rfq> rfqs() => asJsonList(fixture('procure_rfq_details')).map(Rfq.fromJson).toList();

Rfq rfqNo(String suffix) => rfqs().firstWhere((r) => r.summary.rfqNo.endsWith(suffix));

/// roles 空 + seller = 批发商那一边（样本里的批发商 A）。[at] = 示范的「现在」
DemoRfqStore store({
  Set<String> roles = const {'admin', 'approver', 'finance', 'requester'},
  String? seller,
  DateTime? at,
  DemoRequisitionStore? requisitions,
}) => DemoRfqStore(
  data: asJsonList(fixture('procure_rfq_store')),
  suggestions: asJsonList(fixture('procure_rfq_suggestions')),
  whatsappQuotes: asJsonList(fixture('admin_whatsapp_quotes')),
  now: clockFrom(at ?? anchor),
  userName: '林美玲',
  roles: () => roles,
  sellerWholesalerId: seller,
  requisitions: requisitions,
);

DemoRequisitionStore reqStore({String userId = 'u-admin', Set<String> roles = const {'admin'}}) => DemoRequisitionStore(
  details: asJsonList(fixture('procure_requisition_details')),
  purchaseOrders: asJsonList(fixture('procure_purchase_order_details')),
  offers: asJsonList(fixture('procure_offers')),
  rules: asJsonList(asJson(fixture('procure_rules'))['rules']),
  now: clockFrom(anchor),
  userId: userId,
  userName: '林美玲',
  roles: () => roles,
  companyId: 'co',
  companyName: 'Grand Hotel',
);

Matcher throwsCode(String code, {String? detail}) => throwsA(
  isA<AppError>()
      .having((e) => e.code, 'code', code)
      .having((e) => detail == null || e.detail == detail, 'detail', isTrue),
);

/// 不看「现在几点」的栏位（server_now）
Json stable(Json j) => {...j}..remove('server_now');

void main() {
  test('询价列表、一张询价（公司 admin 看的）', () {
    final list = asJsonList(fixture('procure_rfqs')).map(RfqSummary.fromJson).toList();
    expect(list.map((r) => (r.rfqNo.substring(8), r.kind, r.status)), [
      ('0005', RfqKind.quotation, RfqStatus.draft),
      ('0004', RfqKind.quotation, RfqStatus.open),
      ('0002', RfqKind.sealed, RfqStatus.open),
      ('0001', RfqKind.quotation, RfqStatus.open),
      ('0003', RfqKind.reverseAuction, RfqStatus.open),
      ('0006', RfqKind.quotation, RfqStatus.closed),
      ('0007', RfqKind.quotation, RfqStatus.awarded),
    ]);
    expect(list.firstWhere((r) => r.isLive).rfqNo, endsWith('0003'));

    final q1 = rfqNo('0001');
    expect((q1.fullAccess, q1.pricesVisible, q1.lines.length, q1.invites.length), (true, true, 3, 3));
    expect(q1.lines.first.targetUnitPriceSen, 8300);
    expect(q1.siteArea!.of('zh'), contains('地不佬'));
    expect(q1.invites.map((i) => (i.status, i.bid?.totalSen, i.bid?.rank)).toSet(), {
      (RfqInviteStatus.quoted, 205000, 1),
      (RfqInviteStatus.quoted, 240800, 2),
      (RfqInviteStatus.quoted, 242500, 3),
    });
    final b = q1.invites.firstWhere((i) => i.wholesalerId == wB);
    expect((b.bid!.source, b.bid!.revision, b.counters.single.status), (BidSource.counter, 2, CounterStatus.accepted));
    final a = q1.invites.firstWhere((i) => i.wholesalerId == wA);
    expect((a.counters.single.isOpen, a.counters.single.newTotalSen), (true, 241100));
    expect(
      (q1.actions.canAward, q1.actions.canCounter, q1.actions.canEdit, q1.actions.canCompare),
      (true, true, false, true),
    );

    final auction = rfqNo('0003');
    expect((auction.kind, auction.showBestPrice, auction.minDecrementBp), (RfqKind.reverseAuction, true, 50));
    expect(auction.bidHistory, hasLength(5));
    expect(auction.bidHistory.where((h) => h.current), hasLength(3));
    expect((auction.bestTotalSen, auction.actions.canAward, auction.actions.canCounter), (2295000, false, false));

    final won = rfqNo('0007');
    expect((won.status, won.award!.isApproved), (RfqStatus.awarded, true));
    expect(won.award!.suppliers.single.poNo, startsWith('PO'));
    expect(won.lines.single.awardedWholesalerName, contains('新山包装行'));
    expect(rfqNo('0005').actions.canPublish, isTrue);
  });

  test('sealed：截止前公司这边一个金额都没有', () {
    final s = rfqNo('0002');
    expect((s.kind, s.pricesVisible, s.summary.bidCount, s.bestTotalSen), (RfqKind.sealed, false, 1, null));
    expect(s.invites.where((i) => i.hasBid), hasLength(1));
    expect(s.invites.every((i) => i.bid == null && i.counters.isEmpty), isTrue);
    expect((s.actions.canCompare, s.actions.canAward, s.actions.canCounter), (false, false, false));
    final raw = jsonEncode(asJsonList(fixture('procure_rfq_details')).firstWhere((r) => r['kind'] == 'sealed'));
    expect(raw.contains('"total_sen"') || raw.contains('97000') || raw.contains('"unit_price_sen"'), isFalse);
    // 示范的资料里有那一份报价（批发商那边要看），但公司这边读出来一样没有
    final demo = jsonEncode(store().getRfq(s.id));
    expect(demo.contains('97000') || demo.contains('"total_sen"'), isFalse);
    expect(() => store().getComparison(s.id), throwsCode('INVALID_RFQ_STATE', detail: 'sealed'));
    // 时间到了才打开
    final later = store(at: s.summary.endsAt!.add(const Duration(seconds: 1)));
    final opened = Rfq.fromJson(later.getRfq(s.id));
    expect(
      (opened.status, opened.pricesVisible, opened.invites.firstWhere((i) => i.hasBid).bid!.totalSen),
      (RfqStatus.closed, true, 97000),
    );
  });

  test('比较表：每行最低、一家全包、每行选最便宜', () {
    final all = asJsonList(fixture('procure_rfq_comparisons')).map(RfqComparison.fromJson).toList();
    final c = all.firstWhere((x) => x.rfq.rfqNo.endsWith('0001'));
    expect(c.suppliers.map((s) => (s.wholesalerId, s.bid.totalSen, s.coversAll)), [
      (wB, 205000, false),
      (wC, 240800, true),
      (wA, 242500, true),
    ]);
    expect(c.suppliers.first.countersUsed, 1);
    expect(c.supplier(wA)!.openCounter!.lines.single.unitPriceSen, 16800);
    expect(c.lines.map((l) => l.cells.firstWhere((x) => x.isLowest).wholesalerId), [wC, wB, wA]);
    expect(c.lines[2].cellFor(wB)!.line.canSupply, isFalse);
    expect(c.lines[2].cellFor(wC)!.line.altDescription, contains('36L'));
    expect(
      (c.bestSingleWholesalerId, c.bestSingleTotalSen, c.bestSplitTotalSen, c.bestSplit.length),
      (wC, 240800, 237800, 3),
    );
    expect(c.lines.first.line.targetUnitPriceSen, 8300);
    // 有结果之后没中的也列出来
    final done = all.firstWhere((x) => x.rfq.rfqNo.endsWith('0007'));
    expect(done.suppliers.map((s) => s.bid.status), [BidStatus.awarded, BidStatus.notAwarded]);
  });

  test('批发商看到的：没有 target、没有别家；竞价只有自己的名次和匿名最低价', () {
    final raw = jsonEncode(fixture('procure_seller_rfq_details')) + jsonEncode(fixture('procure_seller_rfqs'));
    expect(raw.contains('target'), isFalse);
    expect(raw.contains('Tebrau Packaging') || raw.contains('Skudai Plastik'), isFalse, reason: '别家的名字');
    final details = asJsonList(fixture('procure_seller_rfq_details')).map(SellerRfq.fromJson).toList();
    final tabs = asJson(fixture('procure_seller_rfqs'));
    expect(
      {
        for (final t in tabs.keys)
          t: asJsonList(tabs[t]).map((r) => SellerRfqSummary.fromJson(r).rfqNo.substring(8)).toList(),
      },
      {
        'open': ['0003', '0004', '0001'],
        'submitted': ['0006', '0002'],
        'closed': ['0007'],
      },
    );
    final auction = details.firstWhere((d) => d.isAuction);
    expect(
      (auction.canBid, auction.canQuote, auction.auction!.myRank, auction.auction!.bestTotalSen),
      (true, false, 2, 2295000),
    );
    expect((auction.auction!.myTotalSen, auction.auction!.maxNextTotalSen), (2320000, 2308400));
    final q1 = details.firstWhere((d) => d.rfqNo.endsWith('0001'));
    expect(
      (q1.myBid!.totalSen, q1.openCounter!.newTotalSen, q1.canRespondCounter, q1.canWithdraw),
      (242500, 241100, true, true),
    );
    expect(q1.lines.every((l) => l.targetUnitPriceSen == null), isTrue);
    final fresh = details.firstWhere((d) => d.rfqNo.endsWith('0004'));
    expect(
      (fresh.myBid, fresh.canQuote, fresh.canUpload, fresh.canDecline, fresh.canWithdraw),
      (null, true, true, true, false),
    );
    final won = details.firstWhere((d) => d.rfqNo.endsWith('0007'));
    expect(won.result!.won, isTrue);
    expect(won.result!.lineNos, [1]);
    expect(won.result!.poNo, startsWith('PO'));
    final home = SellerProcurementHome.fromJson({
      'counts': {'rfqs': 3, 'rfq_counters': 1},
    });
    expect((home.rfqs, home.rfqCounters, home.todoCount, home.isEmpty), (3, 1, 3, false));
  });

  test('客服：WhatsApp 报价的 AI 草稿、询价监看', () {
    final quotes = asJsonList(fixture('admin_whatsapp_quotes')).map(WhatsappQuote.fromJson).toList();
    expect(quotes, hasLength(2));
    final c = quotes.firstWhere((q) => q.wholesalerId == wC);
    expect(
      (c.status, c.canSubmit, c.bid!.source, c.bid!.status),
      ('review', true, BidSource.whatsappAi, BidStatus.draft),
    );
    expect(c.bid!.lines.map((l) => (l.lineNo, l.unitPriceSen)), [(1, 680), (2, 320)]);
    expect(c.unmatched.single.unitPriceSen, 420);
    expect(c.messageBody, contains('Tisu napkin'));
    expect(c.otherRfqs, isNotEmpty, reason: 'C 还有别张开着的询价可以改派');
    expect(quotes.firstWhere((q) => q.wholesalerId == wB).otherRfqs, isEmpty);
    final admin = asJsonList(fixture('admin_rfqs')).map(RfqSummary.fromJson).toList();
    expect(admin, hasLength(7));
    expect(admin.every((r) => r.companyName == 'Grand Hotel Johor Bahru'), isTrue);
  });

  group('示范模式（DemoRfqStore）：算出来的样子跟数据库函数一样', () {
    test('公司：get_rfq、比较表、列表', () {
      final s = store();
      for (final real in asJsonList(fixture('procure_rfq_details'))) {
        final demo = s.getRfq('${real['id']}');
        final a = Rfq.fromJson(demo), b = Rfq.fromJson(real);
        expect(
          (a.status, a.pricesVisible, a.summary.bidCount, a.bestTotalSen),
          (b.status, b.pricesVisible, b.summary.bidCount, b.bestTotalSen),
          reason: b.summary.rfqNo,
        );
        expect(demo['actions'], real['actions'], reason: b.summary.rfqNo);
        expect(demo['lines'], real['lines'], reason: b.summary.rfqNo);
        expect(
          a.invites
              .map(
                (i) => (
                  i.wholesalerId,
                  i.status,
                  i.hasBid,
                  i.bid?.totalSen,
                  i.bid?.rank,
                  i.counters.map((c) => (c.status, c.newTotalSen)).toList().toString(),
                ),
              )
              .toList(),
          b.invites
              .map(
                (i) => (
                  i.wholesalerId,
                  i.status,
                  i.hasBid,
                  i.bid?.totalSen,
                  i.bid?.rank,
                  i.counters.map((c) => (c.status, c.newTotalSen)).toList().toString(),
                ),
              )
              .toList(),
          reason: b.summary.rfqNo,
        );
        expect(
          a.bidHistory.map((h) => (h.wholesalerId, h.totalSen, h.current)),
          b.bidHistory.map((h) => (h.wholesalerId, h.totalSen, h.current)),
        );
        expect(
          (a.award?.prNo, a.award?.status, a.award?.suppliers.single.poNo),
          (b.award?.prNo, b.award?.status, b.award?.suppliers.single.poNo),
        );
      }
      for (final real in asJsonList(fixture('procure_rfq_comparisons'))) {
        final demo = s.getComparison('${asJson(real['rfq'])['id']}');
        for (final k in const ['best_single', 'best_split']) {
          expect(demo[k], real[k], reason: '$k ${asJson(real['rfq'])['rfq_no']}');
        }
        expect(demo['suppliers'], real['suppliers']);
        expect(
          asJsonList(demo['lines']).map((l) => {...l}..remove('benchmark')).toList(),
          asJsonList(real['lines']).map((l) => {...l}..remove('benchmark')).toList(),
        );
      }
      expect(
        s.listRfqs().map((r) => (r['rfq_no'], r['status'], r['bid_count'], r['pending_award'])).toList(),
        asJsonList(fixture('procure_rfqs'))
            .map((r) => (r['rfq_no'], r['status'], r['bid_count'], r['pending_award']))
            .toList(),
      );
    });

    test('批发商 A：列表三栏、每一张的详情', () {
      final s = store(seller: wA);
      final tabs = asJson(fixture('procure_seller_rfqs'));
      for (final t in tabs.keys) {
        expect(s.listSellerRfqs(t), tabs[t], reason: t);
      }
      for (final real in asJsonList(fixture('procure_seller_rfq_details'))) {
        final fresh = store(seller: wA);
        final demo = fresh.getSellerRfq('${real['rfq_id']}');
        // 数据库的样本是客服代看的（不算「看过」）；示范里批发商自己打开就算看过
        if (asJson(real['invite'])['status'] == 'invited') {
          expect(asJson(demo['invite'])['status'], 'viewed');
          (demo['invite'] as Json)
            ..['status'] = 'invited'
            ..['viewed_at'] = null;
        }
        expect(stable(demo), stable(real), reason: '${real['rfq_no']}');
      }
      expect(s.sellerCounts, (rfqs: 3, counters: 1, invites: 6));
      expect(() => store(seller: wB).getSellerRfq(rfqNo('0004').id), throwsCode('NOT_INVITED'));
      expect(jsonEncode(s.getSellerRfq(rfqNo('0001').id)).contains('target'), isFalse);
    });

    test('公司：建询价 → 邀请 → 发出；截止、重开、取消', () {
      final s = store();
      expect(() => store(roles: {'finance'}).close(rfqNo('0001').id), throwsCode('NOT_ALLOWED'));
      final id = s.createRfq(
        companyId: 'co',
        companyName: 'Grand Hotel',
        shopId: 'site',
        shopName: '中央厨房',
        kind: 'reverse_auction',
        title: '纸杯竞价',
        lines: [
          const NewRfqLine(
            description: '8oz 纸杯',
            unit: SellUnit.carton,
            packQty: 1000,
            qty: 30,
            targetUnitPriceSen: 6000,
          ).toJson(),
        ],
        settings: RfqSettings(
          auctionStartsAt: anchor.add(const Duration(hours: 1)),
          auctionEndsAt: anchor.add(const Duration(hours: 1, minutes: 10)),
        ).toJson(),
      );
      expect(() => s.publish(id), throwsCode('INVALID_VALUE', detail: 'invites'));
      expect(Rfq.fromJson(s.setInvites(id, [wA])).invites.single.wholesalerId, wA);
      expect(() => s.publish(id), throwsCode('AUCTION_NEEDS_TWO'));
      s.setInvites(id, [wA, wB]);
      expect(() => s.publish(id), throwsCode('INVALID_VALUE', detail: 'auction_window'));
      s.updateRfq(id, RfqSettings(auctionEndsAt: anchor.add(const Duration(hours: 2))).toJson(), null);
      expect(Rfq.fromJson(s.publish(id)).status, RfqStatus.scheduled);
      expect(() => s.updateRfq(id, {'title': 'x'}, null), throwsCode('INVALID_RFQ_STATE', detail: 'scheduled'));
      expect(s.suggestSuppliers(id).where((x) => x['invited'] == true), hasLength(2));

      final q6 = rfqNo('0006').id;
      expect(
        () => s.reopen(q6, anchor.subtract(const Duration(hours: 1))),
        throwsCode('INVALID_VALUE', detail: 'quote_deadline'),
      );
      expect(Rfq.fromJson(s.reopen(q6, anchor.add(const Duration(days: 1)))).summary.round, 2);
      expect(Rfq.fromJson(s.close(q6)).status, RfqStatus.closed);
      expect(() => s.cancel(q6, ' '), throwsCode('INVALID_NOTE'));
      final cancelled = Rfq.fromJson(s.cancel(q6, '不买了'));
      expect(
        (cancelled.status, cancelled.cancelReason, cancelled.actions.canAward),
        (RfqStatus.cancelled, '不买了', false),
      );
      expect(() => s.cancel(rfqNo('0007').id, 'x'), throwsCode('INVALID_RFQ_STATE', detail: 'awarded'));
    });

    test('还价：轮数上限、竞价不可以；批发商接受变新的一版 / 不接受', () {
      final q1 = rfqNo('0001');
      final co = store();
      final bidB = q1.invites.firstWhere((i) => i.wholesalerId == wB).bid!.id;
      final line1 = q1.lines.first.id;
      co.sendCounter(q1.id, wB, bidB, {line1: 8000}, null);
      expect(
        () => co.sendCounter(q1.id, wB, bidB, {line1: 7900}, null),
        throwsCode('COUNTER_LIMIT_REACHED', detail: '2'),
      );
      final auction = rfqNo('0003');
      expect(
        () => co.sendCounter(auction.id, wA, auction.invites.firstWhere((i) => i.wholesalerId == wA).bid!.id, {
          auction.lines.first.id: 1,
        }, null),
        throwsCode('COUNTER_NOT_ALLOWED', detail: 'auction'),
      );

      final seller = store(seller: wA);
      final mine = SellerRfq.fromJson(seller.getSellerRfq(q1.id));
      final accepted = SellerRfq.fromJson(seller.acceptCounter(mine.openCounter!.id));
      expect(
        (accepted.myBid!.totalSen, accepted.myBid!.source, accepted.myBid!.revision),
        (241100, BidSource.counter, 2),
      );
      expect((accepted.counters.single.status, accepted.canRespondCounter), (CounterStatus.accepted, false));
      expect(() => seller.acceptCounter(mine.openCounter!.id), throwsCode('COUNTER_NOT_ALLOWED', detail: 'accepted'));

      final seller2 = store(seller: wA);
      final rejected = SellerRfq.fromJson(seller2.rejectCounter(mine.openCounter!.id, '已经是底价'));
      expect((rejected.myBid!.totalSen, rejected.counters.single.status), (242500, CounterStatus.rejected));
      // 过了 48 小时
      final late = store(seller: wA, at: anchor.add(const Duration(hours: 49)));
      expect(() => late.acceptCounter(mine.openCounter!.id), throwsCode('COUNTER_NOT_ALLOWED', detail: 'expired'));
      expect(() => store(seller: wC).acceptCounter(mine.openCounter!.id), throwsCode('NOT_ALLOWED'));
    });

    test('报价：草稿 → 送出（新版取代旧版）、没填完、撤回、不报价、上传报价单（示范）', () {
      final s = store(seller: wA);
      final q4 = rfqNo('0004');
      final ids = q4.lines.map((l) => l.id).toList();
      final draft = s.saveBidDraft(
        q4.id,
        BidDraft(
          lines: [
            BidDraftLine(rfqLineId: ids[0], unitPriceSen: 650),
            BidDraftLine(rfqLineId: ids[1]),
          ],
          shippingFeeSen: 500,
        ).toJson(),
      );
      expect(SellerRfq.fromJson(s.getSellerRfq(q4.id)).draft!.totalSen, 650 * 50 + 500);
      expect(() => s.submitBid(draft), throwsCode('BID_INCOMPLETE', detail: ids[1]));
      expect(
        s.saveBidDraft(
          q4.id,
          BidDraft(
            lines: [
              BidDraftLine(rfqLineId: ids[0], unitPriceSen: 650),
              BidDraftLine(rfqLineId: ids[1], unitPriceSen: 300),
              BidDraftLine(rfqLineId: ids[2], canSupply: false),
            ],
            shippingFeeSen: 500,
            leadTimeDays: 2,
          ).toJson(),
        ),
        draft,
        reason: '一家只有一份草稿',
      );
      final sent = SellerRfq.fromJson(s.submitBid(draft));
      expect(
        (sent.myBid!.totalSen, sent.myBid!.status, sent.draft, sent.inviteStatus),
        (650 * 50 + 300 * 20 + 500, BidStatus.submitted, null, RfqInviteStatus.quoted),
      );
      expect(s.listSellerRfqs('submitted').map((r) => r['rfq_no']), contains(q4.summary.rfqNo));
      // 公司那边（同一份资料）马上看得到
      final doc = ProcurementDocument.fromJson(s.demoQuoteDocument(q4.id));
      expect((doc.kind, doc.status), (ProcDocKind.quote, ProcDocStatus.review));
      final again = SellerRfq.fromJson(s.getSellerRfq(q4.id));
      expect(
        (again.draft!.source, again.draft!.lines.first.unitPriceSen, again.draft!.revision),
        (BidSource.uploadAi, 650, 2),
      );
      final v2 = SellerRfq.fromJson(s.submitBid(again.draft!.id));
      expect(v2.history.map((h) => (h.revision, h.status)), [(2, BidStatus.submitted), (1, BidStatus.superseded)]);
      expect(() => s.decline(q4.id, null), throwsCode('INVALID_BID_STATE', detail: 'submitted'));
      expect(SellerRfq.fromJson(s.withdrawBid(v2.myBid!.id)).myBid, isNull);
      final declined = SellerRfq.fromJson(s.decline(q4.id, '没货'));
      expect((declined.inviteStatus, declined.canQuote), (RfqInviteStatus.declined, false));
      expect(
        () => s.saveBidDraft(q4.id, const BidDraft(lines: []).toJson()),
        throwsCode('NOT_INVITED', detail: 'declined'),
      );
      // 截止了
      final late = store(seller: wA, at: q4.summary.endsAt!.add(const Duration(minutes: 1)));
      expect(
        () => late.saveBidDraft(q4.id, const BidDraft(lines: []).toJson()),
        throwsCode('RFQ_NOT_OPEN', detail: 'closed'),
      );
    });

    test('竞价：要比自己低 0.5%、名次、最后 2 分钟出价会延长、结束了不能出（倒数照示范的钟）', () {
      final a = rfqNo('0003');
      final ids = a.lines.map((l) => l.id).toList();
      final s = store(seller: wA);
      expect(() => s.placeAuctionBid(a.id, {ids[0]: 9300}, 0), throwsCode('BID_INCOMPLETE', detail: ids[1]));
      // 现在 2,320,000；最多 2,308,400。9350 × 200 + 4400 × 100 = 2,310,000 → 太高
      expect(
        () => s.placeAuctionBid(a.id, {ids[0]: 9350, ids[1]: 4400}, 0),
        throwsCode('BID_TOO_HIGH', detail: '2308400'),
      );
      final r = AuctionBidResult.fromJson(s.placeAuctionBid(a.id, {ids[0]: 9250, ids[1]: 4300}, 0));
      expect(
        (r.totalSen, r.rank, r.bestTotalSen, r.extended, r.maxNextTotalSen),
        (2280000, 1, 2280000, false, 2268600),
      );
      expect(SellerRfq.fromJson(s.getSellerRfq(a.id)).history.first.status, BidStatus.submitted);
      // 同一份资料换成公司来看：5 + 1 次出价，最低价变了
      // 最后 2 分钟内
      final end = a.summary.auctionEndsAt!;
      final near = store(seller: wA, at: end.subtract(const Duration(seconds: 90)));
      final ext = AuctionBidResult.fromJson(near.placeAuctionBid(a.id, {ids[0]: 9250, ids[1]: 4300}, 0));
      expect((ext.extended, ext.endsAt!.difference(end)), (true, const Duration(minutes: 2)));
      expect(SellerRfq.fromJson(near.getSellerRfq(a.id)).auction!.extensionsUsed, 1);
      // 时间过了
      final over = store(seller: wA, at: end.add(const Duration(seconds: 1)));
      expect(() => over.placeAuctionBid(a.id, {ids[0]: 9000, ids[1]: 4000}, 0), throwsCode('AUCTION_NOT_LIVE'));
      final closed = SellerRfq.fromJson(over.getSellerRfq(a.id));
      expect((closed.status, closed.canBid), (RfqStatus.closed, false));
      expect(over.listSellerRfqs('submitted').map((x) => x['rfq_no']), contains(a.summary.rfqNo));
      // 一般的报价不能用在竞价
      expect(
        () => s.saveBidDraft(a.id, const BidDraft(lines: []).toJson()),
        throwsCode('RFQ_NOT_OPEN', detail: 'open'),
      );
    });

    test('选中标 → 中标申请单等审批；别人批了 → awarded；不批 → 回到 closed 可以重选', () {
      final q6 = rfqNo('0006');
      final c = RfqComparison.fromJson(store().getComparison(q6.id));
      // 选的人自己不能批：申请单的示范资料换一个人来批
      for (final approve in [true, false]) {
        final reqs = reqStore(userId: 'u-admin');
        final s = store(requisitions: reqs);
        expect(() => s.award(q6.id, [], null), throwsCode('INVALID_AWARD', detail: 'lines'));
        final res = AwardResult.fromJson(s.award(q6.id, [for (final l in c.bestSplit) l.toJson()], '每行选最便宜'));
        expect(
          (res.status, res.preApproved, res.totalSen),
          (RequisitionStatus.pendingApproval, false, c.bestSplitTotalSen),
        );
        var rfq = Rfq.fromJson(s.getRfq(q6.id));
        expect(
          (rfq.summary.pendingAward, rfq.award!.isPending, rfq.award!.suppliers.length, rfq.actions.canAward),
          (true, true, 2, false),
        );
        expect(() => s.award(q6.id, [for (final l in c.bestSplit) l.toJson()], null), throwsCode('INVALID_RFQ_STATE'));
        final pr = reqs.getRequisition(res.requisitionId);
        expect((pr['source'], pr['status'], asJsonList(pr['lines']).length), ('rfq_award', 'pending_approval', 2));
        expect(() => reqs.approve(res.requisitionId, 1, null), throwsCode('CANNOT_APPROVE_OWN'));
        // 另一个人（approver）来批：同一份申请单资料、同一个回调
        final other = _asOther(reqs);
        if (approve) {
          other.approve(res.requisitionId, 1, null);
          rfq = Rfq.fromJson(s.getRfq(q6.id));
          expect((rfq.status, rfq.award!.isApproved, rfq.summary.pendingAward), (RfqStatus.awarded, true, false));
          expect(rfq.lines.map((l) => l.awardedWholesalerName != null), [true, true]);
        } else {
          other.reject(res.requisitionId, 1, '太贵');
          rfq = Rfq.fromJson(s.getRfq(q6.id));
          expect((rfq.status, rfq.award!.isRejected, rfq.actions.canAward), (RfqStatus.closed, true, true));
        }
      }
    });

    test('客服：代送 WhatsApp 报价的草稿、改派', () {
      final s = store(roles: const {});
      final quotes = s.adminListWhatsappQuotes('review').map(WhatsappQuote.fromJson).toList();
      final b = quotes.firstWhere((q) => q.wholesalerId == wB);
      s.adminSubmitWhatsappQuote(b.bid!.id);
      expect(s.adminListWhatsappQuotes('review'), hasLength(1));
      expect(WhatsappQuote.fromJson(s.adminListWhatsappQuotes('applied').single).bid!.status, BidStatus.submitted);
      final c = quotes.firstWhere((q) => q.wholesalerId == wC);
      s.adminReassignWhatsappQuote(c.id, c.otherRfqs.first.rfqId);
      final moved = WhatsappQuote.fromJson(s.adminListWhatsappQuotes('review').single);
      expect((moved.rfqId, moved.otherRfqs.any((o) => o.rfqId == c.rfqId)), (c.otherRfqs.first.rfqId, true));
      expect(s.adminListRfqs(status: 'open', search: 'grand'), hasLength(4));
    });
  });

  test('送出去的参数', () async {
    final sent = <(String, Object?)>[];
    final client = SupabaseClient(
      'http://localhost',
      'key',
      httpClient: MockClient((req) async {
        sent.add((req.url.pathSegments.last, req.body.isEmpty ? null : jsonDecode(req.body)));
        final fn = req.url.pathSegments.last;
        final body = switch (fn) {
          'create_rfq' || 'save_bid_draft' || 'create_rfq_from_requisition' => '"id-1"',
          'list_rfqs' ||
          'list_seller_rfqs' ||
          'suggest_rfq_suppliers' ||
          'admin_list_whatsapp_quotes' ||
          'admin_list_rfqs' => '[]',
          _ => '{}',
        };
        return http.Response(body, 200, headers: {'content-type': 'application/json'}, request: req);
      }),
    );
    final api = WholesaleApi(client);
    void sentIs(String fn, Object? body) {
      expect(sent.last.$1, fn);
      expect(sent.last.$2, body);
    }

    await api.listRfqs('co-1', statuses: {RfqStatus.open, RfqStatus.closed});
    sentIs('list_rfqs', {
      'p_company_id': 'co-1',
      'p_statuses': ['open', 'closed'],
      'p_limit': 50,
      'p_after': null,
    });
    await api.createRfq(
      companyId: 'co-1',
      shopId: 's-1',
      kind: RfqKind.reverseAuction,
      title: ' 杯 ',
      lines: const [
        NewRfqLine(description: '杯', unit: SellUnit.carton, packQty: 1000, qty: 5, targetUnitPriceSen: 8000),
      ],
      settings: RfqSettings(
        neededBy: DateTime(2026, 12, 9),
        auctionStartsAt: DateTime.utc(2026, 12, 5, 2),
        minDecrementBp: 100,
        showBestPrice: true,
      ),
    );
    sentIs('create_rfq', {
      'p_company_id': 'co-1',
      'p_shop_id': 's-1',
      'p_kind': 'reverse_auction',
      'p_title': '杯',
      'p_lines': [
        {'description': '杯', 'unit': 'carton', 'pack_qty': 1000, 'qty': 5, 'target_unit_price_sen': 8000},
      ],
      'p_settings': {
        'needed_by': '2026-12-09',
        'auction_starts_at': '2026-12-05T02:00:00.000Z',
        'min_decrement_bp': 100,
        'show_best_price': true,
      },
    });
    await api.updateRfq(
      'r-1',
      title: '新',
      settings: const RfqSettings(notes: 'n'),
    );
    sentIs('update_rfq', {
      'p_rfq_id': 'r-1',
      'p_fields': {'title': '新', 'notes': 'n'},
      'p_lines': null,
    });
    await api.setRfqInvites('r-1', ['w-1', 'w-2']);
    sentIs('set_rfq_invites', {
      'p_rfq_id': 'r-1',
      'p_wholesaler_ids': ['w-1', 'w-2'],
    });
    await api.sendCounterOffer(
      rfqId: 'r-1',
      wholesalerId: 'w-1',
      bidId: 'b-1',
      unitPriceSenByLine: {'l-1': 7800},
      message: ' ',
    );
    sentIs('send_counter_offer', {
      'p_rfq_id': 'r-1',
      'p_wholesaler_id': 'w-1',
      'p_bid_id': 'b-1',
      'p_lines': [
        {'rfq_line_id': 'l-1', 'unit_price_sen': 7800},
      ],
      'p_message': null,
    });
    await api.awardRfq('r-1', const [AwardLine(rfqLineId: 'l-1', bidId: 'b-1', wholesalerId: 'w-1')], note: '最便宜');
    sentIs('award_rfq', {
      'p_rfq_id': 'r-1',
      'p_lines': [
        {'rfq_line_id': 'l-1', 'bid_id': 'b-1'},
      ],
      'p_note': '最便宜',
    });
    await api.reopenRfq('r-1', DateTime.utc(2026, 12, 8, 9));
    sentIs('reopen_rfq', {'p_rfq_id': 'r-1', 'p_deadline': '2026-12-08T09:00:00.000Z'});
    await api.saveBidDraft(
      'r-1',
      'w-1',
      BidDraft(
        lines: const [
          BidDraftLine(rfqLineId: 'l-1', unitPriceSen: 6800),
          BidDraftLine(rfqLineId: 'l-2', canSupply: false, unitPriceSen: 99),
        ],
        shippingFeeSen: 500,
        validUntil: DateTime(2026, 12, 31),
      ),
    );
    sentIs('save_bid_draft', {
      'p_rfq_id': 'r-1',
      'p_wholesaler_id': 'w-1',
      'p_bid': {
        'shipping_fee_sen': 500,
        'valid_until': '2026-12-31',
        'lines': [
          {'rfq_line_id': 'l-1', 'can_supply': true, 'unit_price_sen': 6800},
          {'rfq_line_id': 'l-2', 'can_supply': false},
        ],
      },
    });
    await api.placeAuctionBid('r-1', 'w-1', {'l-1': 9000}, shippingFeeSen: 100);
    sentIs('place_auction_bid', {
      'p_rfq_id': 'r-1',
      'p_wholesaler_id': 'w-1',
      'p_lines': [
        {'rfq_line_id': 'l-1', 'unit_price_sen': 9000},
      ],
      'p_shipping_fee_sen': 100,
    });
    await api.declineRfq('r-1', 'w-1', reason: ' 没货 ');
    sentIs('decline_rfq', {'p_rfq_id': 'r-1', 'p_wholesaler_id': 'w-1', 'p_reason': '没货'});
    await api.rejectCounter('c-1');
    sentIs('reject_counter', {'p_counter_id': 'c-1', 'p_reason': null});
    await api.listSellerRfqs('w-1', tab: 'closed');
    sentIs('list_seller_rfqs', {'p_wholesaler_id': 'w-1', 'p_tab': 'closed'});
    await api.adminListWhatsappQuotes(status: null);
    sentIs('admin_list_whatsapp_quotes', {'p_status': null});
    await api.adminListRfqs(status: RfqStatus.open, search: ' Grand ');
    sentIs('admin_list_rfqs', {'p_status': 'open', 'p_search': 'Grand'});
  });
}

/// 同一份申请单资料换一个人（approver）来按：示范里换角色看是整个 Demo…Api 重建，这里直接改 roles 不够（userId 是固定的），
/// 所以用一个新的 store 包同一批 JSON——中标申请单是之后才加的，所以这里把它搬过去
DemoRequisitionStore _asOther(DemoRequisitionStore from) {
  final other = reqStore(userId: 'u-approver', roles: {'approver'});
  final award = from.listRequisitions().firstWhere(
    (r) => r['source'] == 'rfq_award' && r['status'] == 'pending_approval',
  );
  other
    ..adoptForTest(from.getRequisition('${award['id']}'))
    ..onAwardDecided = from.onAwardDecided;
  return other;
}
