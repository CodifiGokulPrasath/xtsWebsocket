// Models for XTS Interactive (Trading) socket events.
// Field names follow the XTS API v2 response format.

class OrderUpdate {
  final Map<String, dynamic> raw;

  OrderUpdate(this.raw);

  String get appOrderID => '${raw['AppOrderID'] ?? raw['appOrderID'] ?? ''}';
  String get orderStatus => raw['OrderStatus'] ?? raw['orderStatus'] ?? '';
  String get orderSide => raw['OrderSide'] ?? raw['orderSide'] ?? '';
  String get orderType => raw['OrderType'] ?? raw['orderType'] ?? '';
  String get productType => raw['ProductType'] ?? raw['productType'] ?? '';
  int get exchangeSegment =>
      raw['ExchangeSegment'] ?? raw['exchangeSegment'] ?? 0;
  int get exchangeInstrumentID =>
      raw['ExchangeInstrumentID'] ?? raw['exchangeInstrumentID'] ?? 0;
  double get orderPrice =>
      (raw['OrderPrice'] ?? raw['orderPrice'] ?? 0).toDouble();
  int get orderQuantity =>
      raw['OrderQuantity'] ?? raw['orderQuantity'] ?? 0;
  int get leavesQuantity =>
      raw['LeavesQuantity'] ?? raw['leavesQuantity'] ?? 0;
  int get cumulativeQuantity =>
      raw['CumulativeQuantity'] ?? raw['cumulativeQuantity'] ?? 0;
  String get orderUniqueIdentifier =>
      raw['OrderUniqueIdentifier'] ?? raw['orderUniqueIdentifier'] ?? '';
  String get cancelRejectReason =>
      raw['CancelRejectReason'] ?? raw['cancelRejectReason'] ?? '';
  String get exchangeOrderID =>
      raw['ExchangeOrderID'] ?? raw['exchangeOrderID'] ?? '';
  String get lastUpdateTime =>
      raw['LastUpdateTime'] ?? raw['lastUpdateTime'] ?? '';

  bool get isFilled => orderStatus.toLowerCase().contains('filled');
  bool get isRejected => orderStatus.toLowerCase().contains('reject');
  bool get isCancelled => orderStatus.toLowerCase().contains('cancel');

  @override
  String toString() =>
      'Order[$appOrderID] $orderSide $orderQuantity @ $orderPrice — $orderStatus';
}

class TradeUpdate {
  final Map<String, dynamic> raw;

  TradeUpdate(this.raw);

  String get tradeID => '${raw['TradeID'] ?? raw['tradeID'] ?? ''}';
  String get appOrderID => '${raw['AppOrderID'] ?? raw['appOrderID'] ?? ''}';
  int get exchangeSegment =>
      raw['ExchangeSegment'] ?? raw['exchangeSegment'] ?? 0;
  int get exchangeInstrumentID =>
      raw['ExchangeInstrumentID'] ?? raw['exchangeInstrumentID'] ?? 0;
  double get tradePrice =>
      (raw['TradedPrice'] ?? raw['tradedPrice'] ?? raw['TradePrice'] ?? 0)
          .toDouble();
  int get tradedQuantity =>
      raw['TradedQuantity'] ?? raw['tradedQuantity'] ?? 0;
  String get orderSide => raw['OrderSide'] ?? raw['orderSide'] ?? '';
  String get productType => raw['ProductType'] ?? raw['productType'] ?? '';

  @override
  String toString() =>
      'Trade[$tradeID] $orderSide $tradedQuantity @ $tradePrice';
}

class PositionUpdate {
  final Map<String, dynamic> raw;

  PositionUpdate(this.raw);

  int get exchangeSegment =>
      raw['ExchangeSegment'] ?? raw['exchangeSegment'] ?? 0;
  int get exchangeInstrumentID =>
      raw['ExchangeInstrumentID'] ?? raw['exchangeInstrumentID'] ?? 0;
  String get productType => raw['ProductType'] ?? raw['productType'] ?? '';
  int get netQuantity => raw['Quantity'] ?? raw['quantity'] ?? 0;
  double get buyAveragePrice =>
      (raw['BuyAveragePrice'] ?? raw['buyAveragePrice'] ?? 0).toDouble();
  double get sellAveragePrice =>
      (raw['SellAveragePrice'] ?? raw['sellAveragePrice'] ?? 0).toDouble();
  double get mtmPl => (raw['MTMProfit'] ?? raw['mtmProfit'] ?? raw['MTMPL'] ?? 0).toDouble();
  double get realizedProfit =>
      (raw['RealizedProfit'] ?? raw['realizedProfit'] ?? 0).toDouble();
  double get ltp =>
      (raw['LastTradedPrice'] ?? raw['lastTradedPrice'] ?? raw['LTP'] ?? 0)
          .toDouble();

  @override
  String toString() =>
      'Position[seg=$exchangeSegment id=$exchangeInstrumentID] qty=$netQuantity mtm=$mtmPl';
}

class MarketStatusEvent {
  final Map<String, dynamic> raw;

  MarketStatusEvent(this.raw);

  int get exchangeSegment =>
      raw['ExchangeSegment'] ?? raw['exchangeSegment'] ?? 0;
  String get status => raw['Status'] ?? raw['status'] ?? '';
  String get message => raw['Message'] ?? raw['message'] ?? '';

  @override
  String toString() => 'MarketStatus[seg=$exchangeSegment] $status';
}
