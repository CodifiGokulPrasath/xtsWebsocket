import 'dart:io';

import 'package:flutter/foundation.dart';

import '../xts/binary_reader.dart';
import '../xts/xts_models.dart';

// ─── Feed packet hierarchy ────────────────────────────────────────────────────

sealed class FeedPacket {
  const FeedPacket();
}

final class TouchlineFeedPacket extends FeedPacket {
  final TouchlineData data;
  const TouchlineFeedPacket(this.data);
}

final class MarketDepthFeedPacket extends FeedPacket {
  final MarketDepthData data;
  const MarketDepthFeedPacket(this.data);
}

final class OpenInterestFeedPacket extends FeedPacket {
  final OpenInterestData data;
  const OpenInterestFeedPacket(this.data);
}

// ─── Decryptor ────────────────────────────────────────────────────────────────

class FeedDecryptor {
  FeedDecryptor._();

  static Uint8List? inflateRaw(Uint8List compressed) {
    try {
      return Uint8List.fromList(ZLibDecoder(raw: true).convert(compressed));
    } catch (e) {
      debugPrint('[ERROR] FeedDecryptor.inflateRaw: $e');
      return null;
    }
  }

  static Uint8List? toBytes(dynamic data) {
    if (data is Uint8List) return data;
    if (data is List) {
      try {
        return Uint8List.fromList(data.cast<int>());
      } catch (_) {}
    }
    return null;
  }

  static List<FeedPacket> decryptAndParse(dynamic rawData) {
    final bytes = toBytes(rawData);
    if (bytes == null || bytes.isEmpty) return [];

    debugPrint('[INFO] FeedDecryptor: received ${bytes.length} bytes');

    final packets = <FeedPacket>[];
    int offset = 0;
    final dataLen = bytes.length;

    while (offset < dataLen) {
      try {
        final packetSlice = bytes.sublist(offset, dataLen);
        final br = BinaryReader(packetSlice);

        final isGzipCompressed = br.readInt8();
        offset += 1;

        if (isGzipCompressed == 1) {
          final hdr = BinaryReader(bytes.sublist(offset, dataLen));
          hdr.readUint16();
          hdr.readInt16();
          hdr.readInt32();
          hdr.readInt16();
          hdr.readInt16();
          hdr.readUint16();
          final compressedPacketSize = hdr.readUint16();
          offset += 16;

          if (offset + compressedPacketSize > dataLen) break;

          final compressed = bytes.sublist(offset, offset + compressedPacketSize);
          final next = offset + compressedPacketSize;
          offset = next < dataLen ? next : dataLen;

          final decompressed = inflateRaw(compressed);
          if (decompressed == null) continue;

          debugPrint('[DEBUG] FeedDecryptor: inflated $compressedPacketSize → ${decompressed.length} bytes');

          final r = BinaryReader(decompressed);
          final msgCode = r.readUint16();
          final pkt = _parseMessage(msgCode, r);
          if (pkt != null) packets.add(pkt);
        } else if (isGzipCompressed == 0) {
          final msgCode = br.readUint16();
          br.readInt16();
          br.readInt32();
          br.readInt16();
          br.readInt16();
          final uncompressedPacketSize = br.readUint16();
          br.readUint16();
          offset += 14;

          final pkt = _parseMessage(msgCode, br);
          if (pkt != null) packets.add(pkt);

          final next = offset + uncompressedPacketSize;
          if (next < dataLen) {
            offset = next;
          } else {
            break;
          }
        } else {
          debugPrint('[WARN] FeedDecryptor: unknown flag $isGzipCompressed at offset $offset');
          break;
        }
      } catch (e) {
        debugPrint('[ERROR] FeedDecryptor: error at offset $offset — $e');
        break;
      }
    }

    debugPrint('[INFO] FeedDecryptor: parsed ${packets.length} packet(s)');
    return packets;
  }

  static FeedPacket? _parseMessage(int messageCode, BinaryReader r) {
    try {
      switch (messageCode) {
        case 1501:
          final d = TouchlineData.deserialize(r);
          debugPrint(
            '[1501] TOUCHLINE  instr=${d.exchangeInstrumentId}  seg=${d.exchangeSegment}'
            '  LTP=${d.ltp.toStringAsFixed(4)}  LTQ=${d.ltq}'
            '  O=${d.open.toStringAsFixed(2)}  H=${d.high.toStringAsFixed(2)}'
            '  L=${d.low.toStringAsFixed(2)}  C=${d.close.toStringAsFixed(2)}'
            '  chg=${d.percentChange.toStringAsFixed(2)}%  vol=${d.totalTradedQuantity}'
            '  bid=${d.bid.rowPrice.toStringAsFixed(2)}x${d.bid.size}'
            '  ask=${d.ask.rowPrice.toStringAsFixed(2)}x${d.ask.size}',
          );
          return TouchlineFeedPacket(d);

        case 1502:
          final d = MarketDepthData.deserialize(r);
          debugPrint(
            '[1502] DEPTH  instr=${d.exchangeInstrumentId}'
            '  LTP=${d.ltp.toStringAsFixed(4)}  bids=${d.bidCount}  asks=${d.askCount}'
            '  vol=${d.totalTradedQuantity}',
          );
          for (int i = 0; i < d.bid.length; i++) {
            debugPrint('  bid[$i] ${d.bid[i].rowPrice.toStringAsFixed(2)} x${d.bid[i].size} ord=${d.bid[i].totalOrders}');
          }
          for (int i = 0; i < d.ask.length; i++) {
            debugPrint('  ask[$i] ${d.ask[i].rowPrice.toStringAsFixed(2)} x${d.ask[i].size} ord=${d.ask[i].totalOrders}');
          }
          return MarketDepthFeedPacket(d);

        case 1510:
          final d = OpenInterestData.deserialize(r);
          debugPrint(
            '[1510] OI  instr=${d.exchangeInstrumentId}'
            '  OI=${d.openInterest}  underlying=${d.underlyingIDIndexName ?? '-'}'
            '  totalOI=${d.underlyingTotalOpenInterest}',
          );
          return OpenInterestFeedPacket(d);

        default:
          debugPrint('[DEBUG] FeedDecryptor: unhandled message code $messageCode');
          return null;
      }
    } catch (e, st) {
      debugPrint('[ERROR] FeedDecryptor._parseMessage [code=$messageCode]: $e\n$st');
      return null;
    }
  }
}
