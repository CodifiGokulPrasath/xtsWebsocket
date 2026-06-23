import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:socket_io_client/socket_io_client.dart' as io;

import 'feed_decryptor.dart';
import 'subscription_manager.dart';

export 'feed_decryptor.dart';
export 'subscription_manager.dart';

// ─── Connection state ─────────────────────────────────────────────────────────

enum SocketConnectionStatus {
  disconnected,
  connecting,
  connected,
  joined,
  reconnecting,
  error,
}

class SocketState {
  final SocketConnectionStatus status;
  final String message;
  final String? error;
  final int reconnectAttempts;

  const SocketState({
    required this.status,
    this.message = '',
    this.error,
    this.reconnectAttempts = 0,
  });

  SocketState copyWith({
    SocketConnectionStatus? status,
    String? message,
    String? error,
    int? reconnectAttempts,
  }) =>
      SocketState(
        status: status ?? this.status,
        message: message ?? this.message,
        error: error ?? this.error,
        reconnectAttempts: reconnectAttempts ?? this.reconnectAttempts,
      );

  @override
  String toString() => 'SocketState(${status.name}: $message)';
}

// ─── Service ──────────────────────────────────────────────────────────────────

/// Manages a single persistent Socket.IO connection to the XTS binary market
/// data server.
///
/// Usage:
/// ```dart
/// final svc = SocketService();
/// svc.connect(serverUrl: url, token: jwt, userID: uid);
/// svc.subscribe([{'exchangeSegment': 1, 'exchangeInstrumentID': 22}]);
/// svc.feedStream.listen(onPacket);
/// ```
class SocketService {
  static const String _socketPath = '/apibinarymarketdata/socket.io';

  io.Socket? _socket;

  final _stateCtrl = StreamController<SocketState>.broadcast();
  final _feedCtrl = StreamController<FeedPacket>.broadcast();

  SocketState _state = const SocketState(
    status: SocketConnectionStatus.disconnected,
    message: 'Not connected',
  );

  final SubscriptionManager _subscriptionManager = SubscriptionManager();

  String? _token;
  String? _baseUrl;
  int _reconnectCount = 0;

  SocketService() {
    _subscriptionManager.setCallbacks(
      onSubscribe: _restSubscribe,
      onUnsubscribe: _restUnsubscribe,
    );
  }

  // ─── Streams & state ───────────────────────────────────────────────────────

  Stream<SocketState> get stateStream => _stateCtrl.stream;
  Stream<FeedPacket> get feedStream => _feedCtrl.stream;
  SocketState get state => _state;
  SubscriptionManager get subscriptionManager => _subscriptionManager;

  bool get isConnected =>
      _state.status != SocketConnectionStatus.disconnected &&
      _state.status != SocketConnectionStatus.error;

  bool get isJoined => _state.status == SocketConnectionStatus.joined;

  // ─── Connect / Disconnect ──────────────────────────────────────────────────

  /// Establishes a new Socket.IO connection.  If one already exists it is
  /// cleanly torn down first so there is only ever one live socket.
  void connect({
    required String serverUrl,
    required String token,
    required String userID,
    String broadcastMode = 'Full',
  }) {
    if (_socket != null) {
      debugPrint('[INFO] SocketService: disposing existing socket before reconnect');
      _socket!.disconnect();
      _socket!.dispose();
      _socket = null;
    }

    _token = token;
    _baseUrl = serverUrl;
    _reconnectCount = 0;

    _setState(_state.copyWith(
      status: SocketConnectionStatus.connecting,
      message: 'Connecting...',
      error: null,
      reconnectAttempts: 0,
    ));

    // Embed auth params directly in the URL — identical to Postman and the
    // Python SDK.  Using setQuery() in OptionBuilder produces a different URL
    // structure that the XTS server does not authenticate, so joined never fires.
    final base = serverUrl.endsWith('/') ? serverUrl : '$serverUrl/';
    final connUrl =
        '$base?token=$token&userID=$userID&publishFormat=JSON&broadcastMode=$broadcastMode';

    debugPrint('[INFO] SocketService: connecting to $connUrl');
    debugPrint('[INFO] SocketService: path=$_socketPath broadcastMode=$broadcastMode');

    _socket = io.io(
      connUrl,
      io.OptionBuilder()
          .setPath(_socketPath)
          .setTransports(['websocket'])
          .disableAutoConnect()
          .enableReconnection()
          .setReconnectionAttempts(99999)
          .setReconnectionDelay(2000)
          .setReconnectionDelayMax(10000)
          .build(),
    );

    _registerEvents();
    _socket!.connect();
  }

