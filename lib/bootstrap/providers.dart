import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart' show rootBundle;
import 'package:path_provider/path_provider.dart' show getTemporaryDirectory;

import 'package:flutter/foundation.dart' show debugPrint;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/database/app_database.dart';
import '../core/events/outbox_dispatcher.dart';
import '../core/time/report_period.dart';
import '../core/time/time_zones.dart';
import '../features/accounts/domain/account.dart';
import '../features/backup_restore/data/backup_service.dart';
import '../features/budgets/application/budget_service.dart';
import '../features/budgets/data/budget_repository.dart';
import '../features/budgets/domain/budget.dart';
import '../features/gamification/application/gamification_service.dart';
import '../features/gamification/data/gamification_repository.dart';
import '../features/gamification/domain/gamification_rules.dart';
import '../features/goals/application/goal_service.dart';
import '../features/goals/data/goal_repository.dart';
import '../features/goals/domain/goal.dart';
import '../features/receipts/application/receipt_scanner.dart';
import '../features/receipts/data/ocr_engines.dart';
import '../features/categories/domain/category.dart';
import '../features/characters/application/character_reaction_consumer.dart';
import '../features/characters/application/bundled_voice.dart';
import '../features/characters/application/character_voice.dart';
import '../platform/tts/tts_engine.dart';
import '../platform/tts/tts_model_store.dart';
import '../features/characters/data/character_repository.dart';
import '../features/characters/data/pack_store.dart';
import '../features/characters/domain/character_models.dart';
import '../platform/audio/voice_player.dart';
import '../features/ledger/application/ledger_service.dart';
import '../features/ledger/data/drift_ledger_store.dart';
import '../features/ledger/data/ledger_queries.dart';
import '../features/ledger/domain/ledger_math.dart';
import '../features/ledger/domain/ledger_transaction.dart';
import '../features/settings/data/settings_repository.dart';
import '../features/work_reminder/data/work_reminder_repository.dart';
import '../features/work_reminder/domain/work_reminder.dart';
import '../platform/alarm/alarm_platform.dart';

/// Composition root. Business rules live in domain/application classes;
/// providers only wire dependencies and expose reactive read models.

final databaseProvider = Provider<AppDatabase>((ref) => throw UnimplementedError('overridden in bootstrap'));

/// Name of the active cipher (e.g. `chacha20`), or null when unencrypted
/// (only possible in tests). Shown on the settings screen.
final cipherNameProvider = Provider<String?>((ref) => null);

/// Closes the current database and re-runs bootstrap (used after restore).
final appRestartProvider = Provider<Future<void> Function()>((ref) => () async {});

final backupServiceProvider = Provider<BackupService>((ref) => BackupService(ref.watch(databaseProvider)));

final ledgerStoreProvider = Provider<DriftLedgerStore>((ref) => DriftLedgerStore(ref.watch(databaseProvider)));

final ledgerQueriesProvider = Provider<LedgerQueries>((ref) => LedgerQueries(ref.watch(databaseProvider)));

final settingsRepositoryProvider =
    Provider<SettingsRepository>((ref) => SettingsRepository(ref.watch(databaseProvider)));

/// Outbox consumers, in delivery order. Budgets/goals/gamification may
/// emit follow-up events, which the same drain delivers afterwards.
final eventConsumersProvider = Provider<List<EventConsumer>>((ref) => [
      BudgetMonitor(ref.watch(databaseProvider)),
      GoalAutoAllocator(ref.watch(databaseProvider), ref.watch(goalServiceProvider)),
      ref.watch(gamificationServiceProvider),
      CharacterReactionConsumer(
        repository: ref.watch(characterRepositoryProvider),
        bus: ref.watch(reactionBusProvider),
        characters: () async => ref.read(loadedCharactersProvider.future),
      ),
    ]);

// ---------------------------------------------------------- characters (M4)

/// `<app support>/packs` — overridden in bootstrap and tests.
final packsRootProvider = Provider<Directory>((ref) => throw UnimplementedError('overridden in bootstrap'));

/// Asset path of the bundled fan-made pack; null disables it (tests).
final bundledPackAssetProvider = Provider<String?>((ref) => 'assets/packs/aegis_fanmade.zip');

final packStoreProvider =
    Provider<PackStore>((ref) => PackStore(ref.watch(databaseProvider), root: ref.watch(packsRootProvider)));

