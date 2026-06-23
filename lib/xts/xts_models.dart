import 'dart:convert';
import 'binary_reader.dart';

// Version_1_0_1_2983 = 4 → enables sequenceNumber + skipBytes fields
const int _kVersionWithSeqNum = 4;

class MarketDepthRow {
  final int size;
  final double rowPrice;
  final int totalOrders;
  final int backMarketMakerFlag;

  const MarketDepthRow({
    required this.size,
    required this.rowPrice,
    required this.totalOrders,
    required this.backMarketMakerFlag,
  });

  // Matches Python MarketDeptRowInfo.deserialize()
  static MarketDepthRow deserialize(BinaryReader r) {
    final size = r.readInt64FromBytes();
    final rowPrice = r.readDoubleFromBytes();
    final totalOrders = r.readUint32();
    final backMarketMakerFlag = r.readInt16();
    return MarketDepthRow(
      size: size,
      rowPrice: rowPrice,
      totalOrders: totalOrders,
      backMarketMakerFlag: backMarketMakerFlag,
    );
  }

  Map<String, dynamic> toMap() => {
        'size': size,
        'rowprice': rowPrice,
        'totalOrders': totalOrders,
        'backmarketmakerflag': backMarketMakerFlag,
      };
}

/// Touchline data — message code 1501
class TouchlineData {
  final int messageVersion;
  final int applicationType;
  final int tokenID;
  final int? sequenceNumber;
  final int? skipBytes;
  final int exchangeSegment;
  final int exchangeInstrumentId;
  final int exchangeTimestamp;
  final MarketDepthRow bid;
  final MarketDepthRow ask;
  final int lut;
  final double ltp;
  final int ltq;
  final int totalBuyQuantity;
  final int totalSellQuantity;
  final int totalTradedQuantity;
  final double averageTradedPrice;
  final int lastTradedTime;
  final double percentChange;
  final double open;
  final double high;
  final double low;
  final double close;
  final double totalValueTraded;
  final int bbTotalBuy;
  final int bbTotalSell;
  final int bookType;
  final int marketType;

  const TouchlineData({
    required this.messageVersion,
    required this.applicationType,
    required this.tokenID,
    this.sequenceNumber,
    this.skipBytes,
    required this.exchangeSegment,
    required this.exchangeInstrumentId,
    required this.exchangeTimestamp,
    required this.bid,
    required this.ask,
    required this.lut,
    required this.ltp,
    required this.ltq,
    required this.totalBuyQuantity,
    required this.totalSellQuantity,
    required this.totalTradedQuantity,
    required this.averageTradedPrice,
    required this.lastTradedTime,
    required this.percentChange,
    required this.open,
    required this.high,
    required this.low,
    required this.close,
    required this.totalValueTraded,
    required this.bbTotalBuy,
    required this.bbTotalSell,
    required this.bookType,
    required this.marketType,
  });

  // Called AFTER caller has consumed the 2-byte messageCode from the reader.
  // Mirrors Python Touchline.deserialize(reader, count).
  static TouchlineData deserialize(BinaryReader r) {
    final messageVersion = r.readUint16();
    final applicationType = r.readUint16();
    final tokenID = r.readUint64();

    int? sequenceNumber;
    int? skipBytes;
    if (messageVersion >= _kVersionWithSeqNum) {
      sequenceNumber = r.readUint64();
      skipBytes = r.readInt32();
    }

    final exchangeSegment = r.readInt16();
    final exchangeInstrumentId = r.readInt32();
    final exchangeTimestamp = r.readUint64();

    final bid = MarketDepthRow.deserialize(r);
    final ask = MarketDepthRow.deserialize(r);

    final lut = r.readUint64();
    final ltp = r.readDoubleFromBytes();
    final ltq = r.readInt64FromBytes();
    final totalBuyQuantity = r.readInt64FromBytes();
    final totalSellQuantity = r.readInt64FromBytes();
    final totalTradedQuantity = r.readInt64FromBytes();
    final averageTradedPrice = r.readDoubleFromBytes();
    final lastTradedTime = r.readInt64();
    final percentChange = r.readDoubleFromBytes();
    final open = r.readDoubleFromBytes();
    final high = r.readDoubleFromBytes();
    final low = r.readDoubleFromBytes();
    final close = r.readDoubleFromBytes();
    final totalValueTraded = r.readDoubleFromBytes();
    final bbTotalBuy = r.readInt16();
    final bbTotalSell = r.readInt16();
    final bookType = r.readInt16();
    final marketType = r.readInt16();

    return TouchlineData(
      messageVersion: messageVersion,
      applicationType: applicationType,
      tokenID: tokenID,
      sequenceNumber: sequenceNumber,
      skipBytes: skipBytes,
      exchangeSegment: exchangeSegment,
      exchangeInstrumentId: exchangeInstrumentId,
      exchangeTimestamp: exchangeTimestamp,
      bid: bid,
      ask: ask,
      lut: lut,
      ltp: ltp,
      ltq: ltq,
      totalBuyQuantity: totalBuyQuantity,
      totalSellQuantity: totalSellQuantity,
      totalTradedQuantity: totalTradedQuantity,
      averageTradedPrice: averageTradedPrice,
      lastTradedTime: lastTradedTime,
      percentChange: percentChange,
      open: open,
      high: high,
      low: low,
      close: close,
      totalValueTraded: totalValueTraded,
      bbTotalBuy: bbTotalBuy,
      bbTotalSell: bbTotalSell,
      bookType: bookType,
      marketType: marketType,
    );
  }