  void disconnect() {
    debugPrint('[INFO] SocketService: disconnecting');
    _subscriptionManager.onDisconnected();
    _socket?.disconnect();
    _socket?.dispose();
    _socket = null;
    _setState(const SocketState(
      status: SocketConnectionStatus.disconnected,
      message: 'Disconnected',
    ));
  }

  void dispose() {
    disconnect();
    _stateCtrl.close();
    _feedCtrl.close();
  }

  // ─── Subscription ──────────────────────────────────────────────────────────

  Future<void> subscribe(
    List<Map<String, int>> instruments, {
    int messageCode = 1501,
  }) {
    debugPrint('[INFO] SocketService: subscribe request — $instruments code=$messageCode');
    final tokens = _toTokens(instruments);
    return _subscriptionManager.subscribe(tokens, messageCode: messageCode);
  }

  Future<void> unsubscribe(
    List<Map<String, int>> instruments, {
    int messageCode = 1501,
  }) {
    debugPrint('[INFO] SocketService: unsubscribe request — $instruments code=$messageCode');
    final tokens = _toTokens(instruments);
    return _subscriptionManager.unsubscribe(tokens, messageCode: messageCode);
  }

  // ─── Socket event registration ─────────────────────────────────────────────

  void _registerEvents() {
    _socket!.onConnect((_) {
      _reconnectCount = 0;
      debugPrint('[INFO] SocketService: connected — waiting for "joined"');
      _setState(_state.copyWith(
        status: SocketConnectionStatus.connected,
        message: 'Connected — awaiting joined...',
        error: null,
        reconnectAttempts: 0,
      ));
    });

    _socket!.on('joined', (data) {
      debugPrint('[INFO] SocketService: joined — $data');
      _setState(_state.copyWith(
        status: SocketConnectionStatus.joined,
        message: 'Joined',
        error: null,
      ));
      // Process any queued/active subscriptions now that we're authenticated.
      _subscriptionManager.onConnected();
    });

    _socket!.on('xts-binary-packet', _onBinaryPacket);

    // JSON fallback events (publishFormat=JSON fires these alongside binary).
    for (final mode in ['full', 'partial']) {
      for (final code in ['1501', '1502', '1505', '1510', '1512']) {
        _socket!.on('$code-json-$mode', (data) {
          debugPrint('[DEBUG] SocketService: JSON event [$code-json-$mode]');
        });
      }
    }

    _socket!.on('1105', (_) => debugPrint('[DEBUG] SocketService: InstrumentProperty [1105]'));

    _socket!.on('error', (data) {
      final err = data?.toString() ?? 'Unknown error';
      debugPrint('[ERROR] SocketService: socket error — $err');
      _setState(_state.copyWith(
        status: SocketConnectionStatus.error,
        message: 'Socket error',
        error: err,
      ));
    });

    _socket!.onDisconnect((_) {
      debugPrint('[INFO] SocketService: disconnected');
      _subscriptionManager.onDisconnected();
      _setState(_state.copyWith(
        status: SocketConnectionStatus.disconnected,
        message: 'Disconnected',
      ));
    });

    _socket!.onConnectError((data) {
      final err = data?.toString() ?? 'Connection failed';
      debugPrint('[ERROR] SocketService: connect error — $err');
      _setState(_state.copyWith(
        status: SocketConnectionStatus.error,
        message: 'Connection failed',
        error: err,
      ));
    });

    // Reconnection events (fired by socket_io_client when reconnection=true).
    _socket!.on('reconnecting', (_) {
      _reconnectCount++;
      debugPrint('[INFO] SocketService: reconnecting attempt $_reconnectCount...');
      _setState(_state.copyWith(
        status: SocketConnectionStatus.reconnecting,
        message: 'Reconnecting (attempt $_reconnectCount)...',
        reconnectAttempts: _reconnectCount,
      ));
    });

    _socket!.on('reconnect', (_) {
      debugPrint('[INFO] SocketService: reconnected after $_reconnectCount attempt(s)');
    });

    _socket!.on('reconnect_error', (data) {
      debugPrint('[ERROR] SocketService: reconnect error — $data');
    });

    _socket!.on('reconnect_failed', (_) {
      debugPrint('[ERROR] SocketService: all reconnect attempts exhausted');
    });
  }