final characterRepositoryProvider =
    Provider<CharacterRepository>((ref) => CharacterRepository(ref.watch(databaseProvider)));

final reactionBusProvider = Provider<ReactionBus>((ref) {
  final bus = ReactionBus();
  ref.onDispose(bus.dispose);
  return bus;
});

final voicePlayerProvider = Provider<VoicePlayer>((ref) {
  final player = JustAudioVoicePlayer();
  ref.onDispose(player.dispose);
  return player;
});

// --------------------------------------------------------- offline TTS (M6)

/// `<app support>/tts` — next to the packs folder, never in backups.
final ttsRootProvider =
    Provider<Directory>((ref) => Directory('${ref.watch(packsRootProvider).parent.path}${Platform.pathSeparator}tts'));

final ttsModelStoreProvider = Provider<TtsModelStore>((ref) => TtsModelStore(ref.watch(ttsRootProvider)));

final ttsEngineProvider = Provider<TtsEngine>((ref) {
  final engine = SherpaTtsEngine();
  ref.onDispose(engine.dispose);
  return engine;
});

final characterVoiceServiceProvider = Provider<CharacterVoiceService>((ref) => CharacterVoiceService(
      engine: ref.watch(ttsEngineProvider),
      models: ref.watch(ttsModelStoreProvider),
      cacheRoot: ref.watch(cacheDirectoryProvider),
    ));

/// Asset folder of the voice model shipped with the app; null disables it
/// (tests).
final bundledTtsAssetDirProvider = Provider<String?>((ref) => 'assets/tts/supertonic-3');

final bundledVoiceProvider = Provider<BundledVoice?>((ref) {
  final dir = ref.watch(bundledTtsAssetDirProvider);
  if (dir == null) return null;
  return BundledVoice(
    assetDir: dir,
    loadAsset: (asset) async {
      final data = await rootBundle.load(asset);
      return data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
    },
    service: ref.watch(characterVoiceServiceProvider),
    store: ref.watch(ttsModelStoreProvider),
    repository: ref.watch(characterRepositoryProvider),
  );
});

/// Installed voice model (null = none). Invalidate after install/remove.
final ttsModelProvider = FutureProvider<TtsModelInfo?>((ref) => ref.watch(ttsModelStoreProvider).active());

final voiceOverridesProvider = StreamProvider<Map<String, VoiceOverride>>(
    (ref) => ref.watch(characterRepositoryProvider).watchVoiceOverrides());

final installedPacksProvider = StreamProvider((ref) => ref.watch(packStoreProvider).watchInstalled());

/// Installs/updates the bundled pack once, then loads all enabled packs.
/// Reloads whenever the installed-pack table changes.
final loadedPacksProvider = FutureProvider<List<InstalledPack>>((ref) async {
  final store = ref.watch(packStoreProvider);
  ref.watch(installedPacksProvider);
  final asset = ref.read(bundledPackAssetProvider);
  if (asset != null) {
    try {
      final data = await rootBundle.load(asset);
      await store.ensureBundled(data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes));
    } catch (e) {
      debugPrint('characters: bundled pack unavailable (${e.runtimeType})');
    }
  }
  return store.loadEnabled(onError: (id, e) => debugPrint('characters: pack $id skipped (${e.runtimeType})'));
});

final loadedCharactersProvider = FutureProvider<List<LoadedCharacter>>((ref) async =>
    [for (final p in await ref.watch(loadedPacksProvider.future)) ...p.pack.characters]);

/// pack id → reader, used to resolve image/audio files.
final packReadersProvider = Provider<Map<String, DirectoryPackReader>>((ref) => {
      for (final p in ref.watch(loadedPacksProvider).value ?? const <InstalledPack>[])
        p.pack.manifest.packId: p.reader,
    });

final characterSettingsProvider =
    StreamProvider<CharacterSettings>((ref) => ref.watch(characterRepositoryProvider).watchSettings());

final characterPreferencesProvider = StreamProvider<Map<String, CharacterPreference>>(
    (ref) => ref.watch(characterRepositoryProvider).watchPreferences());

