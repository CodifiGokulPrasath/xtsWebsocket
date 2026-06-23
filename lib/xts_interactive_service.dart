import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
// ignore: library_prefixes
import 'package:socket_io_client/socket_io_client.dart' as IO;
import 'xts/xts_interactive_models.dart';

export 'xts/xts_interactive_models.dart';

enum InteractiveStatus { disconnected, connecting, connected, joined, error }

class XTSInteractiveService extends ChangeNotifier {
  IO.Socket? _socket;

  InteractiveStatus _status = InteractiveStatus.disconnected;
  String _statusMessage = 'Not connected';
  String _errorMessage = '';

  String? _userID;

  final List<OrderUpdate> _orders = [];
  final List<TradeUpdate> _trades = [];
  final List<PositionUpdate> _positions = [];
  final List<MarketStatusEvent> _marketStatusEvents = [];
  final List<String> _logs = [];

  InteractiveStatus get status => _status;
  String get statusMessage => _statusMessage;
  String get errorMessage => _errorMessage;
  bool get isJoined => _status == InteractiveStatus.joined;
  bool get isConnected =>
      _status != InteractiveStatus.disconnected &&
      _status != InteractiveStatus.error;

  List<OrderUpdate> get orders => List.unmodifiable(_orders);
  List<TradeUpdate> get trades => List.unmodifiable(_trades);
  List<PositionUpdate> get positions => List.unmodifiable(_positions);
  List<MarketStatusEvent> get marketStatusEvents =>
      List.unmodifiable(_marketStatusEvents);
  List<String> get logs => List.unmodifiable(_logs);

  // ─── REST Login ────────────────────────────────────────────────────────────

