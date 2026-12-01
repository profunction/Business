import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/l10n_x.dart';
import '../../app/providers.dart';
import '../../app/theme.dart';
import '../../widgets/common.dart';

/// 登录后读取「我是谁」的时候；读不到（例如没网络）就给「再试一次」
class LoadingPage extends ConsumerWidget {
  const LoadingPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(sessionProvider);
    final error = session.error;
    return Scaffold(
      body: SafeArea(
        child: error == null
            ? const Center(child: CircularProgressIndicator())
            : Column(
                children: [
                  Expanded(
                    child: ErrorView(error: error, onRetry: session.refresh),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: TextButton(onPressed: session.signOut, child: Text(context.l10n.logout)),
                  ),
                ],
              ),
      ),
    );
  }
}

class AdminPlaceholderPage extends ConsumerWidget {
  const AdminPlaceholderPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) =>
      _MessagePage(icon: Icons.support_agent, title: context.l10n.appTitle, message: context.l10n.adminUseWeb);
}

class _MessagePage extends ConsumerWidget {
  const _MessagePage({required this.icon, required this.title, required this.message});

  final IconData icon;
  final String title;
  final String message;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 56, color: AppTheme.textSecondary),
              const SizedBox(height: 16),
              Text(message, textAlign: TextAlign.center, style: Theme.of(context).textTheme.titleMedium),
            ],
          ),
        ),
      ),
      bottomNavigationBar: BottomAction(
        child: OutlinedButton(onPressed: ref.read(sessionProvider).signOut, child: Text(l.logout)),
      ),
    );
  }
}
