import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wholesale_core/wholesale_core.dart';

import '../../app/providers.dart';
import '../../app/seller_providers.dart';
import '../../app/theme.dart';
import '../../l10n/app_localizations.dart';
import '../../widgets/common.dart';

/// 询价（公司员工和批发商两边都用）的代码 → 三语文字和颜色
extension RfqText on L10n {
  String rfqKindLabel(RfqKind k) => switch (k) {
    RfqKind.quotation => rfqKindQuotation,
    RfqKind.sealed => rfqKindSealed,
    RfqKind.reverseAuction => rfqKindAuction,
  };

  String rfqStatusLabel(RfqStatus s) => switch (s) {
    RfqStatus.draft => rfqStDraft,
    RfqStatus.scheduled => rfqStScheduled,
    RfqStatus.open => rfqStOpen,
    RfqStatus.closed => rfqStClosed,
    RfqStatus.awarded => rfqStAwarded,
    RfqStatus.cancelled => rfqStCancelled,
  };

  String rfqInviteLabel(RfqInviteStatus s) => switch (s) {
    RfqInviteStatus.invited => rfqInvInvited,
    RfqInviteStatus.viewed => rfqInvViewed,
    RfqInviteStatus.declined => rfqInvDeclined,
    RfqInviteStatus.quoted => rfqInvQuoted,
  };

  /// 还剩多久：一天以上「2 天 3 小时」，一小时以上「3 小时 5 分」，不到一小时「12:34」；到了 = 已截止
  String rfqTimeLeft(Duration d) {
    if (d <= Duration.zero) return rfqLeftDone;
    if (d.inDays >= 1) return rfqLeftDays(d.inDays, d.inHours % 24);
    if (d.inHours >= 1) return rfqLeftHours(d.inHours, d.inMinutes % 60);
    return '${(d.inMinutes % 60).toString().padLeft(2, '0')}:${(d.inSeconds % 60).toString().padLeft(2, '0')}';
  }

  /// 「10 箱」「10 箱（每箱 1000 个）」
  String rfqQtyText(int qty, String unit, int? pack) =>
      pack == null || pack <= 1 ? rfqQty(qty, unit) : rfqQtyPack(qty, unit, pack);
}

Color rfqStatusColor(RfqStatus s) => switch (s) {
  RfqStatus.open => AppTheme.confirm,
  RfqStatus.closed => AppTheme.caution,
  RfqStatus.awarded || RfqStatus.scheduled => AppTheme.seed,
  RfqStatus.draft || RfqStatus.cancelled => AppTheme.textSecondary,
};

IconData rfqKindIcon(RfqKind k) => switch (k) {
  RfqKind.quotation => Icons.request_quote_outlined,
  RfqKind.sealed => Icons.lock_outline,
  RfqKind.reverseAuction => Icons.gavel_outlined,
};

/// 离 [endsAt] 还有多久，每秒跳一次。「现在」= 服务器给的时间（[serverNow]，读资料那一刻）加上之后过了多久，
/// 不看这台手机的钟（手机的时间不准也没关系；示范资料的倒数也不会跟着今天几号变）。到了叫一次 [onDone]
class RfqCountdown extends StatefulWidget {
  const RfqCountdown({super.key, required this.endsAt, required this.serverNow, this.style, this.onDone});

  final DateTime endsAt;
  final DateTime? serverNow;
  final TextStyle? style;
  final VoidCallback? onDone;

  @override
  State<RfqCountdown> createState() => _RfqCountdownState();
}

class _RfqCountdownState extends State<RfqCountdown> {
  Timer? _timer;
  final _since = Stopwatch();
  bool _done = false;

  @override
  void initState() {
    super.initState();
    _since.start();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      setState(() {});
      if (!_done && _left <= Duration.zero) {
        _done = true;
        widget.onDone?.call();
      }
    });
  }

  @override
  void didUpdateWidget(RfqCountdown old) {
    super.didUpdateWidget(old);
    if (old.serverNow != widget.serverNow || old.endsAt != widget.endsAt) {
      _since
        ..reset()
        ..start();
      _done = false;
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Duration get _left =>
      widget.endsAt.toUtc().difference((widget.serverNow ?? DateTime.now()).toUtc().add(_since.elapsed));

  @override
  Widget build(BuildContext context) => Text(L10n.of(context).rfqTimeLeft(_left), style: widget.style);
}

/// 方式和状态的小标签
class RfqChips extends StatelessWidget {
  const RfqChips({super.key, required this.kind, required this.status, this.extra = const []});

  final RfqKind kind;
  final RfqStatus status;
  final List<Widget> extra;

  @override
  Widget build(BuildContext context) {
    final l = L10n.of(context);
    return Wrap(
      spacing: 6,
      runSpacing: 4,
      children: [
        TagChip(label: l.rfqStatusLabel(status), color: rfqStatusColor(status)),
        TagChip(
          label: l.rfqKindLabel(kind),
          color: kind == RfqKind.reverseAuction ? AppTheme.problem : AppTheme.textSecondary,
          icon: rfqKindIcon(kind),
        ),
        ...extra,
      ],
    );
  }
}

// ---------------- 批发商这边 ----------------

/// tab：open / submitted / closed
final sellerRfqsProvider = FutureProvider.autoDispose.family<List<SellerRfqSummary>, String>(
  (ref, tab) => ref.watch(apiProvider).listSellerRfqs(ref.watch(wholesalerIdProvider), tab: tab),
);

final sellerRfqProvider = FutureProvider.autoDispose.family<SellerRfq, String>(
  (ref, id) => ref.watch(apiProvider).getSellerRfq(id, ref.watch(wholesalerIdProvider)),
);

/// 报价 / 出价 / 回还价之后：列表、那一张、首页的数字都重读
void refreshSellerRfqs(WidgetRef ref, {String? rfqId}) {
  ref.invalidate(sellerRfqsProvider);
  if (rfqId != null) {
    ref.invalidate(sellerRfqProvider(rfqId));
  } else {
    ref.invalidate(sellerRfqProvider);
  }
  ref.invalidate(sellerProcurementProvider);
}

// ---------------- 公司员工这边 ----------------

final companyRfqsProvider = FutureProvider.autoDispose.family<List<RfqSummary>, String>(
  (ref, companyId) => ref.watch(apiProvider).listRfqs(companyId),
);

final companyRfqProvider = FutureProvider.autoDispose.family<Rfq, String>(
  (ref, id) => ref.watch(apiProvider).getRfq(id),
);