final outboxDispatcherProvider = Provider<OutboxDispatcher>((ref) => OutboxDispatcher(
      store: ref.watch(ledgerStoreProvider),
      consumers: ref.watch(eventConsumersProvider),
      onDrainStart: ref.watch(reactionBusProvider).beginBatch,
      onDrainEnd: ref.watch(reactionBusProvider).endBatch,
      onConsumerError: (consumer, type, error) {
        // IDs/types only — never financial payload (TDD §12.3).
        debugPrint('outbox: consumer $consumer failed on $type (${error.runtimeType})');
      },
    ));

final ledgerServiceProvider = Provider<LedgerService>((ref) {
  final dispatcher = ref.watch(outboxDispatcherProvider);
  return LedgerService(
    store: ref.watch(ledgerStoreProvider),
    onCommitted: () => unawaited(dispatcher.drain()),
  );
});

// ------------------------------------------- goals, budgets, gamification (M3)

/// Drains the outbox after a command commits. Read lazily to avoid a
/// provider cycle (the dispatcher's consumers use these services too).
void Function() _drainAfterCommit(Ref ref) => () => unawaited(ref.read(outboxDispatcherProvider).drain());

Future<String> _currentZone(Ref ref) async {
  final z = await ref.read(settingsRepositoryProvider).readRaw(SettingsRepository.keyTimezone);
  return (z != null && TimeZones.isSupported(z)) ? z : TimeZones.defaultZone;
}

final budgetRepositoryProvider = Provider<BudgetRepository>((ref) => BudgetRepository(ref.watch(databaseProvider)));

final budgetServiceProvider = Provider<BudgetService>(
    (ref) => BudgetService(ref.watch(databaseProvider), onCommitted: _drainAfterCommit(ref)));

final goalServiceProvider =
    Provider<GoalService>((ref) => GoalService(ref.watch(databaseProvider), onCommitted: _drainAfterCommit(ref)));

final goalRepositoryProvider = Provider<GoalRepository>((ref) => ref.watch(goalServiceProvider).repository);

final gamificationServiceProvider = Provider<GamificationService>((ref) => GamificationService(
      ref.watch(databaseProvider),
      timezone: () => _currentZone(ref),
      onCommitted: _drainAfterCommit(ref),
    ));

final gamificationRepositoryProvider =
    Provider<GamificationRepository>((ref) => ref.watch(gamificationServiceProvider).repository);

final budgetUsageProvider = StreamProvider<List<BudgetUsage>>((ref) {
  final tz = ref.watch(timezoneProvider).asData?.value ?? TimeZones.defaultZone;
  return ref.watch(budgetRepositoryProvider).watchUsage(DateTime.now().toUtc(), tz);
});

final goalProgressProvider =
    StreamProvider<List<GoalProgress>>((ref) => ref.watch(goalRepositoryProvider).watchProgress());

final pendingProposalsProvider =
    StreamProvider<List<PendingProposal>>((ref) => ref.watch(goalRepositoryProvider).watchPending());

final goalContributionsProvider = StreamProvider.family<List<GoalContribution>, String>(
    (ref, goalId) => ref.watch(goalRepositoryProvider).watchContributions(goalId));

final allocatedByCurrencyProvider =
    StreamProvider<Map<String, int>>((ref) => ref.watch(goalRepositoryProvider).watchAllocatedByCurrency());

final gamificationEnabledProvider =
    StreamProvider<bool>((ref) => ref.watch(gamificationRepositoryProvider).watchEnabled());

final totalXpProvider = StreamProvider<int>((ref) => ref.watch(gamificationRepositoryProvider).watchTotalXp());

final levelInfoProvider = Provider<LevelInfo>((ref) => LevelPolicy.of(ref.watch(totalXpProvider).asData?.value ?? 0));

final xpHistoryProvider =
    StreamProvider<List<XpEntry>>((ref) => ref.watch(gamificationRepositoryProvider).watchHistory());

final activeDaysProvider =
    StreamProvider<Set<int>>((ref) => ref.watch(gamificationRepositoryProvider).watchActiveDays());

final streakStatusProvider = Provider<StreakStatus>((ref) {
  final tz = ref.watch(timezoneProvider).asData?.value ?? TimeZones.defaultZone;
  final today = StreakPolicy.dayNumber(TimeZones.toWallClock(DateTime.now().toUtc(), tz));
  return StreakPolicy.compute(ref.watch(activeDaysProvider).asData?.value ?? const {}, today);
});

