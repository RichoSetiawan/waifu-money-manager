import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/formatting.dart';
import '../../../bootstrap/providers.dart';
import '../data/ledger_queries.dart';
import '../domain/ledger_transaction.dart';
import 'transaction_tile.dart';

/// Paged ledger (50 rows per load window, keyset pagination — TDD §13).
class TransactionsScreen extends ConsumerStatefulWidget {
  const TransactionsScreen({super.key, this.initialFilter = const TransactionFilter()});
  final TransactionFilter initialFilter;

  @override
  ConsumerState<TransactionsScreen> createState() => _TransactionsScreenState();
}

class _TransactionsScreenState extends ConsumerState<TransactionsScreen> {
  late TransactionFilter _filter = widget.initialFilter;
  final _entries = <LedgerEntry>[];
  PageCursor? _next;
  bool _loading = false;
  bool _reachedEnd = false;
  int _generation = 0;
  StreamSubscription<void>? _changes;
  Timer? _searchDebounce;
  final _scroll = ScrollController();

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_onScroll);
    _changes = ref.read(ledgerQueriesProvider).watchLedgerChanges().listen((_) => _reload());
    _reload();
  }

  @override
  void dispose() {
    _changes?.cancel();
    _searchDebounce?.cancel();
    _scroll.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_scroll.position.pixels > _scroll.position.maxScrollExtent - 400) _loadMore();
  }

  Future<void> _reload() async {
    final gen = ++_generation;
    setState(() {
      _entries.clear();
      _next = null;
      _reachedEnd = false;
      _loading = false;
    });
    await _loadMore(generation: gen);
  }

  Future<void> _loadMore({int? generation}) async {
    if (_loading || _reachedEnd) return;
    final gen = generation ?? _generation;
    setState(() => _loading = true);
    try {
      final page = await ref.read(ledgerQueriesProvider).page(_filter, after: _next);
      if (!mounted || gen != _generation) return; // stale response
      setState(() {
        _entries.addAll(page.entries);
        _next = page.next;
        _reachedEnd = page.next == null;
      });
    } catch (e) {
      if (mounted) showError(context, e);
    } finally {
      if (mounted && gen == _generation) setState(() => _loading = false);
    }
  }

  void _setFilter(TransactionFilter f) {
    _filter = f;
    _reload();
  }

  @override
  Widget build(BuildContext context) {
    final items = <Widget>[];
    String? lastDay;
    for (final e in _entries) {
      final day = formatDayKey(e.occurredAtUtc, e.timezoneId);
      if (day != lastDay) {
        lastDay = day;
        items.add(Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
          child: Text(formatDate(e.occurredAtUtc, e.timezoneId),
              style: Theme.of(context).textTheme.labelLarge?.copyWith(color: Theme.of(context).colorScheme.primary)),
        ));
      }
      items.add(TransactionTile(entry: e));
    }

    return Column(children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
        child: TextField(
          decoration: const InputDecoration(
            prefixIcon: Icon(Icons.search),
            hintText: 'Cari merchant atau catatan',
            isDense: true,
          ),
          onChanged: (v) {
            _searchDebounce?.cancel();
            _searchDebounce = Timer(const Duration(milliseconds: 300),
                () => _setFilter(_filter.copyWith(search: () => v.isEmpty ? null : v)));
          },
        ),
      ),
      SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Row(children: [
          ChoiceChip(
            label: const Text('Semua'),
            selected: _filter.type == null,
            onSelected: (_) => _setFilter(_filter.copyWith(type: () => null)),
          ),
          for (final t in TransactionType.values) ...[
            const SizedBox(width: 8),
            ChoiceChip(
              label: Text(t.label),
              selected: _filter.type == t,
              onSelected: (_) => _setFilter(_filter.copyWith(type: () => t)),
            ),
          ],
        ]),
      ),
      Expanded(
        child: _entries.isEmpty && !_loading
            ? const Center(child: Text('Belum ada transaksi.'))
            : ListView(
                controller: _scroll,
                padding: const EdgeInsets.only(bottom: 96),
                children: [
                  ...items,
                  if (_loading) const Padding(padding: EdgeInsets.all(16), child: Center(child: CircularProgressIndicator())),
                  if (!_loading && !_reachedEnd)
                    Center(child: TextButton(onPressed: _loadMore, child: const Text('Muat lagi'))),
                ],
              ),
      ),
    ]);
  }
}