  /// Login to the Interactive API.
  /// POST {baseUrl}/interactive/user/session
  Future<bool> login({
    required String baseUrl,
    required String secretKey,
    required String appKey,
    String source = 'WEBAPI',
  }) async {
    _addLog('Logging in to Interactive API at $baseUrl...');
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/interactive/user/session'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'secretKey': secretKey,
          'appKey': appKey,
          'source': source,
        }),
      );
      final body = jsonDecode(response.body) as Map<String, dynamic>;
      if (body['type'] == 'success' || body['result'] != null) {
        final result = body['result'] as Map<String, dynamic>;
        _userID = result['userID'] as String?;
        _addLog('Login OK — userID: $_userID');
        notifyListeners();
        return true;
      } else {
        _addLog('Login failed: ${body['description'] ?? body}');
        return false;
      }
    } catch (e) {
      _addLog('Login error: $e');
      return false;
    }
  }

  // ─── Socket Connection ─────────────────────────────────────────────────────

  /// Connect using a manually provided token (skip REST login).
  void connect({
    required String serverUrl,
    required String token,
    required String userID,
  }) {
    _userID = userID;
    _updateStatus(InteractiveStatus.connecting, 'Connecting...');
    _addLog('Connecting Interactive socket to $serverUrl');

    // Per XTS API v2 docs:
    //   path  = enterprise/socket.io
    //   query = token + userID + apiType=INTERACTIVE
    _socket = IO.io(
      serverUrl,
      IO.OptionBuilder()
          .setPath('/enterprise/socket.io')
          .setTransports(['websocket'])
          .setQuery({
            'token': token,
            'userID': userID,
            'apiType': 'INTERACTIVE',
          })
          .disableAutoConnect()
          .build(),
    );

    _registerEvents();
    _socket!.connect();
  }

  void _registerEvents() {
    _socket!.onConnect((_) {
      _updateStatus(InteractiveStatus.connected, 'Connected — awaiting joined...');
      _addLog('Interactive socket connected.');
    });

    _socket!.on('joined', (data) {
      _addLog('Joined: $data');
      _updateStatus(InteractiveStatus.joined, 'Joined!');
    });

    // Order lifecycle events
    _socket!.on('order', (data) {
      _handleOrder(data);
    });

    // Trade execution events
    _socket!.on('trade', (data) {
      _handleTrade(data);
    });

    // Portfolio position updates
    _socket!.on('position', (data) {
      _handlePosition(data);
    });

    // Product type conversion
    _socket!.on('tradeConversion', (data) {
      _addLog('TradeConversion: $data');
    });

    // GTT order events
    _socket!.on('gttOrder', (data) {
      _addLog('GTT Order: $data');
    });

    _socket!.on('gttOrderRejection', (data) {
      _addLog('GTT Rejection: $data');
    });

    // Market status (open/close/halt)
    _socket!.on('marketStatusUpdate', (data) {
      _handleMarketStatus(data);
    });

    // Exchange adapter connectivity
    _socket!.on('exchangeAdapterState', (data) {
      _addLog('Exchange adapter: $data');
    });

    // Server-side logout (session expiry etc.)
    _socket!.on('logout', (data) {
      _addLog('Server logout: $data');
      _updateStatus(InteractiveStatus.disconnected, 'Logged out by server');
    });

    _socket!.on('error', (data) {
      _errorMessage = data.toString();
      _updateStatus(InteractiveStatus.error, 'Error');
      _addLog('Error: $data');
    });

    _socket!.onDisconnect((_) {
      _updateStatus(InteractiveStatus.disconnected, 'Disconnected');
      _addLog('Disconnected');
    });

    _socket!.onConnectError((data) {
      _errorMessage = data.toString();
      _updateStatus(InteractiveStatus.error, 'Connection failed');
      _addLog('Connect error: $data');
    });
  }

  // ─── Event handlers ────────────────────────────────────────────────────────

  void _handleOrder(dynamic data) {
    try {
      final map = _toMap(data);
      if (map == null) return;
      final order = OrderUpdate(map);
      // Update existing order or prepend
      final idx = _orders.indexWhere(
          (o) => o.appOrderID == order.appOrderID && order.appOrderID.isNotEmpty);
      if (idx >= 0) {
        _orders[idx] = order;
      } else {
        _orders.insert(0, order);
      }
      if (_orders.length > 200) _orders.removeLast();
      _addLog('Order: ${order.toString()}');
      notifyListeners();
    } catch (e) {
      _addLog('Order parse error: $e');
    }
  }

  void _handleTrade(dynamic data) {
    try {
      final map = _toMap(data);
      if (map == null) return;
      final trade = TradeUpdate(map);
      _trades.insert(0, trade);
      if (_trades.length > 200) _trades.removeLast();
      _addLog('Trade: ${trade.toString()}');
      notifyListeners();
    } catch (e) {
      _addLog('Trade parse error: $e');
    }
  }

  void _handlePosition(dynamic data) {
    try {
      final map = _toMap(data);
      if (map == null) return;
      final pos = PositionUpdate(map);
      final idx = _positions.indexWhere((p) =>
          p.exchangeInstrumentID == pos.exchangeInstrumentID &&
          p.productType == pos.productType);
      if (idx >= 0) {
        _positions[idx] = pos;
      } else {
        _positions.add(pos);
      }
      _addLog('Position: ${pos.toString()}');
      notifyListeners();
    } catch (e) {
      _addLog('Position parse error: $e');
    }
  }

  void _handleMarketStatus(dynamic data) {
    try {
      final map = _toMap(data);
      if (map == null) return;
      final event = MarketStatusEvent(map);
      _marketStatusEvents.insert(0, event);
      if (_marketStatusEvents.length > 50) _marketStatusEvents.removeLast();
      _addLog('Market status: ${event.toString()}');
      notifyListeners();
    } catch (e) {
      _addLog('MarketStatus parse error: $e');
    }
  }

  Map<String, dynamic>? _toMap(dynamic data) {
    if (data is Map) return Map<String, dynamic>.from(data);
    if (data is String) {
      try {
        return jsonDecode(data) as Map<String, dynamic>;
      } catch (_) {}
    }
    return null;
  }

  // ─── Disconnect ────────────────────────────────────────────────────────────

  void disconnect() {
    _socket?.disconnect();
    _socket?.dispose();
    _socket = null;
    _updateStatus(InteractiveStatus.disconnected, 'Disconnected');
  }

  void clearLogs() {
    _logs.clear();
    notifyListeners();
  }

  void clearData() {
    _orders.clear();
    _trades.clear();
    _positions.clear();
    _marketStatusEvents.clear();
    notifyListeners();
  }

  void _updateStatus(InteractiveStatus s, String msg) {
    _status = s;
    _statusMessage = msg;
    notifyListeners();
  }

  void _addLog(String msg) {
    final time = DateTime.now().toIso8601String().substring(11, 23);
    _logs.insert(0, '[$time] $msg');
    if (_logs.length > 300) _logs.removeLast();
    notifyListeners();
  }

  @override
  void dispose() {
    disconnect();
    super.dispose();
  }
}
