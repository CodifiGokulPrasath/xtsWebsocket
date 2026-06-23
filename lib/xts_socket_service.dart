import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
// ignore: library_prefixes
import 'package:socket_io_client/socket_io_client.dart' as IO;
import 'xts/binary_reader.dart';
import 'xts/xts_models.dart';

export 'xts/xts_models.dart';

enum SocketStatus { disconnected, connecting, connected, joined, error }

/// Broadcast modes supported by the XTS market data API.
enum BroadcastMode { full, partial }

class MarketData {
  final int exchangeSegment;
  final int exchangeInstrumentID;
  final double ltp;
  final int ltq;
  final double bidPrice;
  final int bidSize;
  final double askPrice;
  final int askSize;
  final int totalTradedQuantity;
  final double averageTradedPrice;
  final double percentChange;
  final double open;
  final double high;
  final double low;
  final double close;
  final double totalValueTraded;
  final String type; // 'TOUCHLINE' | 'MARKETDEPTH' | 'LTP' | 'JSON'
  final List<MarketDepthRow> depthBid;
  final List<MarketDepthRow> depthAsk;
  final DateTime timestamp;

  const MarketData({
    required this.exchangeSegment,
    required this.exchangeInstrumentID,
    required this.ltp,
    required this.ltq,
    required this.bidPrice,
    required this.bidSize,
    required this.askPrice,
    required this.askSize,
    required this.totalTradedQuantity,
    required this.averageTradedPrice,
    required this.percentChange,
    required this.open,
    required this.high,
    required this.low,
    required this.close,
    required this.totalValueTraded,
    required this.type,
    required this.depthBid,
    required this.depthAsk,
    required this.timestamp,
  });

  factory MarketData.fromTouchline(TouchlineData t) => MarketData(
        exchangeSegment: t.exchangeSegment,
        exchangeInstrumentID: t.exchangeInstrumentId,
        ltp: t.ltp,
        ltq: t.ltq,
        bidPrice: t.bid.rowPrice,
        bidSize: t.bid.size,
        askPrice: t.ask.rowPrice,
        askSize: t.ask.size,
        totalTradedQuantity: t.totalTradedQuantity,
        averageTradedPrice: t.averageTradedPrice,
        percentChange: t.percentChange,
        open: t.open,
        high: t.high,
        low: t.low,
        close: t.close,
        totalValueTraded: t.totalValueTraded,
        type: 'TOUCHLINE',
        depthBid: const [],
        depthAsk: const [],
        timestamp: DateTime.now(),
      );

  factory MarketData.fromMarketDepth(MarketDepthData d) => MarketData(
        exchangeSegment: d.exchangeSegment,
        exchangeInstrumentID: d.exchangeInstrumentId,
        ltp: d.ltp,
        ltq: d.ltq,
        bidPrice: d.bid.isNotEmpty ? d.bid.first.rowPrice : 0,
        bidSize: d.bid.isNotEmpty ? d.bid.first.size : 0,
        askPrice: d.ask.isNotEmpty ? d.ask.first.rowPrice : 0,
        askSize: d.ask.isNotEmpty ? d.ask.first.size : 0,
        totalTradedQuantity: d.totalTradedQuantity,
        averageTradedPrice: d.averageTradedPrice,
        percentChange: d.percentChange,
        open: d.open,
        high: d.high,
        low: d.low,
        close: d.close,
        totalValueTraded: d.totalValueTraded,
        type: 'MARKETDEPTH',
        depthBid: d.bid,
        depthAsk: d.ask,
        timestamp: DateTime.now(),
      );

