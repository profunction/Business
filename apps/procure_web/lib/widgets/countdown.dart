import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../app/l10n_x.dart';
import '../app/procure_text.dart';
import '../app/providers.dart';

/// 离 [endsAt] 还有多久，每秒跳一次。「现在」用 api.now()（示范模式的钟从样本导出的那一刻开始走，
/// 所以示范里的倒数不会跟着今天几号变）。到了就显示「已截止」，叫一次 [onDone]
class Countdown extends ConsumerStatefulWidget {
  const Countdown({super.key, required this.endsAt, this.style, this.onDone});

  final DateTime endsAt;
  final TextStyle? style;
  final VoidCallback? onDone;

  @override
  ConsumerState<Countdown> createState() => _CountdownState();
}

class _CountdownState extends ConsumerState<Countdown> {
  Timer? _timer;
  bool _done = false;

  @override
  void initState() {
    super.initState();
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
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Duration get _left => widget.endsAt.toUtc().difference(ref.read(apiProvider).now().toUtc());

  @override
  Widget build(BuildContext context) => Text(context.l10n.timeLeft(_left), style: widget.style);
}
