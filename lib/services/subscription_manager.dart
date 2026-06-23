import 'package:flutter/foundation.dart';

/// A single tradable instrument identified by segment + ID.
class InstrumentToken {
  final int exchangeSegment;
  final int exchangeInstrumentID;

  const InstrumentToken({
    required this.exchangeSegment,
    required this.exchangeInstrumentID,
  });

  Map<String, int> toMap() => {
        'exchangeSegment': exchangeSegment,
        'exchangeInstrumentID': exchangeInstrumentID,
      };

  String get key => '${exchangeSegment}_$exchangeInstrumentID';

  @override
  bool operator ==(Object other) =>
      other is InstrumentToken && other.key == key;

  @override
  int get hashCode => key.hashCode;

  @override
  String toString() => key;
}

typedef SubscriptionApiCallback = Future<bool> Function(
  List<Map<String, int>> instruments,
  int xtsMessageCode,
);

class SubscriptionManager {
  final Map<int, Set<InstrumentToken>> _active = {};
  final List<_PendingRequest> _queue = [];

  SubscriptionApiCallback? _onSubscribe;
  SubscriptionApiCallback? _onUnsubscribe;
  bool _connected = false;

  void setCallbacks({
    required SubscriptionApiCallback onSubscribe,
    required SubscriptionApiCallback onUnsubscribe,
  }) {
    _onSubscribe = onSubscribe;
    _onUnsubscribe = onUnsubscribe;
  }

  void onConnected() {
    _connected = true;
    debugPrint('[INFO] SubscriptionManager: connected — resubscribing & flushing queue');
    _resubscribeAll();
    _flushQueue();
  }

  void onDisconnected() {
    _connected = false;
    debugPrint('[INFO] SubscriptionManager: disconnected');
  }

  Future<void> subscribe(
    List<InstrumentToken> tokens, {
    int messageCode = 1501,
  }) async {
    final set = _active.putIfAbsent(messageCode, () => {});
    final novel = tokens.where((t) => !set.contains(t)).toList();

    if (novel.isEmpty) {
      debugPrint('[DEBUG] Subscribe: all tokens already active for code=$messageCode');
      return;
    }

    set.addAll(novel);
    debugPrint('[INFO] Subscribe: ${novel.map((t) => t.key).toList()} code=$messageCode');

    if (!_connected) {
      debugPrint('[INFO] Subscribe: queued (socket not joined yet)');
      _queue.add(_PendingRequest(tokens: novel, messageCode: messageCode, subscribe: true));
      return;
    }

    await _onSubscribe?.call(novel.map((t) => t.toMap()).toList(), messageCode);
  }

  Future<void> unsubscribe(
    List<InstrumentToken> tokens, {
    int messageCode = 1501,
  }) async {
    final set = _active[messageCode];
    if (set == null) return;

    final toRemove = tokens.where((t) => set.contains(t)).toList();
    if (toRemove.isEmpty) return;

    set.removeAll(toRemove);
    debugPrint('[INFO] Unsubscribe: ${toRemove.map((t) => t.key).toList()} code=$messageCode');

    if (!_connected) return;

    await _onUnsubscribe?.call(
      toRemove.map((t) => t.toMap()).toList(),
      messageCode,
    );
  }

  bool isSubscribed(InstrumentToken token, {int messageCode = 1501}) =>
      _active[messageCode]?.contains(token) ?? false;

  Map<int, Set<String>> get activeKeys => {
        for (final e in _active.entries)
          e.key: e.value.map((t) => t.key).toSet(),
      };

  Future<void> _resubscribeAll() async {
    for (final entry in _active.entries) {
      if (entry.value.isEmpty) continue;
      final instruments = entry.value.map((t) => t.toMap()).toList();
      debugPrint('[INFO] Resubscribing ${instruments.length} token(s) for code=${entry.key}');
      await _onSubscribe?.call(instruments, entry.key);
    }
  }

  Future<void> _flushQueue() async {
    final pending = List<_PendingRequest>.of(_queue);
    _queue.clear();

    for (final req in pending) {
      debugPrint('[INFO] Flushing queued ${req.subscribe ? "subscribe" : "unsubscribe"}: ${req.tokens.length} token(s) code=${req.messageCode}');
      final fn = req.subscribe ? _onSubscribe : _onUnsubscribe;
      await fn?.call(req.tokens.map((t) => t.toMap()).toList(), req.messageCode);
    }
  }
}

class _PendingRequest {
  final List<InstrumentToken> tokens;
  final int messageCode;
  final bool subscribe;

  const _PendingRequest({
    required this.tokens,
    required this.messageCode,
    required this.subscribe,
  });
}