  factory MarketData.fromJsonMap(Map<String, dynamic> map) => MarketData(
        exchangeSegment: map['ExchangeSegment'] ?? map['exchangeSegment'] ?? 0,
        exchangeInstrumentID:
            map['ExchangeInstrumentID'] ?? map['exchangeInstrumentID'] ?? 0,
        ltp: (map['LastTradedPrice'] ?? map['LTP'] ?? map['Touchline']?['LastTradedPrice'] ?? 0)
            .toDouble(),
        ltq: map['LastTradedQuantity'] ?? map['ltq'] ?? 0,
        bidPrice: (map['TouchlineData']?['BestBidPrice'] ??
                map['BestBidPrice'] ??
                map['Touchline']?['BestBidPrice'] ??
                0)
            .toDouble(),
        bidSize: map['TouchlineData']?['BestBidSize'] ??
            map['BestBidSize'] ??
            map['Touchline']?['BestBidSize'] ??
            0,
        askPrice: (map['TouchlineData']?['BestAskPrice'] ??
                map['BestAskPrice'] ??
                map['Touchline']?['BestAskPrice'] ??
                0)
            .toDouble(),
        askSize: map['TouchlineData']?['BestAskSize'] ??
            map['BestAskSize'] ??
            map['Touchline']?['BestAskSize'] ??
            0,
        totalTradedQuantity:
            map['TotalTradedQuantity'] ?? map['TradedVolume'] ?? 0,
        averageTradedPrice:
            (map['AverageTradedPrice'] ?? map['VWAP'] ?? 0).toDouble(),
        percentChange: (map['PercentChange'] ?? 0).toDouble(),
        open: (map['Open'] ?? map['Touchline']?['Open'] ?? 0).toDouble(),
        high: (map['High'] ?? map['Touchline']?['High'] ?? 0).toDouble(),
        low: (map['Low'] ?? map['Touchline']?['Low'] ?? 0).toDouble(),
        close: (map['Close'] ?? map['PriceDenominator'] ?? 0).toDouble(),
        totalValueTraded: 0,
        type: 'JSON',
        depthBid: const [],
        depthAsk: const [],
        timestamp: DateTime.now(),
      );
}

class XTSSocketService extends ChangeNotifier {
  IO.Socket? _socket;

  SocketStatus _status = SocketStatus.disconnected;
  String _statusMessage = 'Not connected';
  String _errorMessage = '';

  String? _baseUrl;
  String? _token;
  String? _userID;
  BroadcastMode _broadcastMode = BroadcastMode.full;

  final Map<int, MarketData> _marketDataMap = {};
  final List<String> _logs = [];

  SocketStatus get status => _status;
  String get statusMessage => _statusMessage;
  String get errorMessage => _errorMessage;
  Map<int, MarketData> get marketDataMap => Map.unmodifiable(_marketDataMap);
  List<String> get logs => List.unmodifiable(_logs);
  bool get isJoined => _status == SocketStatus.joined;
  bool get isConnected =>
      _status != SocketStatus.disconnected &&
      _status != SocketStatus.error;

  // ─── REST Login ────────────────────────────────────────────────────────────

