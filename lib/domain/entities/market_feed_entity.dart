import '../../xts/xts_models.dart';

/// Clean domain entity for a single instrument's market snapshot.
/// Constructed from either a [TouchlineData] or [MarketDepthData] binary packet.
class MarketFeedEntity {
  final int exchangeSegment;
  final int exchangeInstrumentID;
  final double ltp;
  final int ltq;
  final double bidPrice;
  final int bidSize;
  final double askPrice;
  final int askSize;
  final int totalBuyQuantity;
  final int totalSellQuantity;
  final int totalTradedQuantity;
  final double averageTradedPrice;
  final double percentChange;
  final double open;
  final double high;
  final double low;
  final double close;
  final double totalValueTraded;
  final String feedType; // 'TOUCHLINE' | 'MARKETDEPTH'
  final List<MarketDepthRow> depthBid;
  final List<MarketDepthRow> depthAsk;
  final DateTime updatedAt;

  const MarketFeedEntity({
    required this.exchangeSegment,
    required this.exchangeInstrumentID,
    required this.ltp,
    required this.ltq,
    required this.bidPrice,
    required this.bidSize,
    required this.askPrice,
    required this.askSize,
    required this.totalBuyQuantity,
    required this.totalSellQuantity,
    required this.totalTradedQuantity,
    required this.averageTradedPrice,
    required this.percentChange,
    required this.open,
    required this.high,
    required this.low,
    required this.close,
    required this.totalValueTraded,
    required this.feedType,
    required this.depthBid,
    required this.depthAsk,
    required this.updatedAt,
  });

  factory MarketFeedEntity.fromTouchline(TouchlineData t) => MarketFeedEntity(
        exchangeSegment: t.exchangeSegment,
        exchangeInstrumentID: t.exchangeInstrumentId,
        ltp: t.ltp,
        ltq: t.ltq,
        bidPrice: t.bid.rowPrice,
        bidSize: t.bid.size,
        askPrice: t.ask.rowPrice,
        askSize: t.ask.size,
        totalBuyQuantity: t.totalBuyQuantity,
        totalSellQuantity: t.totalSellQuantity,
        totalTradedQuantity: t.totalTradedQuantity,
        averageTradedPrice: t.averageTradedPrice,
        percentChange: t.percentChange,
        open: t.open,
        high: t.high,
        low: t.low,
        close: t.close,
        totalValueTraded: t.totalValueTraded,
        feedType: 'TOUCHLINE',
        depthBid: const [],
        depthAsk: const [],
        updatedAt: DateTime.now(),
      );

  factory MarketFeedEntity.fromMarketDepth(MarketDepthData d) => MarketFeedEntity(
        exchangeSegment: d.exchangeSegment,
        exchangeInstrumentID: d.exchangeInstrumentId,
        ltp: d.ltp,
        ltq: d.ltq,
        bidPrice: d.bid.isNotEmpty ? d.bid.first.rowPrice : 0,
        bidSize: d.bid.isNotEmpty ? d.bid.first.size : 0,
        askPrice: d.ask.isNotEmpty ? d.ask.first.rowPrice : 0,
        askSize: d.ask.isNotEmpty ? d.ask.first.size : 0,
        totalBuyQuantity: d.totalBuyQuantity,
        totalSellQuantity: d.totalSellQuantity,
        totalTradedQuantity: d.totalTradedQuantity,
        averageTradedPrice: d.averageTradedPrice,
        percentChange: d.percentChange,
        open: d.open,
        high: d.high,
        low: d.low,
        close: d.close,
        totalValueTraded: d.totalValueTraded,
        feedType: 'MARKETDEPTH',
        depthBid: d.bid,
        depthAsk: d.ask,
        updatedAt: DateTime.now(),
      );
}
