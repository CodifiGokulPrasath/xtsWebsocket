import 'dart:async';

import '../../domain/entities/market_feed_entity.dart';
import '../../services/socket_service.dart';
import '../datasource/socket_datasource.dart';

/// Repository contract consumed by the presentation layer.
abstract class MarketFeedRepository {
  Stream<SocketState> get connectionStateStream;
  Stream<MarketFeedEntity> get feedStream;

  void connect({
    required String serverUrl,
    required String token,
    required String userID,
  });

  void disconnect();

  Future<void> subscribe(
    List<Map<String, int>> instruments, {
    int messageCode,
  });

  Future<void> unsubscribe(
    List<Map<String, int>> instruments, {
    int messageCode,
  });
}

/// Maps raw [FeedPacket]s to typed [MarketFeedEntity]s.
class MarketFeedRepositoryImpl implements MarketFeedRepository {
  final SocketDataSource _ds;
  late final Stream<MarketFeedEntity> _mapped;

  MarketFeedRepositoryImpl(this._ds) {
    _mapped = _ds.feedStream
        .map(_toEntity)
        .where((e) => e != null)
        .cast<MarketFeedEntity>()
        .asBroadcastStream();
  }

  @override
  Stream<SocketState> get connectionStateStream => _ds.stateStream;

  @override
  Stream<MarketFeedEntity> get feedStream => _mapped;

  @override
  void connect({
    required String serverUrl,
    required String token,
    required String userID,
  }) =>
      _ds.connect(serverUrl: serverUrl, token: token, userID: userID);

  @override
  void disconnect() => _ds.disconnect();

  @override
  Future<void> subscribe(
    List<Map<String, int>> instruments, {
    int messageCode = 1501,
  }) =>
      _ds.subscribe(instruments, messageCode: messageCode);

  @override
  Future<void> unsubscribe(
    List<Map<String, int>> instruments, {
    int messageCode = 1501,
  }) =>
      _ds.unsubscribe(instruments, messageCode: messageCode);

  MarketFeedEntity? _toEntity(FeedPacket pkt) => switch (pkt) {
        TouchlineFeedPacket(:final data) => MarketFeedEntity.fromTouchline(data),
        MarketDepthFeedPacket(:final data) => MarketFeedEntity.fromMarketDepth(data),
        OpenInterestFeedPacket() => null,
      };
}