  /// Login to the Market Data API.
  /// POST {baseUrl}/apibinarymarketdata/auth/login
  /// Returns true if successful; token and userID are stored internally.
  Future<bool> login({
    required String baseUrl,
    required String secretKey,
    required String appKey,
    String source = 'WEBAPI',
  }) async {
    _baseUrl = baseUrl;
    _addLog('Logging in to $baseUrl...');
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/apibinarymarketdata/auth/login'),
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
        _token = result['token'] as String?;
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

  // ─── REST Subscribe / Unsubscribe ──────────────────────────────────────────

  /// Subscribe via REST API.
  /// POST {baseUrl}/apibinarymarketdata/instruments/subscription
  Future<bool> subscribeREST({
    required List<Map<String, int>> instruments,
    required int xtsMessageCode,
    String? baseUrl,
    String? token,
  }) async {
    final url = baseUrl ?? _baseUrl;
    final tok = token ?? _token;
    if (url == null || tok == null) {
      _addLog('ERROR: Not logged in — call login() first or provide baseUrl/token.');
      return false;
    }
    final payload = {
      'instruments': instruments,
      'xtsMessageCode': xtsMessageCode,
    };
    _addLog('POST $url/apibinarymarketdata/instruments/subscription');
    _addLog('Payload: ${jsonEncode(payload)}');
    try {
      final response = await http.post(
        Uri.parse('$url/apibinarymarketdata/instruments/subscription'),
        headers: {
          'Content-Type': 'application/json',
          'authorization': tok,
        },
        body: jsonEncode(payload),
      );
      final body = jsonDecode(response.body);
      _addLog('Subscribe response [${response.statusCode}]: $body');
      return response.statusCode == 200;
    } catch (e) {
      _addLog('Subscribe REST error: $e');
      return false;
    }
  }

  /// Unsubscribe via REST API.
  /// PUT {baseUrl}/apibinarymarketdata/instruments/subscription
  Future<bool> unsubscribeREST({
    required List<Map<String, int>> instruments,
    required int xtsMessageCode,
    String? baseUrl,
    String? token,
  }) async {
    final url = baseUrl ?? _baseUrl;
    final tok = token ?? _token;
    if (url == null || tok == null) {
      _addLog('ERROR: Not logged in.');
      return false;
    }
    try {
      final request = http.Request(
          'PUT', Uri.parse('$url/apibinarymarketdata/instruments/subscription'));
      request.headers['Content-Type'] = 'application/json';
      request.headers['authorization'] = tok;
      request.body = jsonEncode({
        'instruments': instruments,
        'xtsMessageCode': xtsMessageCode,
      });
      final streamed = await request.send();
      final body = await http.Response.fromStream(streamed);
      _addLog('Unsubscribe REST response: ${body.body}');
      return true;
    } catch (e) {
      _addLog('Unsubscribe REST error: $e');
      return false;
    }
  }

  // ─── Socket Connection ─────────────────────────────────────────────────────

  /// Connect to XTS market data WebSocket.
  ///
  /// Path: /apibinarymarketdata/socket.io
  /// Query: token + userID + publishFormat=JSON + broadcastMode=Full|Partial
  void connect({
    required String serverUrl,
    required String token,
    required String userID,
    BroadcastMode broadcastMode = BroadcastMode.full,
  }) {
    _token = token;
    _userID = userID;
    _broadcastMode = broadcastMode;
    // Store base URL so subscribeREST/unsubscribeREST work without a login() call
    _baseUrl = serverUrl;
    _updateStatus(SocketStatus.connecting, 'Connecting...');
    _addLog('Connecting to $serverUrl');

    _socket = IO.io(
      serverUrl,
      IO.OptionBuilder()
          .setPath('/apibinarymarketdata/socket.io')
          .setTransports(['websocket'])
          .setQuery({
            'token': token,
            'userID': userID,
            'publishFormat': 'JSON',
            'broadcastMode': broadcastMode == BroadcastMode.full ? 'Full' : 'Partial',
          })
          .disableAutoConnect()
          .build(),
    );

    _registerEvents();
    _socket!.connect();
  }

  void _registerEvents() {
    final mode = _broadcastMode == BroadcastMode.full ? 'full' : 'partial';

    _socket!.onConnect((_) {
      _updateStatus(SocketStatus.connected, 'Connected — awaiting joined...');
      _addLog('Socket connected. Waiting for "joined" event...');
    });

    // Server confirms auth → safe to subscribe
    _socket!.on('joined', (data) {
      _addLog('Joined: $data');
      _updateStatus(SocketStatus.joined, 'Joined successfully!');
    });

    // ── JSON events (publishFormat=JSON) ─────────────────────────────────────
    // Event format: {messageCode}-json-{broadcastMode}
    // 1501 — Touchline (top-of-book: LTP, bid/ask, OHLC, volume)
    _socket!.on('1501-json-$mode', (data) {
      _addLog('Touchline [1501-json-$mode]');
      _handleJsonData(data);
    });

    // 1502 — Market Depth (full order book)
    _socket!.on('1502-json-$mode', (data) {
      _addLog('Market Depth [1502-json-$mode]');
      _handleJsonData(data);
    });

    // 1505 — Candle / OHLCV data
    _socket!.on('1505-json-$mode', (data) {
      _addLog('Candle [1505-json-$mode]: $data');
    });

    // 1510 — Open Interest
    _socket!.on('1510-json-$mode', (data) {
      _addLog('OpenInterest [1510-json-$mode]: $data');
    });

    // 1512 — LTP / Level-1 (lightweight last traded price)
    _socket!.on('1512-json-$mode', (data) {
      _addLog('LTP [1512-json-$mode]');
      _handleJsonData(data);
    });

    // ── Binary event — all data when publishFormat=Binary ────────────────────
    // Also fires alongside JSON events for binary market data
    _socket!.on('xts-binary-packet', (data) {
      _parseBinaryPacket(data);
    });

    // 1105 — Instrument property change (binary, separate event)
    _socket!.on('1105', (data) {
      _addLog('InstrumentProperty [1105]');
      _parseInstrumentProperty(data);
    });

    _socket!.on('error', (data) {
      _errorMessage = data.toString();
      _updateStatus(SocketStatus.error, 'Socket error');
      _addLog('Error: $data');
    });

    _socket!.onDisconnect((_) {
      _updateStatus(SocketStatus.disconnected, 'Disconnected');
      _addLog('Disconnected');
    });

    _socket!.onConnectError((data) {
      _errorMessage = data.toString();
      _updateStatus(SocketStatus.error, 'Connection failed');
      _addLog('Connect error: $data');
    });
  }

  // ─── Socket Subscribe / Unsubscribe ───────────────────────────────────────

  /// Subscribe via socket emit (only valid after 'joined' event).
  void subscribeToInstruments({
    required List<Map<String, int>> instruments,
    int xtsMessageCode = 1501,
  }) {
    if (!isJoined) {
      _addLog('ERROR: Cannot subscribe — socket not joined yet!');
      return;
    }
    final payload = {
      'instruments': instruments,
      'xtsMessageCode': xtsMessageCode,
    };
    _addLog('Subscribing (socket) → $payload');
    _socket!.emit('instruments', payload);
  }

  /// Unsubscribe via socket emit.
  void unsubscribeFromInstruments({
    required List<Map<String, int>> instruments,
    int xtsMessageCode = 1501,
  }) {
    final payload = {
      'instruments': instruments,
      'xtsMessageCode': xtsMessageCode,
    };
    _addLog('Unsubscribing (socket) → $payload');
    _socket!.emit('unsubscribe', payload);
  }

  // ─── Binary packet parsing ─────────────────────────────────────────────────

  /// zlib raw inflate — mirrors Python pako_inflate_raw / zlib.decompressobj(-15)
  Uint8List? _inflateRaw(Uint8List compressed) {
    try {
      return Uint8List.fromList(ZLibDecoder(raw: true).convert(compressed));
    } catch (e) {
      _addLog('Inflate error: $e');
      return null;
    }
  }

  Uint8List? _toBytes(dynamic data) {
    if (data is List) {
      try {
        return Uint8List.fromList(data.cast<int>());
      } catch (_) {}
    }
    if (data is Uint8List) return data;
    return null;
  }

  /// Parse a raw xts-binary-packet frame.
  ///
  /// Each frame holds one or more sub-packets:
  ///   Byte 0: isGzipCompressed (int8) — 0 = raw, 1 = zlib-raw-deflate
  ///   Compressed:   16-byte header (msgCode, seg, instrID, bookType, marketType,
  ///                 uncompressedSize, compressedSize) → zlib payload
  ///   Uncompressed: same 16-byte header baked into the existing reader position
  void _parseBinaryPacket(dynamic rawData) {
    final bytes = _toBytes(rawData);
    if (bytes == null || bytes.isEmpty) return;

    _addLog('Binary packet [${bytes.length} bytes]');

    int offset = 0;
    final dataLen = bytes.length;

    while (offset < dataLen) {
      final packetBytes = bytes.sublist(offset, dataLen);
      final br = BinaryReader(packetBytes);

      final isGzipCompressed = br.readInt8();
      offset += 1;

      if (isGzipCompressed == 1) {
        // ── Compressed sub-packet ────────────────────────────────────────────
        // New reader from current offset so header reads start fresh
        final hdr = BinaryReader(bytes.sublist(offset, dataLen));
        hdr.readUint16(); // messageCode (header) — ignored, read again from decompressed
        hdr.readInt16();  // exchangeSegment
        hdr.readInt32();  // exchangeInstrumentID
        hdr.readInt16();  // bookType
        hdr.readInt16();  // marketType
        hdr.readUint16(); // uncompressedPacketSize
        final compressedPacketSize = hdr.readUint16();
        offset += 16;

        if (offset + compressedPacketSize > dataLen) break;

        final compressed = bytes.sublist(offset, offset + compressedPacketSize);
        final currentSize = offset + compressedPacketSize;
        offset = (currentSize < dataLen) ? currentSize : dataLen;

        final decompressed = _inflateRaw(compressed);
        if (decompressed == null) continue;

        final r = BinaryReader(decompressed);
        final msgCode = r.readUint16();
        _routeMessage(msgCode, r);
      } else if (isGzipCompressed == 0) {
        // ── Uncompressed sub-packet ──────────────────────────────────────────
        // br continues from after isGzipCompressed byte (position 1 of packetBytes)
        final msgCode = br.readUint16();
        br.readInt16();  // exchangeSegment
        br.readInt32();  // exchangeInstrumentID
        br.readInt16();  // bookType
        br.readInt16();  // marketType
        final uncompressedPacketSize = br.readUint16();
        br.readUint16(); // compressedPacketSize field (part of packet payload)
        // offset += 14 matches Python's tracking (not 16) — compressedPacketSize
        // is counted inside uncompressedPacketSize in the XTS protocol
        offset += 14;

        _routeMessage(msgCode, br);

        final currentSize = offset + uncompressedPacketSize;
        if (currentSize < dataLen) {
          offset = currentSize;
        } else {
          break;
        }
      } else {
        break;
      }
    }
  }

  void _routeMessage(int messageCode, BinaryReader r) {
    try {
      switch (messageCode) {
        case 1501:
          final data = TouchlineData.deserialize(r);
          _addLog(
              'Touchline [1501]: instr=${data.exchangeInstrumentId} LTP=${data.ltp.toStringAsFixed(2)} chg=${data.percentChange.toStringAsFixed(2)}%');
          _marketDataMap[data.exchangeInstrumentId] =
              MarketData.fromTouchline(data);
          notifyListeners();
        case 1502:
          final data = MarketDepthData.deserialize(r);
          _addLog(
              'MarketDepth [1502]: instr=${data.exchangeInstrumentId} LTP=${data.ltp.toStringAsFixed(2)}');
          _marketDataMap[data.exchangeInstrumentId] =
              MarketData.fromMarketDepth(data);
          notifyListeners();
        case 1510:
          final data = OpenInterestData.deserialize(r);
          _addLog(
              'OpenInterest [1510]: instr=${data.exchangeInstrumentId} OI=${data.openInterest}');
        default:
          _addLog('Binary message code $messageCode (no handler)');
      }
    } catch (e) {
      _addLog('Parse error [code=$messageCode]: $e');
    }
  }

  /// Parse instrument property change from the '1105' socket event.
  void _parseInstrumentProperty(dynamic rawData) {
    final bytes = _toBytes(rawData);
    if (bytes == null || bytes.isEmpty) return;

    try {
      final br = BinaryReader(bytes);
      final isGzipCompressed = br.readInt8();
      br.readUint16(); // messageCode
      br.readInt16();  // exchangeSegment
      br.readInt32();  // exchangeInstrumentID
      br.readInt16();  // bookType
      br.readInt16();  // marketType
      br.readUint16(); // uncompressedPacketSize
      const headerLen = 15;

      BinaryReader dataReader;
      if (isGzipCompressed == 1) {
        final compressedPacketSize = br.readUint16();
        final compressed =
            bytes.sublist(headerLen + 2, headerLen + 2 + compressedPacketSize);
        final decompressed = _inflateRaw(compressed);
        if (decompressed == null) return;
        dataReader = BinaryReader(decompressed);
      } else {
        dataReader = BinaryReader(bytes.sublist(headerLen));
      }

      final result = InstrumentPropertyData.deserialize(dataReader);
      if (result != null) {
        _addLog(
            'InstrumentProperty: seg=${result.exchangeSegment} instr=${result.exchangeInstrumentID} props=${result.propertyMap}');
      }
    } catch (e) {
      _addLog('InstrumentProperty error: $e');
    }
  }

  // ─── JSON data handler ─────────────────────────────────────────────────────

  void _handleJsonData(dynamic data) {
    try {
      Map<String, dynamic> map;
      if (data is String) {
        map = jsonDecode(data);
      } else if (data is Map) {
        map = Map<String, dynamic>.from(data);
      } else {
        return;
      }
      final md = MarketData.fromJsonMap(map);
      _marketDataMap[md.exchangeInstrumentID] = md;
      notifyListeners();
    } catch (e) {
      _addLog('JSON parse error: $e');
    }
  }

  // ─── Connection management ─────────────────────────────────────────────────

  void disconnect() {
    _socket?.disconnect();
    _socket?.dispose();
    _socket = null;
    _updateStatus(SocketStatus.disconnected, 'Disconnected');
  }

  void _updateStatus(SocketStatus s, String msg) {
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

  void clearLogs() {
    _logs.clear();
    notifyListeners();
  }

  @override
  void dispose() {
    disconnect();
    super.dispose();
  }
}
