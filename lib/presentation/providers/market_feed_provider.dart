import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/entities/market_feed_entity.dart';
import 'socket_provider.dart';

export '../../domain/entities/market_feed_entity.dart';

// ─── Notifier ─────────────────────────────────────────────────────────────────

/// Maintains a keyed map of the latest [MarketFeedEntity] per instrument.
class MarketFeedNotifier extends StateNotifier<Map<int, MarketFeedEntity>> {
  MarketFeedNotifier() : super({});

  void onFeedEntity(MarketFeedEntity entity) {
    state = Map.unmodifiable({
      ...state,
      entity.exchangeInstrumentID: entity,
    });
  }

  void remove(int instrumentID) {
    final next = Map<int, MarketFeedEntity>.from(state)..remove(instrumentID);
    state = Map.unmodifiable(next);
  }

  void clear() => state = const {};
}

// ─── Providers ────────────────────────────────────────────────────────────────

/// Full market data map: `instrumentID → MarketFeedEntity`.
/// Updated every time a new binary packet is decoded.
final marketFeedProvider =
    StateNotifierProvider<MarketFeedNotifier, Map<int, MarketFeedEntity>>((ref) {
  final notifier = MarketFeedNotifier();
  final repo = ref.watch(marketFeedRepositoryProvider);

  final sub = repo.feedStream.listen(notifier.onFeedEntity);
  ref.onDispose(sub.cancel);

  return notifier;
});

/// Single instrument feed by ID — returns `null` if not yet received.
final instrumentFeedProvider =
    Provider.family<MarketFeedEntity?, int>((ref, instrumentId) {
  return ref.watch(marketFeedProvider)[instrumentId];
});

/// Stream of every incoming [MarketFeedEntity] (for watchlist / chart updates).
final marketFeedStreamProvider = StreamProvider<MarketFeedEntity>((ref) {
  return ref.watch(marketFeedRepositoryProvider).feedStream;
});
