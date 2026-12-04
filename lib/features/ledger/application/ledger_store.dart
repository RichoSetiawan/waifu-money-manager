import '../../../core/events/domain_event.dart';
import '../../accounts/domain/account.dart';
import '../../categories/domain/category.dart';
import '../domain/ledger_transaction.dart';

/// Write-side port for the ledger. Implemented by the Drift repository.
///
/// All calls made inside [transaction] share one database transaction:
/// either every insert (transaction, splits, tags, outbox events) commits,
/// or none does (TDD §5.3, §12.4).
abstract interface class LedgerStore {
  Future<T> transaction<T>(Future<T> Function() action);

  Future<Account?> findAccount(String id);
  Future<void> insertAccount(Account account);
  Future<void> updateAccount(Account account);
  Future<bool> accountHasTransactions(String accountId);

  Future<Map<String, Category>> findCategories(Set<String> ids);
  Future<Category?> findCategory(String id);
  Future<void> insertCategory(Category category);
  Future<void> updateCategory(Category category);

  Future<LedgerEntry?> findTransaction(String id);
  Future<void> insertTransaction(LedgerEntry entry);
  Future<void> markVoided(String id, DateTime atUtc);

  Future<void> appendEvent(DomainEvent event);
}
