import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/market_feed_provider.dart';

class MarketDepthScreen extends ConsumerWidget {
  final int exchangeInstrumentID;
  final int exchangeSegment;

  const MarketDepthScreen({
    super.key,
    required this.exchangeInstrumentID,
    required this.exchangeSegment,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final entity = ref.watch(instrumentFeedProvider(exchangeInstrumentID));

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: Text(
          'Instrument $exchangeInstrumentID',
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
        ),
        backgroundColor: Colors.white,
        foregroundColor: Colors.black87,
        elevation: 0.5,
        actions: [
          if (entity != null)
            Padding(
              padding: const EdgeInsets.only(right: 12),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    _fmt(entity.ltp),
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                      color: entity.percentChange >= 0
                          ? const Color(0xFF00875A)
                          : Colors.red,
                    ),
                  ),
                  Text(
                    '${entity.percentChange >= 0 ? '+' : ''}${entity.percentChange.toStringAsFixed(2)}%',
                    style: TextStyle(
                      fontSize: 11,
                      color: entity.percentChange >= 0
                          ? const Color(0xFF00875A)
                          : Colors.red,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
      body: entity == null
          ? const _WaitingDepth()
          : entity.depthBid.isEmpty && entity.feedType != 'MARKETDEPTH'
              ? _WaitingDepth(entity: entity)
              : _DepthBody(entity: entity),
    );
  }
}

// ─── Waiting placeholder ───────────────────────────────────────────────────────

class _WaitingDepth extends StatelessWidget {
  final MarketFeedEntity? entity;
  const _WaitingDepth({this.entity});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.hourglass_top, size: 48, color: Colors.grey),
          const SizedBox(height: 12),
          Text(
            entity == null
                ? 'Waiting for data...'
                : 'Waiting for depth (1502) data...',
            style: const TextStyle(color: Colors.grey, fontSize: 15),
          ),
          const SizedBox(height: 6),
          const Text(
            'Subscribe with messageCode 1502 to see depth.',
            style: TextStyle(color: Colors.grey, fontSize: 12),
          ),
          if (entity != null) ...[
            const SizedBox(height: 20),
            Text('LTP: ${_fmt(entity!.ltp)}',
                style: const TextStyle(fontWeight: FontWeight.bold)),
          ],
        ],
      ),
    );
  }
}

// ─── Full depth body ───────────────────────────────────────────────────────────

class _DepthBody extends StatelessWidget {
  final MarketFeedEntity entity;
  const _DepthBody({required this.entity});

