import 'package:flutter/material.dart';
import 'package:wholesale_core/wholesale_core.dart';

import '../../app/l10n_x.dart';
import '../../app/theme.dart';
import '../../widgets/common.dart';

/// 卡片最上面的批发商名字（购物车、确认订单、语音订单：一家批发商一张卡）
class WholesalerHeading extends StatelessWidget {
  const WholesalerHeading({super.key, required this.name});

  final String name;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
      child: Row(
        children: [
          const IconBadge(icon: Icons.storefront_outlined, size: 32),
          const SizedBox(width: 10),
          Expanded(child: Text(name, style: Theme.of(context).textTheme.titleMedium)),
        ],
      ),
    );
  }
}

/// 一家批发商的小结：货价、运费、还差多少、预计哪天送到
class GroupSummary extends StatelessWidget {
  const GroupSummary({super.key, required this.group});

  final CartGroup group;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final g = group;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AmountRow(label: l.goodsSubtotal, value: formatRm(g.goodsSubtotalSen)),
        if (g.shippingFeeSen != null)
          AmountRow(
            label: l.shipping,
            value: g.shippingFeeSen == 0 ? l.freeShipping : formatRm(g.shippingFeeSen!),
            valueColor: g.shippingFeeSen == 0 ? AppTheme.confirm : null,
          ),
        if (g.problem == CartProblem.belowMinOrder)
          InfoLine(icon: Icons.error_outline, text: l.shortOfMinOrder(formatRm(g.shortBySen)), color: AppTheme.problem)
        else if (g.problem == CartProblem.notDelivering)
          InfoLine(icon: Icons.error_outline, text: l.problemNotDelivering, color: AppTheme.problem)
        else if (g.shortOfFreeShippingSen != null)
          InfoLine(icon: Icons.lightbulb_outline, text: l.shortOfFreeShipping(formatRm(g.shortOfFreeShippingSen!))),
        if (g.expectedDeliveryDate != null && g.problem == null)
          InfoLine(icon: Icons.local_shipping_outlined, text: l.expectedDelivery(l.date(g.expectedDeliveryDate!))),
      ],
    );
  }
}