  // ─── Binary packet handling ────────────────────────────────────────────────

  void _onBinaryPacket(dynamic rawData) {
    final bytes = FeedDecryptor.toBytes(rawData);
    if (bytes == null) {
      debugPrint('[WARN] SocketService: received null/empty binary packet');
      return;
    }

    debugPrint('[INFO] SocketService: binary packet received — ${bytes.length} bytes');
    // First 32 bytes as hex for quick debugging
    final preview = bytes.take(32).map((b) => b.toRadixString(16).padLeft(2, '0')).join(' ');
    debugPrint('[DEBUG] SocketService: hex preview [0..31] → $preview');

    final packets = FeedDecryptor.decryptAndParse(bytes);
    debugPrint('[INFO] SocketService: decoded ${packets.length} feed packet(s) from frame');
    for (final pkt in packets) {
      if (!_feedCtrl.isClosed) _feedCtrl.add(pkt);
    }
  }

  // ─── REST subscription API ─────────────────────────────────────────────────

  Future<bool> _restSubscribe(
    List<Map<String, int>> instruments,
    int xtsMessageCode,
  ) async {
    final url = _baseUrl;
    final token = _token;
    if (url == null || token == null) {
      debugPrint('[ERROR] _restSubscribe: missing url/token');
      return false;
    }

    final endpoint = '$url/apibinarymarketdata/instruments/subscription';
    debugPrint('[INFO] POST $endpoint — instruments=$instruments xtsMessageCode=$xtsMessageCode');

    try {
      final res = await http.post(
        Uri.parse(endpoint),
        headers: {
          'Content-Type': 'application/json',
          'authorization': token,
        },
        body: jsonEncode({
          'instruments': instruments,
          'xtsMessageCode': xtsMessageCode,
        }),
      );
      final body = jsonDecode(res.body);
      debugPrint('[INFO] Subscribe response [${res.statusCode}]: $body');
      return res.statusCode == 200;
    } catch (e) {
      debugPrint('[ERROR] _restSubscribe error: $e');
      return false;
    }
  }

  Future<bool> _restUnsubscribe(
    List<Map<String, int>> instruments,
    int xtsMessageCode,
  ) async {
    final url = _baseUrl;
    final token = _token;
    if (url == null || token == null) return false;

    final endpoint = '$url/apibinarymarketdata/instruments/subscription';
    debugPrint('[INFO] PUT $endpoint (unsubscribe) — instruments=$instruments xtsMessageCode=$xtsMessageCode');

    try {
      final req = http.Request('PUT', Uri.parse(endpoint));
      req.headers['Content-Type'] = 'application/json';
      req.headers['authorization'] = token;
      req.body = jsonEncode({
        'instruments': instruments,
        'xtsMessageCode': xtsMessageCode,
      });
      final streamed = await req.send();
      final res = await http.Response.fromStream(streamed);
      debugPrint('[INFO] Unsubscribe response [${res.statusCode}]: ${res.body}');
      return res.statusCode == 200;
    } catch (e) {
      debugPrint('[ERROR] _restUnsubscribe error: $e');
      return false;
    }
  }

  // ─── Helpers ───────────────────────────────────────────────────────────────

  void _setState(SocketState s) {
    _state = s;
    if (!_stateCtrl.isClosed) _stateCtrl.add(s);
  }

  static List<InstrumentToken> _toTokens(List<Map<String, int>> list) =>
      list
          .map((m) => InstrumentToken(
                exchangeSegment: m['exchangeSegment'] ?? 0,
                exchangeInstrumentID: m['exchangeInstrumentID'] ?? 0,
              ))
          .toList();
}