  Map<String, dynamic> toMap() => {
        'TOUCHLINE': {
          'messageVersion': messageVersion,
          'applicationType': applicationType,
          'tokenID': tokenID,
          'sequenceNumber': sequenceNumber,
          'skipBytes': skipBytes,
          'exchangeSegment': exchangeSegment,
          'exchangeInstrumentId': exchangeInstrumentId,
          'exchangeTimestamp': exchangeTimestamp,
          'Bid': bid.toMap(),
          'Ask': ask.toMap(),
          'lut': lut,
          'LTP': ltp,
          'ltq': ltq,
          'totalBuyQuantity': totalBuyQuantity,
          'totalSellQuantity': totalSellQuantity,
          'totalTradedQuantity': totalTradedQuantity,
          'averageTradedPrice': averageTradedPrice,
          'lastTradedTime': lastTradedTime,
          'percentChange': percentChange,
          'open': open,
          'high': high,
          'low': low,
          'close': close,
          'totalValueTraded': totalValueTraded,
          'bbTotalBuy': bbTotalBuy,
          'bbTotalSell': bbTotalSell,
          'BookType': bookType,
          'MarketType': marketType,
        }
      };
}

/// Market Depth data — message code 1502
class MarketDepthData {
  final int messageVersion;
  final int applicationType;
  final int tokenID;
  final int? sequenceNumber;
  final int? skipBytes;
  final int exchangeSegment;
  final int exchangeInstrumentId;
  final int exchangeTimestamp;
  final int bidCount;
  final List<MarketDepthRow> bid;
  final int askCount;
  final List<MarketDepthRow> ask;
  final int lut;
  final double ltp;
  final int ltq;
  final int totalBuyQuantity;
  final int totalSellQuantity;
  final int totalTradedQuantity;
  final double averageTradedPrice;
  final int lastTradedTime;
  final double percentChange;
  final double open;
  final double high;
  final double low;
  final double close;
  final double totalValueTraded;
  final int bbTotalBuy;
  final int bbTotalSell;
  final int bookType;
  final int marketType;

  const MarketDepthData({
    required this.messageVersion,
    required this.applicationType,
    required this.tokenID,
    this.sequenceNumber,
    this.skipBytes,
    required this.exchangeSegment,
    required this.exchangeInstrumentId,
    required this.exchangeTimestamp,
    required this.bidCount,
    required this.bid,
    required this.askCount,
    required this.ask,
    required this.lut,
    required this.ltp,
    required this.ltq,
    required this.totalBuyQuantity,
    required this.totalSellQuantity,
    required this.totalTradedQuantity,
    required this.averageTradedPrice,
    required this.lastTradedTime,
    required this.percentChange,
    required this.open,
    required this.high,
    required this.low,
    required this.close,
    required this.totalValueTraded,
    required this.bbTotalBuy,
    required this.bbTotalSell,
    required this.bookType,
    required this.marketType,
  });