  @override
  Widget build(BuildContext context) {
    final bids = entity.depthBid.take(5).toList();
    final asks = entity.depthAsk.take(5).toList();

    final totalBuy = entity.totalBuyQuantity;
    final totalSell = entity.totalSellQuantity;
    final total = totalBuy + totalSell;
    final buyPct = total > 0 ? totalBuy / total : 0.5;

    final bidTotal =
        bids.fold<int>(0, (sum, r) => sum + r.size);
    final askTotal =
        asks.fold<int>(0, (sum, r) => sum + r.size);

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Market Depth header ─────────────────────────────────────────────
          const _SectionHeader('Market Depth'),

          // ── Buy/Sell percentage bar ─────────────────────────────────────────
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Buy Orders',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey.shade700,
                      ),
                    ),
                    Text(
                      'Sell Orders',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey.shade700,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 3),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      '${(buyPct * 100).toStringAsFixed(2)}%',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF00875A),
                        fontSize: 13,
                      ),
                    ),
                    Text(
                      '${((1 - buyPct) * 100).toStringAsFixed(2)}%',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        color: Colors.red,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: SizedBox(
                    height: 7,
                    child: Row(
                      children: [
                        Expanded(
                          flex: (buyPct * 1000).round(),
                          child: Container(color: const Color(0xFF00875A)),
                        ),
                        Expanded(
                          flex: ((1 - buyPct) * 1000).round(),
                          child: Container(color: Colors.red),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),

          // ── Depth table ─────────────────────────────────────────────────────
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Table(
              columnWidths: const {
                0: FlexColumnWidth(2),
                1: FlexColumnWidth(1.5),
                2: FlexColumnWidth(2),
                3: FlexColumnWidth(2),
                4: FlexColumnWidth(1.5),
                5: FlexColumnWidth(2),
              },
              children: [
                // Header
                TableRow(
                  decoration: BoxDecoration(
                    border: Border(
                      bottom: BorderSide(color: Colors.grey.shade200),
                    ),
                  ),
                  children: const [
                    _THeader('Bid'),
                    _THeader('Order'),
                    _THeader('Qty', right: true),
                    _THeader('Ask'),
                    _THeader('Order'),
                    _THeader('Qty', right: true),
                  ],
                ),
                // 5 depth rows
                for (int i = 0; i < 5; i++)
                  TableRow(
                    children: [
                      // Bid price
                      _TCell(
                        i < bids.length
                            ? _fmt(bids[i].rowPrice)
                            : '-',
                        color: const Color(0xFF00875A),
                        bold: true,
                      ),
                      // Bid orders
                      _TCell(
                        i < bids.length ? '${bids[i].totalOrders}' : '-',
                        color: Colors.black87,
                      ),
                      // Bid qty (highlighted)
                      _TCell(
                        i < bids.length
                            ? _fmtQty(bids[i].size)
                            : '-',
                        color: const Color(0xFF00875A),
                        bgColor: const Color(0xFFE8F5E9),
                        right: true,
                      ),
                      // Ask price
                      _TCell(
                        i < asks.length
                            ? _fmt(asks[i].rowPrice)
                            : '-',
                        color: Colors.black87,
                        bold: true,
                      ),
                      // Ask orders
                      _TCell(
                        i < asks.length ? '${asks[i].totalOrders}' : '-',
                        color: Colors.black87,
                      ),
                      // Ask qty (highlighted)
                      _TCell(
                        i < asks.length
                            ? _fmtQty(asks[i].size)
                            : '-',
                        color: Colors.red,
                        bgColor: const Color(0xFFFFEBEE),
                        right: true,
                      ),
                    ],
                  ),
                // Totals row
                TableRow(
                  decoration: BoxDecoration(
                    border: Border(
                      top: BorderSide(color: Colors.grey.shade300),
                    ),
                    color: Colors.grey.shade50,
                  ),
                  children: [
                    const _TCell('Bid Total',
                        color: Colors.black54, bold: true),
                    const _TCell(''),
                    _TCell(
                      _fmtQty(bidTotal),
                      color: const Color(0xFF00875A),
                      bold: true,
                      right: true,
                    ),
                    const _TCell('Ask Total',
                        color: Colors.black54, bold: true),
                    const _TCell(''),
                    _TCell(
                      _fmtQty(askTotal),
                      color: Colors.red,
                      bold: true,
                      right: true,
                    ),
                  ],
                ),
              ],
            ),
          ),

          const SizedBox(height: 20),
          const Divider(height: 1),

          // ── Market Today ────────────────────────────────────────────────────
          const _SectionHeader('Market Today'),

          // Today Low / High range
          _RangeRow(
            label: 'Today Low',
            labelRight: 'Today High',
            valLeft: entity.low,
            valRight: entity.high,
            current: entity.ltp,
          ),

          const SizedBox(height: 12),

          // Stats grid
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Column(
              children: [
                _StatRow(
                  label1: 'Volume',
                  val1: _fmtQty(entity.totalTradedQuantity),
                  label2: 'Avg. Trade Price',
                  val2: '₹${_fmt(entity.averageTradedPrice)}',
                ),
                const SizedBox(height: 12),
                _StatRow(
                  label1: 'Prev. Close',
                  val1: '₹ ${_fmt(entity.close)}',
                  label2: 'Open',
                  val2: '₹ ${_fmt(entity.open)}',
                ),
                const SizedBox(height: 12),
                _StatRow(
                  label1: 'Today Low',
                  val1: '₹${_fmt(entity.low)}',
                  label2: 'Today High',
                  val2: '₹${_fmt(entity.high)}',
                ),
                const SizedBox(height: 12),
                _StatRow(
                  label1: 'Last Traded Qty.',
                  val1: '${entity.ltq}',
                  label2: 'Last Traded Time',
                  val2: _fmtTimestamp(entity.updatedAt),
                ),
              ],
            ),
          ),

          const SizedBox(height: 24),
        ],
      ),
    );
  }
}

// ─── Range indicator row ───────────────────────────────────────────────────────

class _RangeRow extends StatelessWidget {
  final String label;
  final String labelRight;
  final double valLeft;
  final double valRight;
  final double current;

  const _RangeRow({
    required this.label,
    required this.labelRight,
    required this.valLeft,
    required this.valRight,
    required this.current,
  });

