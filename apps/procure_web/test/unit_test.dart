import 'dart:convert';
import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jb_procure/app/router.dart';
import 'package:jb_procure/app/l10n_x.dart';
import 'package:jb_procure/demo/demo_api.dart';
import 'package:jb_procure/l10n/app_localizations.dart';
import 'package:wholesale_core/wholesale_core.dart';

void main() {
  test('读好资料后回到本来要去的页面：只接受网页里面的页面', () {
    expect(safeReturnTarget('/billing'), '/billing');
    expect(safeReturnTarget('/browse?x=1'), '/browse?x=1');
    expect(safeReturnTarget(null), '/home');
    expect(safeReturnTarget('/login'), '/home');
    expect(safeReturnTarget('/loading?from=%2Floading'), '/home');
    expect(safeReturnTarget('https://evil.example/billing'), '/home');
    expect(safeReturnTarget('//evil.example/billing'), '/home');
  });

  test('三个语言的 ARB 键一样', () {
    Set<String> keys(String lang) =>
        (jsonDecode(File('lib/l10n/app_$lang.arb').readAsStringSync()) as Map<String, dynamic>).keys
            .where((k) => !k.startsWith('@'))
            .toSet();
    expect(keys('en'), keys('zh'));
    expect(keys('ms'), keys('zh'));
  });

  test('示范资料的「现在」= 样本导出的那一刻，不是这台电脑的时间', () {
    final api = DemoProcureApi(delay: Duration.zero);
    expect(api.now().difference(DemoProcureApi.exportedAt), lessThan(const Duration(minutes: 1)));
    expect(fmtDay(myt(api.now())), '2026-12-02');
  });

  test('马来西亚时间', () {
    expect(fmtDateTime(DateTime.utc(2026, 11, 30, 17, 5)), '2026-12-01 01:05');
    expect(fmtDay(DateTime(2026, 12, 1)), '2026-12-01');
  });

  test('收件箱的文字（三种语言）、错误代码', () async {
    final page = InboxPage.fromJson(
      jsonDecode(File('../../packages/core/test/fixtures/procure_inbox.json').readAsStringSync())
          as Map<String, dynamic>,
    );
    for (final lang in ['zh', 'en', 'ms']) {
      final l = await L10n.delegate.load(Locale(lang));
      for (final i in page.items) {
        final t = l.inboxText(i);
        expect(t.title, isNot(l.inboxGeneric), reason: '${i.eventType} $lang');
        expect(t.body, isNotEmpty);
      }
      expect(l.error(const AppError('PLAN_LIMIT_SITES', detail: '3')), contains('3'));
      expect(l.error(const AppError('LAST_COMPANY_ADMIN')), l.errLastAdmin);
      expect(l.roles({CompanyRole.requester, CompanyRole.admin}), startsWith(l.roleAdmin));
    }
    final zh = await L10n.delegate.load(const Locale('zh'));
    expect(
      zh.inboxText(page.items.firstWhere((i) => i.eventType == 'company_invoice_issued')).title,
      '方案账单 CI2612-0001',
    );
    // 第 2 期：申请单的通知
    expect(zh.inboxText(page.items.firstWhere((i) => i.eventType == 'pr_submitted')).title, startsWith('申请单 PR'));
    // 第 3 期：发票、月结单、记账的通知
    expect(zh.inboxText(page.items.firstWhere((i) => i.eventType == 'invoice_exception')).title, '发票 KP-10702 对不上');
    expect(zh.inboxText(page.items.firstWhere((i) => i.eventType == 'statement_issued')).title, startsWith('月结单 ST'));
    expect(zh.inboxText(page.items.firstWhere((i) => i.eventType == 'credit_terms_decided')).body, '同意：30 天');
    for (final code in [
      'OVER_RECEIPT',
      'NOTHING_TO_INVOICE',
      'DUPLICATE_INVOICE_NO',
      'INVALID_DAYS',
      'INVALID_AMOUNT',
    ]) {
      expect(zh.error(AppError(code)), isNot(zh.error(const AppError('UNKNOWN'))), reason: code);
    }
  });
}