  // Called AFTER caller has consumed the 2-byte messageCode.
  // Mirrors Python MarketDepthEvent.deserialize(reader, count).
  static MarketDepthData deserialize(BinaryReader r) {
    final messageVersion = r.readUint16();
    final applicationType = r.readUint16();
    final tokenID = r.readUint64();

    int? sequenceNumber;
    int? skipBytes;
    if (messageVersion >= _kVersionWithSeqNum) {
      sequenceNumber = r.readUint64();
      skipBytes = r.readInt32();
    }

    final exchangeSegment = r.readInt16();
    final exchangeInstrumentId = r.readInt32();
    final exchangeTimestamp = r.readUint64();

    final bidCount = r.readInt32();
    final bidList = <MarketDepthRow>[];
    for (int i = 0; i < bidCount; i++) {
      bidList.add(MarketDepthRow.deserialize(r));
    }

    final askCount = r.readInt32();
    final askList = <MarketDepthRow>[];
    for (int i = 0; i < askCount; i++) {
      askList.add(MarketDepthRow.deserialize(r));
    }

    // Two extra summary rows (matches Python's md and md1 reads)
    MarketDepthRow.deserialize(r);
    MarketDepthRow.deserialize(r);

    final lut = r.readUint64();
    final ltp = r.readDoubleFromBytes();
    final ltq = r.readInt64FromBytes();
    final totalBuyQuantity = r.readInt64FromBytes();
    final totalSellQuantity = r.readInt64FromBytes();
    final totalTradedQuantity = r.readInt64FromBytes();
    final averageTradedPrice = r.readDoubleFromBytes();
    final lastTradedTime = r.readInt64();
    final percentChange = r.readDoubleFromBytes();
    final open = r.readDoubleFromBytes();
    final high = r.readDoubleFromBytes();
    final low = r.readDoubleFromBytes();
    final close = r.readDoubleFromBytes();
    final totalValueTraded = r.readDoubleFromBytes();
    final bbTotalBuy = r.readInt16();
    final bbTotalSell = r.readInt16();
    final bookType = r.readInt16();
    final marketType = r.readInt16();

    return MarketDepthData(
      messageVersion: messageVersion,
      applicationType: applicationType,
      tokenID: tokenID,
      sequenceNumber: sequenceNumber,
      skipBytes: skipBytes,
      exchangeSegment: exchangeSegment,
      exchangeInstrumentId: exchangeInstrumentId,
      exchangeTimestamp: exchangeTimestamp,
      bidCount: bidCount,
      bid: bidList,
      askCount: askCount,
      ask: askList,
      lut: lut,
      ltp: ltp,
      ltq: ltq,
      totalBuyQuantity: totalBuyQuantity,
      totalSellQuantity: totalSellQuantity,
      totalTradedQuantity: totalTradedQuantity,
      averageTradedPrice: averageTradedPrice,
      lastTradedTime: lastTradedTime,
      percentChange: percentChange,
      open: open,
      high: high,
      low: low,
      close: close,
      totalValueTraded: totalValueTraded,
      bbTotalBuy: bbTotalBuy,
      bbTotalSell: bbTotalSell,
      bookType: bookType,
      marketType: marketType,
    );
  }

  Map<String, dynamic> toMap() => {
        'MARKETDEPTH': {
          'messageVersion': messageVersion,
          'exchangeSegment': exchangeSegment,
          'exchangeInstrumentId': exchangeInstrumentId,
          'bidCount': bidCount,
          'Bid': bid.map((b) => b.toMap()).toList(),
          'askCount': askCount,
          'Ask': ask.map((a) => a.toMap()).toList(),
          'LTP': ltp,
          'ltq': ltq,
          'totalBuyQuantity': totalBuyQuantity,
          'totalSellQuantity': totalSellQuantity,
          'open': open,
          'high': high,
          'low': low,
          'close': close,
          'percentChange': percentChange,
        }
      };
}

/// Open Interest data — message code 1510
class OpenInterestData {
  final int exchangeSegment;
  final int exchangeInstrumentId;
  final int exchangeTimestamp;
  final int marketType;
  final int openInterest;
  final int underlyingExchangeSegment;
  final int underlyingInstrumentID;
  final int isStringExists;
  final String? underlyingIDIndexName;
  final int underlyingTotalOpenInterest;

  const OpenInterestData({
    required this.exchangeSegment,
    required this.exchangeInstrumentId,
    required this.exchangeTimestamp,
    required this.marketType,
    required this.openInterest,
    required this.underlyingExchangeSegment,
    required this.underlyingInstrumentID,
    required this.isStringExists,
    this.underlyingIDIndexName,
    required this.underlyingTotalOpenInterest,
  });