final unlockedAchievementsProvider = StreamProvider<Map<String, DateTime>>(
    (ref) => ref.watch(gamificationRepositoryProvider).watchUnlocked());

// ------------------------------------------------------------ receipts (M5)

/// Local OCR engine: ML Kit on mobile, Tesseract sidecar on desktop.
final ocrEngineProvider = Provider<OcrEngine>((ref) {
  if (Platform.isAndroid || Platform.isIOS) return MlKitOcrEngine();
  if (Platform.isWindows || Platform.isMacOS || Platform.isLinux) return TesseractOcrEngine();
  return UnsupportedOcrEngine();
});

/// App cache directory; overridden in tests.
final cacheDirectoryProvider = Provider<Future<Directory> Function()>((ref) => getTemporaryDirectory);

final receiptTempStoreProvider =
    Provider<ReceiptTempStore>((ref) => ReceiptTempStore(ref.watch(cacheDirectoryProvider)));

final receiptScannerProvider = Provider<ReceiptScanner>(
    (ref) => ReceiptScanner(engine: ref.watch(ocrEngineProvider), temp: ref.watch(receiptTempStoreProvider)));

// ------------------------------------------------------------- read models

final secureScreenProvider =
    StreamProvider<bool>((ref) => ref.watch(settingsRepositoryProvider).watchSecureScreen());

/// Balances and summaries hidden behind the eye toggle.
final hideBalancesProvider =
    StreamProvider<bool>((ref) => ref.watch(settingsRepositoryProvider).watchHideBalances());

final timezoneProvider = StreamProvider<String>((ref) => ref.watch(settingsRepositoryProvider).watchTimezone());

final accountBalancesProvider = StreamProvider<List<AccountBalance>>(
    (ref) => ref.watch(ledgerQueriesProvider).watchAccountBalances());

final allAccountBalancesProvider = StreamProvider<List<AccountBalance>>(
    (ref) => ref.watch(ledgerQueriesProvider).watchAccountBalances(includeArchived: true));

final activeAccountsProvider =
    StreamProvider<List<Account>>((ref) => ref.watch(ledgerQueriesProvider).watchAccounts());

/// Includes archived accounts so history can still show their names.
final accountNamesProvider = StreamProvider<Map<String, String>>((ref) => ref
    .watch(ledgerQueriesProvider)
    .watchAccounts(includeArchived: true)
    .map((list) => {for (final a in list) a.id: a.name}));

final activeCategoriesProvider = StreamProvider.family<List<Category>, CategoryKind>(
    (ref, kind) => ref.watch(ledgerQueriesProvider).watchCategories(kind: kind));

final allCategoriesProvider = StreamProvider<List<Category>>(
    (ref) => ref.watch(ledgerQueriesProvider).watchCategories(includeArchived: true));

final categoryByIdProvider = Provider<Map<String, Category>>((ref) {
  final list = ref.watch(allCategoriesProvider).asData?.value ?? const <Category>[];
  return {for (final c in list) c.id: c};
});

final cashFlowProvider = StreamProvider.family<CashFlow, ReportPeriod>(
    (ref, period) => ref.watch(ledgerQueriesProvider).watchCashFlow(period));

final categoryTotalsProvider = StreamProvider.family<List<CategoryTotal>, (ReportPeriod, TransactionType)>(
    (ref, key) => ref.watch(ledgerQueriesProvider).watchCategoryTotals(key.$1, key.$2));

// ------------------------------------------------------------ work reminder

final workReminderRepositoryProvider =
    Provider<WorkReminderRepository>((ref) => WorkReminderRepository(ref.watch(databaseProvider)));

final workReminderSettingsProvider =
    StreamProvider<WorkReminderSettings>((ref) => ref.watch(workReminderRepositoryProvider).watchSettings());

/// Late/absent counts of the current calendar month (device local time).
final attendanceThisMonthProvider = StreamProvider<AttendanceMonth>((ref) =>
    ref.watch(workReminderRepositoryProvider).watchMonth(AttendanceMonth.keyOf(DateTime.now())));

/// Native alarm on Android; in-app checks elsewhere (desktop, tests).
final alarmPlatformProvider = Provider<AlarmPlatform>((ref) {
  final p = Platform.isAndroid ? AndroidAlarmPlatform() : InAppAlarmPlatform();
  return p;
});
