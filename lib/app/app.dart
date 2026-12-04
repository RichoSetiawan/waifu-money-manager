import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../features/accounts/presentation/accounts_screen.dart';
import '../features/characters/presentation/reaction_overlay.dart';
import '../features/dashboard/presentation/dashboard_screen.dart';
import '../features/ledger/presentation/transaction_form_screen.dart';
import '../features/ledger/presentation/transactions_screen.dart';
import '../features/planning/presentation/planning_screen.dart';
import '../features/reports/presentation/reports_screen.dart';
import '../features/settings/presentation/settings_screen.dart';
import 'hide_balances_button.dart';
import 'theme.dart';

/// Root navigator, for screens opened from outside the widget tree (the
/// work alarm).
final appNavigatorKey = GlobalKey<NavigatorState>();

class AegisApp extends StatelessWidget {
  const AegisApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'AegisLedger',
        navigatorKey: appNavigatorKey,
        debugShowCheckedModeBanner: false,
        theme: AegisTheme.light(),
        darkTheme: AegisTheme.dark(),
        home: const HomeShell(),
      );
}

class _Dest {
  const _Dest(this.label, this.icon, this.selectedIcon, this.builder);
  final String label;
  final IconData icon;
  final IconData selectedIcon;
  final Widget Function() builder;
}

final _destinations = <_Dest>[
  _Dest('Ringkasan', Icons.dashboard_outlined, Icons.dashboard, DashboardScreen.new),
  _Dest('Transaksi', Icons.receipt_long_outlined, Icons.receipt_long, TransactionsScreen.new),
  _Dest('Rencana', Icons.flag_outlined, Icons.flag, PlanningScreen.new),
  _Dest('Laporan', Icons.insights_outlined, Icons.insights, ReportsScreen.new),
  _Dest('Akun', Icons.account_balance_wallet_outlined, Icons.account_balance_wallet, AccountsScreen.new),
];

void openSettings(BuildContext context) => Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => Scaffold(appBar: AppBar(title: const Text('Pengaturan')), body: const SettingsScreen()),
    ));

/// Responsive shell: NavigationRail on wide (desktop) layouts, bottom
/// NavigationBar on phones. Same screens/domain on both (TDD §4).
class HomeShell extends ConsumerStatefulWidget {
  const HomeShell({super.key});

  @override
  ConsumerState<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends ConsumerState<HomeShell> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= 840;
    final dest = _destinations[_index];
    final body = ReactionOverlay(
      bottomInset: 88,
      child: KeyedSubtree(key: ValueKey(_index), child: dest.builder()),
    );
    final settingsAction = IconButton(
      tooltip: 'Pengaturan',
      icon: const Icon(Icons.settings_outlined),
      onPressed: () => openSettings(context),
    );
    // The dashboard has its own eye next to the total balance.
    final actions = [if (_index != 0) const HideBalancesButton(), settingsAction];
    final fab = _index == 2
        ? null
        : FloatingActionButton.extended(
            onPressed: () => openTransactionForm(context),
            icon: const Icon(Icons.add),
            label: const Text('Catat'),
          );

    if (wide) {
      return Scaffold(
        floatingActionButton: fab,
        body: Row(children: [
          NavigationRail(
            selectedIndex: _index,
            labelType: NavigationRailLabelType.all,
            onDestinationSelected: (i) => setState(() => _index = i),
            leading: Padding(
              padding: const EdgeInsets.symmetric(vertical: 16),
              child: Icon(Icons.shield, size: 32, color: Theme.of(context).colorScheme.primary),
            ),
            destinations: [
              for (final d in _destinations)
                NavigationRailDestination(icon: Icon(d.icon), selectedIcon: Icon(d.selectedIcon), label: Text(d.label)),
            ],
          ),
          const VerticalDivider(width: 1),
          Expanded(
            child: Column(children: [
              AppBar(title: Text(dest.label), automaticallyImplyLeading: false, actions: actions),
              Expanded(
                child: Align(
                  alignment: Alignment.topCenter,
                  child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 960), child: body),
                ),
              ),
            ]),
          ),
        ]),
      );
    }

    return Scaffold(
      appBar: AppBar(title: Text(dest.label), actions: actions),
      floatingActionButton: fab,
      body: body,
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: [
          for (final d in _destinations)
            NavigationDestination(icon: Icon(d.icon), selectedIcon: Icon(d.selectedIcon), label: d.label),
        ],
      ),
    );
  }
}