  // Called AFTER caller has consumed the 2-byte messageCode.
  // Mirrors Python OpenInterest.deserialize(reader, count).
  static OpenInterestData deserialize(BinaryReader r) {
    final messageVersion = r.readUint16();
    r.readUint16(); // applicationType
    r.readUint64(); // tokenID

    if (messageVersion >= _kVersionWithSeqNum) {
      r.readUint64(); // sequenceNumber
      r.readInt32();  // SkipBytes
    }

    final exchangeSegment = r.readInt16();
    final exchangeInstrumentId = r.readInt32();
    final exchangeTimestamp = r.readUint64();
    final marketType = r.readInt16();
    final openInterest = r.readInt64FromBytes();
    final underlyingExchangeSegment = r.readInt16();
    final underlyingInstrumentID = r.readUint64();
    final isStringExists = r.readInt8();

    String? underlyingIDIndexName;
    if (isStringExists == 1) {
      final stringLength = r.readInt8();
      if (stringLength > 0) {
        final stringBytes = r.readBytes(stringLength);
        underlyingIDIndexName = utf8.decode(stringBytes).toUpperCase();
      }
    }

    final underlyingTotalOpenInterest = r.readUint64();

    return OpenInterestData(
      exchangeSegment: exchangeSegment,
      exchangeInstrumentId: exchangeInstrumentId,
      exchangeTimestamp: exchangeTimestamp,
      marketType: marketType,
      openInterest: openInterest,
      underlyingExchangeSegment: underlyingExchangeSegment,
      underlyingInstrumentID: underlyingInstrumentID,
      isStringExists: isStringExists,
      underlyingIDIndexName: underlyingIDIndexName,
      underlyingTotalOpenInterest: underlyingTotalOpenInterest,
    );
  }

  Map<String, dynamic> toMap() => {
        'OPENINTEREST': {
          'exchangeSegment': exchangeSegment,
          'exchangeInstrumentId': exchangeInstrumentId,
          'exchangeTimestamp': exchangeTimestamp,
          'marketType': marketType,
          'openInterest': openInterest,
          'underlyingExchangeSegment': underlyingExchangeSegment,
          'underlyingInstrumentID': underlyingInstrumentID,
          'underlyingIDIndexName': underlyingIDIndexName,
          'underlyingTotalOpenInterest': underlyingTotalOpenInterest,
        }
      };
}

/// Instrument Property Change data — message code 1105
class InstrumentPropertyData {
  final int messageCode;
  final int messageVersion;
  final int applicationType;
  final int tokenID;
  final int exchangeSegment;
  final int exchangeInstrumentID;
  final int exchangeTimestamp;
  final Map<int, String> propertyMap;

  const InstrumentPropertyData({
    required this.messageCode,
    required this.messageVersion,
    required this.applicationType,
    required this.tokenID,
    required this.exchangeSegment,
    required this.exchangeInstrumentID,
    required this.exchangeTimestamp,
    required this.propertyMap,
  });

  // Reads messageCode itself (unlike other deserializers).
  // Mirrors Python InstrumentPropertyChange.deserialize(reader, count).
  static InstrumentPropertyData? deserialize(BinaryReader r) {
    try {
      final messageCode = r.readUint16();
      final messageVersion = r.readUint16();
      r.readUint16(); // applicationType (unused in result)
      r.readUint64(); // tokenID (unused in result)

      if (messageVersion == 4) {
        r.readUint64(); // SequenceNumber
        r.readInt32();  // skip
      } else {
        r.readInt32(); // skip (always 4 bytes)
      }

      final exchangeSegment = r.readUint16();
      final exchangeInstrumentID = r.readInt32();
      final exchangeTimestamp = r.readUint64();
      final instrumentKeyMapCount = r.readInt32();

      final Map<int, String> propertyMap = {};
      for (int i = 0; i < instrumentKeyMapCount; i++) {
        final propertyName = r.readUint16();
        r.readBytes(1); // reserved byte
        final stringLength = r.readInt8();
        if (stringLength < 0) break;
        final stringBytes = r.readBytes(stringLength);
        propertyMap[propertyName] = utf8.decode(stringBytes).toUpperCase();
      }

      return InstrumentPropertyData(
        messageCode: messageCode,
        messageVersion: messageVersion,
        applicationType: 0,
        tokenID: 0,
        exchangeSegment: exchangeSegment,
        exchangeInstrumentID: exchangeInstrumentID,
        exchangeTimestamp: exchangeTimestamp,
        propertyMap: propertyMap,
      );
    } catch (_) {
      return null;
    }
  }
}
