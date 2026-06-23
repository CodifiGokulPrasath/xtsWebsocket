import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/datasource/socket_datasource.dart';
import '../../data/repository/market_feed_repository_impl.dart';
import '../../services/socket_service.dart';

export '../../services/socket_service.dart'
    show SocketService, SocketState, SocketConnectionStatus;
export '../../data/repository/market_feed_repository_impl.dart'
    show MarketFeedRepository;

// ─── Core service providers ───────────────────────────────────────────────────

/// Single [SocketService] instance — created once, disposed with the scope.
final socketServiceProvider = Provider<SocketService>((ref) {
  final svc = SocketService();
  ref.onDispose(svc.dispose);
  return svc;
});

final socketDataSourceProvider = Provider<SocketDataSource>((ref) {
  return SocketDataSourceImpl(ref.watch(socketServiceProvider));
});

final marketFeedRepositoryProvider = Provider<MarketFeedRepository>((ref) {
  return MarketFeedRepositoryImpl(ref.watch(socketDataSourceProvider));
});

// ─── Connection state ─────────────────────────────────────────────────────────

/// Streams every [SocketState] change.
final socketStateStreamProvider = StreamProvider<SocketState>((ref) {
  return ref.watch(marketFeedRepositoryProvider).connectionStateStream;
});

/// Derived convenience — current [SocketConnectionStatus] without the full state.
final socketStatusProvider = Provider<SocketConnectionStatus>((ref) {
  return ref.watch(socketStateStreamProvider).when(
        data: (s) => s.status,
        loading: () => SocketConnectionStatus.disconnected,
        error: (_, __) => SocketConnectionStatus.error,
      );
});

/// Current [SocketState] (last known value, no AsyncValue boilerplate).
final socketStateProvider = Provider<SocketState>((ref) {
  return ref.watch(socketStateStreamProvider).when(
        data: (s) => s,
        loading: () => const SocketState(
          status: SocketConnectionStatus.disconnected,
          message: 'Initialising...',
        ),
        error: (e, _) => SocketState(
          status: SocketConnectionStatus.error,
          message: 'Error',
          error: e.toString(),
        ),
      );
});
