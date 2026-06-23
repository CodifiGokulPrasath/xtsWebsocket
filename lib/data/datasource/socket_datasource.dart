import 'dart:async';

import '../../services/socket_service.dart';

/// Abstract contract for the raw socket data source.
abstract class SocketDataSource {
  Stream<SocketState> get stateStream;
  Stream<FeedPacket> get feedStream;

  void connect({
    required String serverUrl,
    required String token,
    required String userID,
    String broadcastMode,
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

/// Concrete implementation backed by [SocketService].
class SocketDataSourceImpl implements SocketDataSource {
  final SocketService _svc;

  const SocketDataSourceImpl(this._svc);

  @override
  Stream<SocketState> get stateStream => _svc.stateStream;

  @override
  Stream<FeedPacket> get feedStream => _svc.feedStream;

  @override
  void connect({
    required String serverUrl,
    required String token,
    required String userID,
    String broadcastMode = 'Full',
  }) =>
      _svc.connect(
        serverUrl: serverUrl,
        token: token,
        userID: userID,
        broadcastMode: broadcastMode,
      );

  @override
  void disconnect() => _svc.disconnect();

  @override
  Future<void> subscribe(
    List<Map<String, int>> instruments, {
    int messageCode = 1501,
  }) =>
      _svc.subscribe(instruments, messageCode: messageCode);

  @override
  Future<void> unsubscribe(
    List<Map<String, int>> instruments, {
    int messageCode = 1501,
  }) =>
      _svc.unsubscribe(instruments, messageCode: messageCode);
}
