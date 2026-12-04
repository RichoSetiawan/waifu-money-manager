import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../bootstrap/providers.dart';

/// The "eye" toggle that hides balances and summaries (stored, so it stays
/// hidden after restarting the app).
class HideBalancesButton extends ConsumerWidget {
  const HideBalancesButton({super.key, this.color});
  final Color? color;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final hidden = ref.watch(hideBalancesProvider).asData?.value ?? false;
    return IconButton(
      tooltip: hidden ? 'Tampilkan saldo' : 'Sembunyikan saldo',
      color: color,
      icon: Icon(hidden ? Icons.visibility_off_outlined : Icons.visibility_outlined),
      onPressed: () => ref.read(settingsRepositoryProvider).setHideBalances(!hidden),
    );
  }
}
