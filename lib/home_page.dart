import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'presentation/providers/market_feed_provider.dart';
import 'presentation/providers/socket_provider.dart';
import 'presentation/screens/market_depth_screen.dart';

class HomePage extends ConsumerStatefulWidget {
  const HomePage({super.key});

  @override
  ConsumerState<HomePage> createState() => _HomePageState();
}

class _HomePageState extends ConsumerState<HomePage>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  // ── Connection fields ──────────────────────────────────────────────────────
  final _mdUrlController = TextEditingController(
    text: 'https://xtsuat.myfindoc.com',
  );
  final _mdTokenController = TextEditingController(
    text:
        'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJ1c2VySUQiOiJGREUxMTYxIiwibWVtYmVySUQiOiJGSU5ET0MiLCJzb3VyY2UiOiJFTlRFUlBSSVNFTU9CSUxFIiwiZWkiOjc3NTAyOTMzLCJpYXQiOjE3Nzk2ODA0MDYsImV4cCI6MTc3OTc2NjgwNn0.3hypWc-K9bLi31wo8hXb7lTu16a3MX8GMiC2sZ5ryOU',
  );
  final _mdUserIDController = TextEditingController(text: 'FDE1161');

  // ── Subscription fields ────────────────────────────────────────────────────
  int _selectedMessageCode = 1501;
  final List<_InstrumentRow> _instruments = [_InstrumentRow()];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    _mdUrlController.dispose();
    _mdTokenController.dispose();
    _mdUserIDController.dispose();
    for (final r in _instruments) {
      r.dispose();
    }
    super.dispose();
  }

  // ─── Status helpers ────────────────────────────────────────────────────────

  Color _statusColor(SocketConnectionStatus s) => switch (s) {
        SocketConnectionStatus.joined => Colors.green,
        SocketConnectionStatus.connected => Colors.orange,
        SocketConnectionStatus.connecting => Colors.blue,
        SocketConnectionStatus.reconnecting => Colors.amber,
        SocketConnectionStatus.error => Colors.red,
        SocketConnectionStatus.disconnected => Colors.grey,
      };

  IconData _statusIcon(SocketConnectionStatus s) => switch (s) {
        SocketConnectionStatus.joined => Icons.check_circle,
        SocketConnectionStatus.connected => Icons.sync,
        SocketConnectionStatus.connecting => Icons.hourglass_empty,
        SocketConnectionStatus.reconnecting => Icons.loop,
        SocketConnectionStatus.error => Icons.error,
        SocketConnectionStatus.disconnected => Icons.cancel,
      };

  // ─── Build ─────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final socketState = ref.watch(socketStateProvider);
    final socketStatus = socketState.status;

    return Scaffold(
      appBar: AppBar(
        title: const Text('XTS Market Data'),
        backgroundColor: const Color(0xFF1565C0),
        foregroundColor: Colors.white,
        bottom: TabBar(
          controller: _tabController,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white60,
          indicatorColor: Colors.white,
          tabs: const [
            Tab(icon: Icon(Icons.tune), text: 'Subscription'),
            Tab(icon: Icon(Icons.show_chart), text: 'Feed'),
          ],
        ),
      ),
      body: Column(
        children: [
          // ── Status bar ─────────────────────────────────────────────────────
          Container(
            color: Colors.grey.shade100,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            child: Row(
              children: [
                Icon(_statusIcon(socketStatus),
                    color: _statusColor(socketStatus), size: 14),
                const SizedBox(width: 4),
                Text(
                  'MD: ${socketState.message}',
                  style: TextStyle(
                    color: _statusColor(socketStatus),
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                if (socketState.reconnectAttempts > 0) ...[
                  const SizedBox(width: 4),
                  Text(
                    '(attempt ${socketState.reconnectAttempts})',
                    style: const TextStyle(fontSize: 10, color: Colors.amber),
                  ),
                ],
              ],
            ),
          ),
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                _buildSubscriptionTab(socketState),
                _buildFeedTab(),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ─── Tab 1: Subscription ──────────────────────────────────────────────────

  Widget _buildSubscriptionTab(SocketState socketState) {
    final isConnected =
        socketState.status != SocketConnectionStatus.disconnected &&
            socketState.status != SocketConnectionStatus.error;
    final isJoined = socketState.status == SocketConnectionStatus.joined;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _sectionTitle('Socket.IO Market Data Feed'),
          const Text(
            'Endpoint: https://xtsuat.myfindoc.com?token=<jwt>&userID=<id>&publishFormat=JSON&broadcastMode=Full\n'
            'Path: /apibinarymarketdata/socket.io\n'
            'Events: connect · joined · xts-binary-packet · error · disconnect',
            style: TextStyle(color: Colors.grey, fontSize: 11),
          ),
          const SizedBox(height: 12),

          // URL
          TextField(
            controller: _mdUrlController,
            enabled: !isConnected,
            decoration: const InputDecoration(
              labelText: 'Base URL',
              hintText: 'https://xtsuat.myfindoc.com',
              border: OutlineInputBorder(),
              prefixIcon: Icon(Icons.dns),
            ),
          ),
          const SizedBox(height: 8),

          // Token
          TextField(
            controller: _mdTokenController,
            enabled: !isConnected,
            maxLines: 2,
            decoration: const InputDecoration(
              labelText: 'JWT Token',
              border: OutlineInputBorder(),
              prefixIcon: Icon(Icons.vpn_key),
            ),
          ),
          const SizedBox(height: 8),

          // User ID
          TextField(
            controller: _mdUserIDController,
            enabled: !isConnected,
            decoration: const InputDecoration(
              labelText: 'User ID',
              border: OutlineInputBorder(),
              prefixIcon: Icon(Icons.person),
            ),
          ),
          const SizedBox(height: 12),

          // Connect / Disconnect
          SizedBox(
            width: double.infinity,
            height: 48,
            child: isConnected
                ? ElevatedButton.icon(
                    onPressed: () =>
                        ref.read(socketServiceProvider).disconnect(),
                    icon: const Icon(Icons.link_off),
                    label: const Text('Disconnect'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.red,
                      foregroundColor: Colors.white,
                    ),
                  )
                : ElevatedButton.icon(
                    onPressed: () {
                      ref.read(socketServiceProvider).connect(
                            serverUrl: _mdUrlController.text.trim(),
                            token: _mdTokenController.text.trim(),
                            userID: _mdUserIDController.text.trim(),
                          );
                    },
                    icon: const Icon(Icons.link),
                    label: const Text('Connect'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF1565C0),
                      foregroundColor: Colors.white,
                    ),
                  ),
          ),

          if (!isJoined && isConnected) ...[
            const SizedBox(height: 12),
            _waitingBanner('Waiting for "joined" event before subscribing...'),
          ],

          // ── Subscribe section (only when joined) ─────────────────────────
          if (isJoined) ...[
            const SizedBox(height: 24),
            const Divider(),
            _sectionTitle('Subscribe to Instruments'),

            // Message code selector
            DropdownButtonFormField<int>(
              value: _selectedMessageCode,
              decoration: const InputDecoration(
                labelText: 'Feed Type (xtsMessageCode)',
                border: OutlineInputBorder(),
                contentPadding:
                    EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              ),
              items: const [
                DropdownMenuItem(
                    value: 1501, child: Text('1501 — Touchline')),
                DropdownMenuItem(
                    value: 1502, child: Text('1502 — Market Depth')),
                DropdownMenuItem(
                    value: 1510, child: Text('1510 — Open Interest')),
                DropdownMenuItem(
                    value: 1512, child: Text('1512 — LTP (Level-1)')),
              ],
              onChanged: (v) => setState(() => _selectedMessageCode = v!),
            ),
            const SizedBox(height: 12),

            // Instrument rows header
            const Row(
              children: [
                Expanded(
                  flex: 3,
                  child: Text('Exchange Segment',
                      style: TextStyle(
                          fontSize: 11,
                          color: Colors.grey,
                          fontWeight: FontWeight.w600)),
                ),
                SizedBox(width: 8),
                Expanded(
                  flex: 3,
                  child: Text('Instrument ID',
                      style: TextStyle(
                          fontSize: 11,
                          color: Colors.grey,
                          fontWeight: FontWeight.w600)),
                ),
                SizedBox(width: 36),
              ],
            ),
            const SizedBox(height: 6),

            // Instrument list rows
            ..._instruments.asMap().entries.map((entry) {
              final i = entry.key;
              final row = entry.value;
              return Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  children: [
                    // Segment dropdown
                    Expanded(
                      flex: 3,
                      child: DropdownButtonFormField<int>(
                        value: row.segment,
                        isDense: true,
                        decoration: const InputDecoration(
                          border: OutlineInputBorder(),
                          contentPadding: EdgeInsets.symmetric(
                              horizontal: 10, vertical: 10),
                        ),
                        items: kSegmentNames.entries
                            .map((e) => DropdownMenuItem(
                                  value: e.key,
                                  child: Text(
                                    e.value,
                                    style: const TextStyle(fontSize: 13),
                                  ),
                                ))
                            .toList(),
                        onChanged: (v) =>
                            setState(() => row.segment = v ?? row.segment),
                      ),
                    ),
                    const SizedBox(width: 8),
                    // Instrument ID
                    Expanded(
                      flex: 3,
                      child: TextField(
                        controller: row.idCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          hintText: 'Instr ID',
                          border: OutlineInputBorder(),
                          contentPadding: EdgeInsets.symmetric(
                              horizontal: 10, vertical: 10),
                        ),
                      ),
                    ),
                    const SizedBox(width: 4),
                    // Remove button
                    SizedBox(
                      width: 32,
                      child: _instruments.length > 1
                          ? IconButton(
                              padding: EdgeInsets.zero,
                              icon: const Icon(Icons.remove_circle_outline,
                                  color: Colors.red, size: 20),
                              onPressed: () => setState(() {
                                _instruments[i].dispose();
                                _instruments.removeAt(i);
                              }),
                            )
                          : const SizedBox(),
                    ),
                  ],
                ),
              );
            }),

            // Add row button
            TextButton.icon(
              onPressed: () => setState(() => _instruments.add(_InstrumentRow())),
              icon: const Icon(Icons.add, size: 16),
              label: const Text('Add Instrument'),
              style: TextButton.styleFrom(
                  foregroundColor: const Color(0xFF1565C0)),
            ),

            const SizedBox(height: 12),

            // Subscribe / Unsubscribe buttons
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () {
                      final payload = _buildPayload();
                      if (payload.isEmpty) return;
                      ref.read(socketServiceProvider).subscribe(
                            payload,
                            messageCode: _selectedMessageCode,
                          );
                      _tabController.animateTo(1);
                    },
                    icon: const Icon(Icons.add_circle_outline),
                    label: Text(
                        'Subscribe (${_instruments.length})'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.green,
                      foregroundColor: Colors.white,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () {
                      final payload = _buildPayload();
                      if (payload.isEmpty) return;
                      ref.read(socketServiceProvider).unsubscribe(
                            payload,
                            messageCode: _selectedMessageCode,
                          );
                    },
                    icon: const Icon(Icons.remove_circle_outline),
                    label: const Text('Unsubscribe'),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  // ─── Tab 2: Feed ──────────────────────────────────────────────────────────

  Widget _buildFeedTab() {
    final feedMap = ref.watch(marketFeedProvider);

    if (feedMap.isEmpty) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.show_chart, size: 64, color: Colors.grey),
            SizedBox(height: 16),
            Text('No market data yet.',
                style: TextStyle(color: Colors.grey, fontSize: 16)),
            SizedBox(height: 8),
            Text('Connect → Subscribe → wait for binary packets.',
                style: TextStyle(color: Colors.grey)),
          ],
        ),
      );
    }

    return ListView(
      padding: const EdgeInsets.all(12),
      children: feedMap.values.map((md) {
        final chgColor = md.percentChange >= 0 ? Colors.green : Colors.red;
        return Card(
          margin: const EdgeInsets.only(bottom: 10),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('ID: ${md.exchangeInstrumentID}',
                            style: const TextStyle(
                                fontWeight: FontWeight.bold, fontSize: 15)),
                        Text(
                            '${kSegmentNames[md.exchangeSegment] ?? 'Seg ${md.exchangeSegment}'}  [${md.feedType}]',
                            style: const TextStyle(
                                color: Colors.grey, fontSize: 11)),
                      ],
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          md.ltp.toStringAsFixed(2),
                          style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 22,
                              color: chgColor),
                        ),
                        Text(
                          '${md.percentChange >= 0 ? '+' : ''}${md.percentChange.toStringAsFixed(2)}%',
                          style: TextStyle(color: chgColor, fontSize: 13),
                        ),
                      ],
                    ),
                  ],
                ),
                const Divider(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    _ohlcCell('Open', md.open),
                    _ohlcCell('High', md.high, color: Colors.green),
                    _ohlcCell('Low', md.low, color: Colors.red),
                    _ohlcCell('Close', md.close),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                        child: _bidAskBox('BID', md.bidPrice, md.bidSize,
                            Colors.green.shade50, Colors.green)),
                    const SizedBox(width: 8),
                    Expanded(
                        child: _bidAskBox('ASK', md.askPrice, md.askSize,
                            Colors.red.shade50, Colors.red)),
                  ],
                ),
                const SizedBox(height: 8),
                _dataRow('LTQ', md.ltq.toString()),
                _dataRow('Volume', md.totalTradedQuantity.toString()),
                _dataRow('ATP', md.averageTradedPrice.toStringAsFixed(2)),
                const SizedBox(height: 8),
                Row(
                  children: [
                    // View Depth
                    TextButton.icon(
                      onPressed: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => MarketDepthScreen(
                            exchangeInstrumentID: md.exchangeInstrumentID,
                            exchangeSegment: md.exchangeSegment,
                          ),
                        ),
                      ),
                      icon: const Icon(Icons.stacked_bar_chart, size: 14),
                      label: const Text('Depth',
                          style: TextStyle(fontSize: 12)),
                      style: TextButton.styleFrom(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 4),
                        foregroundColor: const Color(0xFF1565C0),
                      ),
                    ),
                    const Spacer(),
                    // Unsubscribe + remove card
                    TextButton.icon(
                      onPressed: () {
                        final code = _feedTypeToCode(md.feedType);
                        ref.read(socketServiceProvider).unsubscribe(
                          [
                            {
                              'exchangeSegment': md.exchangeSegment,
                              'exchangeInstrumentID': md.exchangeInstrumentID,
                            }
                          ],
                          messageCode: code,
                        );
                        ref
                            .read(marketFeedProvider.notifier)
                            .remove(md.exchangeInstrumentID);
                      },
                      icon: const Icon(Icons.remove_circle_outline, size: 14),
                      label: const Text('Remove',
                          style: TextStyle(fontSize: 12)),
                      style: TextButton.styleFrom(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 4),
                        foregroundColor: Colors.red,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }

  static int _feedTypeToCode(String feedType) => switch (feedType) {
        'MARKETDEPTH' => 1502,
        'OPENINTEREST' => 1510,
        _ => 1501, // TOUCHLINE
      };

  List<Map<String, int>> _buildPayload() {
    return _instruments
        .map((r) => {
              'exchangeSegment': r.segment,
              'exchangeInstrumentID': int.tryParse(r.idCtrl.text.trim()) ?? 0,
            })
        .where((m) => m['exchangeInstrumentID']! > 0)
        .toList();
  }

  // ─── Reusable sub-widgets ──────────────────────────────────────────────────

  Widget _bidAskBox(String label, double price, int size, Color bg, Color fg) {
    return Container(
      padding: const EdgeInsets.all(8),
      decoration:
          BoxDecoration(color: bg, borderRadius: BorderRadius.circular(6)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(label,
            style: TextStyle(
                color: fg, fontWeight: FontWeight.bold, fontSize: 10)),
        Text(price.toStringAsFixed(2),
            style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
        Text('Qty: $size',
            style: const TextStyle(color: Colors.grey, fontSize: 10)),
      ]),
    );
  }

  Widget _ohlcCell(String label, double value, {Color? color}) =>
      Column(children: [
        Text(label, style: const TextStyle(color: Colors.grey, fontSize: 10)),
        Text(
          value.toStringAsFixed(2),
          style: TextStyle(
              fontWeight: FontWeight.w600,
              fontSize: 13,
              color: color ?? Colors.black87),
        ),
      ]);

  Widget _dataRow(String label, String value, {Color? color}) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(label,
                style: const TextStyle(color: Colors.grey, fontSize: 12)),
            Text(value,
                style: TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 12,
                    color: color ?? Colors.black87)),
          ],
        ),
      );

  Widget _sectionTitle(String title) => Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: Text(title,
            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold)),
      );

  Widget _waitingBanner(String msg) => Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.orange.shade50,
          border: Border.all(color: Colors.orange),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(children: [
          const Icon(Icons.hourglass_bottom, color: Colors.orange, size: 18),
          const SizedBox(width: 8),
          Expanded(
            child: Text(msg,
                style: const TextStyle(color: Colors.orange, fontSize: 12)),
          ),
        ]),
      );

}

// ─── Exchange segment lookup ──────────────────────────────────────────────────

const Map<int, String> kSegmentNames = {
  1: 'NSECM',
  2: 'NSEFO',
  3: 'NSECD',
  4: 'NSECO',
  11: 'BSECM',
  12: 'BSEFO',
  13: 'BSECD',
  51: 'MCXFO',
  21: 'NCDEX',
};

// ─── Instrument row model ─────────────────────────────────────────────────────

class _InstrumentRow {
  int segment = 1;
  final TextEditingController idCtrl = TextEditingController();

  void dispose() => idCtrl.dispose();
}
