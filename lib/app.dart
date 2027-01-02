import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'data/repository.dart';
import 'domain/models.dart';
import 'screens/auth.dart';
import 'screens/expense_detail.dart';
import 'screens/expense_form.dart';
import 'screens/expense_search.dart';
import 'screens/group_detail.dart';
import 'screens/group_settings.dart';
import 'screens/group_start.dart';
import 'screens/history.dart';
import 'screens/home.dart';
import 'screens/members.dart';
import 'screens/profile.dart';
import 'screens/settle.dart';
import 'screens/stats.dart';
import 'state.dart';
import 'ui/theme.dart';
import 'ui/widgets.dart';

class SplitPayApp extends ConsumerWidget {
  const SplitPayApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => MaterialApp.router(
    title: 'SplitPay',
    debugShowCheckedModeBanner: false,
    theme: buildTheme(Brightness.light),
    darkTheme: buildTheme(Brightness.dark),
    locale: const Locale('tr', 'TR'),
    supportedLocales: const [Locale('tr', 'TR')],
    localizationsDelegates: GlobalMaterialLocalizations.delegates,
    routerConfig: ref.watch(routerProvider),
  );
}

final routerProvider = Provider<GoRouter>((ref) {
  final repository = ref.watch(repositoryProvider);
  final session = ValueNotifier(repository.currentUserId);
  ref.listen(userIdProvider, (_, next) => session.value = next.valueOrNull);

  final router = GoRouter(
    refreshListenable: session,
    redirect: (context, state) => _guard(repository, state),
    routes: [
      GoRoute(
        path: '/welcome',
        builder: (_, _) => const WelcomeScreen(),
        routes: [
          GoRoute(path: 'login', builder: (_, _) => const LoginScreen()),
          GoRoute(path: 'register', builder: (_, _) => const RegisterScreen()),
          GoRoute(path: 'forgot', builder: (_, _) => const ForgotPasswordScreen()),
        ],
      ),
      StatefulShellRoute.indexedStack(
        builder: (_, _, shell) => HomeShell(shell: shell),
        branches: [
          StatefulShellBranch(
            routes: [GoRoute(path: '/', builder: (_, _) => const GroupsScreen())],
          ),
          StatefulShellBranch(
            routes: [GoRoute(path: '/notifications', builder: (_, _) => const NotificationsScreen())],
          ),
          StatefulShellBranch(
            routes: [GoRoute(path: '/profile', builder: (_, _) => const ProfileScreen())],
          ),
        ],
      ),
      GoRoute(path: '/profile/edit', builder: (_, _) => const EditProfileScreen()),
      GoRoute(path: '/profile/ibans', builder: (_, _) => const PaymentMethodsScreen()),
      GoRoute(path: '/new-group', builder: (_, _) => const NewGroupScreen()),
      GoRoute(path: '/join', builder: (_, _) => const JoinGroupScreen()),
      GoRoute(
        path: '/groups/:id',
        builder: _withLedger((ledger, _) => GroupScreen(ledger: ledger)),
        routes: [
          _groupRoute('settle', (ledger, _) => SettleScreen(ledger: ledger)),
          _groupRoute(
            'pay',
            (ledger, state) => PaymentScreen(
              ledger: ledger,
              from: state.uri.queryParameters['from']!,
              to: state.uri.queryParameters['to']!,
              amount: int.parse(state.uri.queryParameters['amount']!),
            ),
          ),
          _groupRoute('new-expense', (ledger, _) => ExpenseFormScreen(ledger: ledger)),
          _groupRoute(
            'expenses/:expenseId',
            (ledger, state) =>
                ExpenseDetailScreen(ledger: ledger, expenseId: state.pathParameters['expenseId']!),
          ),
          _groupRoute(
            'expenses/:expenseId/edit',
            (ledger, state) => ExpenseFormScreen(
              ledger: ledger,
              expense: ledger.expenses.where((e) => e.id == state.pathParameters['expenseId']).firstOrNull,
            ),
          ),
          _groupRoute('search', (ledger, _) => ExpenseSearchScreen(ledger: ledger)),
          _groupRoute('members', (ledger, _) => MembersScreen(ledger: ledger)),
          _groupRoute('invite', (ledger, _) => InviteScreen(ledger: ledger)),
          _groupRoute('stats', (ledger, _) => StatsScreen(ledger: ledger)),
          _groupRoute('budgets', (ledger, _) => BudgetsScreen(ledger: ledger)),
          _groupRoute('settings', (ledger, _) => GroupSettingsScreen(ledger: ledger)),
          _groupRoute('history', (ledger, _) => HistoryScreen(ledger: ledger)),
        ],
      ),
    ],
  );
  ref.onDispose(() {
    router.dispose();
    session.dispose();
  });
  return router;
});

String? _guard(Repository repository, GoRouterState state) {
  final signedIn = repository.currentUserId != null;
  final onWelcome = state.matchedLocation.startsWith('/welcome');
  if (!signedIn) return onWelcome ? null : '/welcome';
  return onWelcome ? '/' : null;
}

typedef _LedgerBuilder = Widget Function(Ledger ledger, GoRouterState state);

GoRouterWidgetBuilder _withLedger(_LedgerBuilder build) =>
    (context, state) =>
        LedgerLoader(groupId: state.pathParameters['id']!, builder: (ledger) => build(ledger, state));

GoRoute _groupRoute(String path, _LedgerBuilder build) => GoRoute(path: path, builder: _withLedger(build));