  @override
  Widget build(BuildContext context) {
    final range = valRight - valLeft;
    final fraction =
        range > 0 ? ((current - valLeft) / range).clamp(0.0, 1.0) : 0.5;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(label,
                  style: const TextStyle(color: Colors.black54, fontSize: 12)),
              Text(labelRight,
                  style: const TextStyle(color: Colors.black54, fontSize: 12)),
            ],
          ),
          const SizedBox(height: 2),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(_fmt(valLeft),
                  style: const TextStyle(
                      fontWeight: FontWeight.bold, fontSize: 13)),
              Text(_fmt(valRight),
                  style: const TextStyle(
                      fontWeight: FontWeight.bold, fontSize: 13)),
            ],
          ),
          const SizedBox(height: 6),
          LayoutBuilder(builder: (ctx, constraints) {
            final w = constraints.maxWidth;
            return Stack(
              clipBehavior: Clip.none,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(3),
                  child: SizedBox(
                    height: 6,
                    child: Row(
                      children: [
                        Expanded(
                          flex: (fraction * 1000).round(),
                          child: Container(color: const Color(0xFF5C6BC0)),
                        ),
                        Expanded(
                          flex: ((1 - fraction) * 1000).round(),
                          child: Container(color: const Color(0xFFBBBEF8)),
                        ),
                      ],
                    ),
                  ),
                ),
                Positioned(
                  left: (w * fraction).clamp(4, w - 4) - 5,
                  top: -3,
                  child: Container(
                    width: 10,
                    height: 12,
                    decoration: const BoxDecoration(
                      color: Colors.black87,
                      shape: BoxShape.rectangle,
                      borderRadius: BorderRadius.all(Radius.circular(2)),
                    ),
                  ),
                ),
              ],
            );
          }),
        ],
      ),
    );
  }
}

// ─── Stat row (2 columns) ─────────────────────────────────────────────────────

class _StatRow extends StatelessWidget {
  final String label1;
  final String val1;
  final String label2;
  final String val2;

  const _StatRow({
    required this.label1,
    required this.val1,
    required this.label2,
    required this.val2,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.grey.shade50,
        borderRadius: BorderRadius.circular(8),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label1,
                    style: TextStyle(
                        fontSize: 11, color: Colors.grey.shade600)),
                const SizedBox(height: 2),
                Text(val1,
                    style: const TextStyle(
                        fontSize: 15, fontWeight: FontWeight.bold)),
              ],
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(label2,
                    style: TextStyle(
                        fontSize: 11, color: Colors.grey.shade600)),
                const SizedBox(height: 2),
                Text(val2,
                    style: const TextStyle(
                        fontSize: 15, fontWeight: FontWeight.bold)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Section header ───────────────────────────────────────────────────────────

class _SectionHeader extends StatelessWidget {
  final String title;
  const _SectionHeader(this.title);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.bold,
          color: Colors.black87,
        ),
      ),
    );
  }
}

// ─── Table helpers ────────────────────────────────────────────────────────────

class _THeader extends StatelessWidget {
  final String text;
  final bool right;
  const _THeader(this.text, {this.right = false});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Text(
        text,
        textAlign: right ? TextAlign.right : TextAlign.left,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: Colors.grey.shade600,
        ),
      ),
    );
  }
}

class _TCell extends StatelessWidget {
  final String text;
  final Color color;
  final Color? bgColor;
  final bool bold;
  final bool right;

  const _TCell(
    this.text, {
    this.color = Colors.black87,
    this.bgColor,
    this.bold = false,
    this.right = false,
  });

  @override
  Widget build(BuildContext context) {
    Widget cell = Padding(
      padding: const EdgeInsets.symmetric(vertical: 5, horizontal: 2),
      child: Text(
        text,
        textAlign: right ? TextAlign.right : TextAlign.left,
        style: TextStyle(
          fontSize: 12,
          color: color,
          fontWeight: bold ? FontWeight.bold : FontWeight.normal,
        ),
      ),
    );

    if (bgColor != null) {
      cell = Container(
        color: bgColor,
        child: cell,
      );
    }

    return cell;
  }
}

// ─── Helpers ─────────────────────────────────────────────────────────────────

String _fmt(double v) {
  if (v.isNaN || v.isInfinite) return '-';
  return v.toStringAsFixed(2);
}

String _fmtQty(int v) {
  if (v >= 10000000) return '${(v / 10000000).toStringAsFixed(2)}Cr';
  if (v >= 100000) return '${(v / 100000).toStringAsFixed(2)}L';
  if (v >= 1000) {
    final s = v.toString();
    final result = StringBuffer();
    for (int i = 0; i < s.length; i++) {
      if (i > 0 && (s.length - i) % 2 == 0) result.write(',');
      result.write(s[i]);
    }
    return result.toString();
  }
  return '$v';
}

String _fmtTimestamp(DateTime dt) {
  final h = dt.hour.toString().padLeft(2, '0');
  final m = dt.minute.toString().padLeft(2, '0');
  final s = dt.second.toString().padLeft(2, '0');
  const months = [
    '', 'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
  ];
  return '$h:$m:$s ${dt.day} ${months[dt.month]} ${dt.year.toString().substring(2)}';
}
