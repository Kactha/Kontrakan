import 'dart:convert';
import 'dart:typed_data';

class PickedImage {
  final Uint8List bytes;
  final String name;
  final String mimeType;

  const PickedImage({
    required this.bytes,
    required this.name,
    required this.mimeType,
  });

  String toDataUrl() => 'data:$mimeType;base64,${base64Encode(bytes)}';
}
