import 'dart:async';

import '../../../core/events/domain_event.dart';
import '../../../core/events/outbox_dispatcher.dart';
import '../../../core/ids.dart';
import '../data/character_repository.dart';
import '../domain/character_models.dart';
import '../domain/reaction_engine.dart';

/// Broadcasts reactions to the UI layer. Purely in-memory.
///
/// One user action can produce several reactions in a single outbox drain
/// (expense → budget warning → achievement). Between [beginBatch] and
/// [endBatch] reactions are collected; on flush the highest-priority one is
/// delivered first, other *important* ones follow (the overlay queues
/// them) and minor ones are dropped. Outside a batch, reactions are
/// delivered immediately.
class ReactionBus {
  final _controller = StreamController<Reaction>.broadcast();
  final _pending = <Reaction>[];
  int _depth = 0;

  Stream<Reaction> get stream => _controller.stream;

  void emit(Reaction r) {
    if (_depth > 0) {
      _pending.add(r);
    } else if (!_controller.isClosed) {
      _controller.add(r);
    }
  }

  void beginBatch() => _depth++;

  void endBatch() {
    if (_depth == 0) return;
    if (--_depth > 0 || _pending.isEmpty) return;
    final batch = List.of(_pending)..sort((a, b) => b.priority.compareTo(a.priority));
    _pending.clear();
    if (_controller.isClosed) return;
    _controller.add(batch.first);
    for (final r in batch.skip(1)) {
      if (r.priority >= ReactionContexts.importantPriority) _controller.add(r);
    }
  }

  Future<void> dispose() => _controller.close();
}

/// Outbox consumer that turns validated financial events into character
/// reactions (TDD §7, ADVISE "B. Pisahkan karakter dari financial engine").
///
/// It never reads balances or transactions: only the minimal event payload.
/// Idempotent through `character_reactions.event_id`.
class CharacterReactionConsumer implements EventConsumer {
  CharacterReactionConsumer({
    required CharacterRepository repository,
    required Future<List<LoadedCharacter>> Function() characters,
    required ReactionBus bus,
    Clock? clock,
  })  : _repo = repository,
        _characters = characters,
        _bus = bus,
        _clock = clock ?? utcNow;

  final CharacterRepository _repo;
  final Future<List<LoadedCharacter>> Function() _characters;
  final ReactionBus _bus;
  final Clock _clock;

  @override
  String get consumerId => 'character_reactions';

  @override
  bool accepts(String eventType) => ReactionEngine.contextFor(
        DomainEvent(id: '', type: eventType, payload: const {}, createdAtUtc: DateTime.utc(1970)),
      ) != null;

  @override
  Future<void> handle(DomainEvent event) async {
    if (await _repo.hasReaction(event.id)) return;
    final context = ReactionEngine.contextFor(event);
    final now = _clock();
    Reaction? reaction;
    if (context != null) {
      reaction = ReactionEngine.resolve(
        eventId: event.id,
        context: context,
        characters: await _characters(),
        preferences: await _repo.preferences(),
        settings: await _repo.settings(),
        nowUtc: now,
        lastReactionAtUtc: await _repo.lastShownAt(),
      );
    }
    final isNew = await _repo.recordReaction(
      event.id,
      characterKey: reaction?.character.profile.key,
      dialogueId: reaction?.line.id,
      atUtc: now,
    );
    final fresh = now.difference(event.createdAtUtc) < ReactionEngine.staleAfter;
    if (reaction != null && isNew && fresh) _bus.emit(reaction);
  }
}
