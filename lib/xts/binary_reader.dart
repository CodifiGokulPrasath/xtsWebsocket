import 'dart:typed_data';

/// Reads primitive types from a byte array in little-endian order,
/// mirroring Python's binary_reader library used by the XTS server.
class BinaryReader {
  final ByteData _data;
  int _offset = 0;

  BinaryReader(Uint8List bytes) : _data = ByteData.sublistView(bytes);

  int get offset => _offset;
  int get remaining => _data.lengthInBytes - _offset;

  int readInt8() {
    final v = _data.getInt8(_offset);
    _offset += 1;
    return v;
  }

  int readUint8() {
    final v = _data.getUint8(_offset);
    _offset += 1;
    return v;
  }

  int readInt16() {
    final v = _data.getInt16(_offset, Endian.little);
    _offset += 2;
    return v;
  }

  int readUint16() {
    final v = _data.getUint16(_offset, Endian.little);
    _offset += 2;
    return v;
  }

  int readInt32() {
    final v = _data.getInt32(_offset, Endian.little);
    _offset += 4;
    return v;
  }

  int readUint32() {
    final v = _data.getUint32(_offset, Endian.little);
    _offset += 4;
    return v;
  }

  int readInt64() {
    final v = _data.getInt64(_offset, Endian.little);
    _offset += 8;
    return v;
  }

  int readUint64() {
    final v = _data.getUint64(_offset, Endian.little);
    _offset += 8;
    return v;
  }

  double readDouble() {
    final v = _data.getFloat64(_offset, Endian.little);
    _offset += 8;
    return v;
  }

  // struct.unpack('q', bytes) equivalent
  int readInt64FromBytes() {
    final bd = ByteData.sublistView(readBytes(8));
    return bd.getInt64(0, Endian.little);
  }

  // struct.unpack('d', bytes) equivalent
  double readDoubleFromBytes() {
    final bd = ByteData.sublistView(readBytes(8));
    return bd.getFloat64(0, Endian.little);
  }

  Uint8List readBytes(int count) {
    final start = _offset;
    _offset += count;
    return Uint8List.view(_data.buffer, _data.offsetInBytes + start, count);
  }
}
