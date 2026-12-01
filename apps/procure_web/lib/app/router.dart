import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

import '../features/auth/login_page.dart';
import '../features/auth/register_page.dart';
import '../features/auth/status_pages.dart';
import '../features/billing/billing_page.dart';
import '../features/browse/browse_page.dart';
import '../features/company/company_page.dart';
import '../features/home/home_page.dart';
import '../features/inbox/inbox_page.dart';
import '../features/invoices/invoices_page.dart';
import '../features/budgets/budgets_page.dart';
import '../features/members/members_page.dart';
import '../features/purchase_orders/purchase_orders_page.dart';
import '../features/receiving/receiving_page.dart';
import '../features/requisitions/approvals_page.dart';
import '../features/requisitions/requisition_page.dart';
import '../features/requisitions/requisitions_page.dart';
import '../features/rfq/rfq_edit_page.dart';
import '../features/rfq/rfq_page.dart';
import '../features/rfq/rfqs_page.dart';
import '../features/rules/rules_page.dart';
import '../features/sites/sites_page.dart';
import '../features/statements/statements_page.dart';
import '../features/suppliers/suppliers_page.dart';
import '../widgets/shell.dart';
import 'session.dart';

const _shellPaths = {
  '/register',
  '/home',
  '/browse',
  '/sites',
  '/members',
  '/billing',
  '/inbox',
  '/company',
  '/requisitions',
  '/approvals',
  '/purchase-orders',
  '/rules',
  '/budgets',
  '/receiving',
  '/invoices',
  '/suppliers',
  '/statements',
  '/rfqs',
  '/rfqs/new',
};

/// 有详情页的（`/requisitions/<id>`、`/purchase-orders/<id>`、`/receiving/<采购单 id>`、`/invoices/<id>`、`/statements/<id>`）
final _detailPath = RegExp(
  r'^/(requisitions|purchase-orders|receiving|invoices|statements|rfqs)/[0-9A-Za-z-]{1,64}$|^/rfqs/[0-9A-Za-z-]{1,64}/edit$',
);

/// 读好了要回去的页面：只接受网页里面的页面，其他一律回首页
String safeReturnTarget(String? from) {
  final uri = from == null ? null : Uri.tryParse(from);
  if (uri == null || uri.hasScheme || uri.hasAuthority) return '/home';
  if (!_shellPaths.contains(uri.path) && !_detailPath.hasMatch(uri.path)) return '/home';
  return uri.toString();
}

/// 没登录 → /login；读取中 → /loading；批发商账号 → /denied；还没有公司 → /register；有公司 → 网页的页面
GoRouter buildRouter(ProcureSession session, {bool demo = false}) {
  return GoRouter(
    initialLocation: '/home',
    refreshListenable: session,
    redirect: (context, state) {
      final path = state.uri.path;
      return switch (session.stage) {
        ProcureStage.loggedOut => path.startsWith('/login') ? null : '/login',
        // 记住本来要去的页面（重新整理、付款回来、别人给的连结），读好了再过去
        ProcureStage.loading || ProcureStage.error =>
          path == '/loading' ? null : '/loading?from=${Uri.encodeQueryComponent(state.uri.toString())}',
        ProcureStage.denied => path == '/denied' ? null : '/denied',
        ProcureStage.noCompany => path == '/register' ? null : '/register',
        ProcureStage.ready =>
          path == '/loading'
              ? safeReturnTarget(state.uri.queryParameters['from'])
              : path == '/' || path.startsWith('/login') || path == '/denied'
              ? '/home'
              : null,
      };
    },
    routes: [
      GoRoute(
        path: '/login',
        builder: (_, _) => const LoginPage(),
        routes: [
          GoRoute(
            path: 'otp',
            builder: (_, state) => OtpPage(phone: state.uri.queryParameters['phone'] ?? ''),
          ),
        ],
      ),
      GoRoute(path: '/loading', builder: (_, _) => const LoadingPage()),
      GoRoute(path: '/denied', builder: (_, _) => const DeniedPage()),
      GoRoute(path: '/register', builder: (_, _) => const RegisterCompanyPage()),
      ShellRoute(
        builder: (context, state, child) => ProcureShell(location: state.uri.path, demo: demo, child: child),
        routes: [
          GoRoute(path: '/home', builder: (_, _) => const HomePage()),
          GoRoute(
            path: '/browse',
            builder: (_, state) => BrowsePage(initialSiteId: state.uri.queryParameters['site']),
          ),
          GoRoute(
            path: '/requisitions',
            builder: (_, _) => const RequisitionsPage(),
            routes: [
              GoRoute(
                path: ':id',
                builder: (_, state) => RequisitionPage(requisitionId: state.pathParameters['id']!),
              ),
            ],
          ),
          GoRoute(path: '/approvals', builder: (_, _) => const ApprovalsPage()),
          GoRoute(
            path: '/purchase-orders',
            builder: (_, _) => const PurchaseOrdersPage(),
            routes: [
              GoRoute(
                path: ':id',
                builder: (_, state) => PurchaseOrderPage(poId: state.pathParameters['id']!),
              ),
            ],
          ),
          GoRoute(
            path: '/receiving',
            builder: (_, _) => const ReceivingPage(),
            routes: [
              GoRoute(
                path: ':id',
                builder: (_, state) => ReceivePage(poId: state.pathParameters['id']!),
              ),
            ],
          ),
          GoRoute(
            path: '/invoices',
            builder: (_, _) => const InvoicesPage(),
            routes: [
              GoRoute(
                path: ':id',
                builder: (_, state) => InvoicePage(invoiceId: state.pathParameters['id']!),
              ),
            ],
          ),
          GoRoute(path: '/suppliers', builder: (_, _) => const SuppliersPage()),
          GoRoute(
            path: '/statements',
            builder: (_, _) => const StatementsPage(),
            routes: [
              GoRoute(
                path: ':id',
                builder: (_, state) => StatementPage(statementId: state.pathParameters['id']!),
              ),
            ],
          ),
          GoRoute(
            path: '/rfqs',
            builder: (_, _) => const RfqsPage(),
            routes: [
              GoRoute(path: 'new', builder: (_, _) => const RfqEditPage()),
              GoRoute(
                path: ':id',
                builder: (_, state) =>
                    RfqPage(key: ValueKey(state.pathParameters['id']), rfqId: state.pathParameters['id']!),
                routes: [
                  GoRoute(
                    path: 'edit',
                    builder: (_, state) => RfqEditPage(rfqId: state.pathParameters['id']),
                  ),
                ],
              ),
            ],
          ),
          GoRoute(path: '/rules', builder: (_, _) => const RulesPage()),
          GoRoute(path: '/budgets', builder: (_, _) => const BudgetsPage()),
          GoRoute(path: '/sites', builder: (_, _) => const SitesPage()),
          GoRoute(path: '/members', builder: (_, _) => const MembersPage()),
          GoRoute(path: '/billing', builder: (_, _) => const BillingPage()),
          GoRoute(path: '/inbox', builder: (_, _) => const InboxPage()),
          GoRoute(path: '/company', builder: (_, _) => const CompanyPage()),
        ],
      ),
    ],
  );
}
