import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/l10n_x.dart';
import '../../app/providers.dart';
import '../../widgets/common.dart';
import '../../widgets/company_scope.dart';
import 'requisitions_page.dart';

/// 待我审批：轮到我批的申请单（先送出的在前面）。按进去看审批助手，再批准 / 退回 / 不批
class ApprovalsPage extends ConsumerWidget {
  const ApprovalsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    return CompanyScope(
      builder: (context, c) => ListView(
        children: [
          PageHeader(title: l.navApprovals, subtitle: l.approvalsHint),
          AsyncBody(
            value: ref.watch(approvalsProvider(c.company.id)),
            onRetry: () => ref.invalidate(approvalsProvider(c.company.id)),
            builder: (list) => Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
              child: RequisitionTable(rows: list, empty: l.approvalsEmpty, approving: true),
            ),
          ),
        ],
      ),
    );
  }
}
