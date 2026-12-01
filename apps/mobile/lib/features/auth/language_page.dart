import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../widgets/common.dart';

/// 第一次打开：三个按钮选语言（每个按钮用它自己的语言写）
class LanguagePage extends ConsumerWidget {
  const LanguagePage({super.key, this.popAfterChoose = false});

  /// 从「设定」进来时，选完就回去
  final bool popAfterChoose;

  static const options = [('zh', '华文'), ('en', 'English'), ('ms', 'Bahasa Melayu')];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final current = ref.watch(sessionProvider.select((s) => s.localeCode));
    Future<void> choose(String code) async {
      await ref.read(sessionProvider).setLocale(code);
      if (popAfterChoose && context.mounted) Navigator.of(context).pop();
    }

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Center(child: IconBadge(icon: Icons.translate, size: 64)),
              const SizedBox(height: 20),
              Text(
                '请选择语言\nChoose language\nPilih bahasa',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 28),
              for (final (code, label) in options) ...[
                // 现在用的语言是实心的，其他是白底细框
                if (current == code)
                  FilledButton(key: Key('lang-$code'), onPressed: () => choose(code), child: Text(label))
                else
                  OutlinedButton(
                    key: Key('lang-$code'),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size.fromHeight(48),
                      backgroundColor: Colors.white,
                    ),
                    onPressed: () => choose(code),
                    child: Text(label),
                  ),
                const SizedBox(height: 12),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
