import 'dart:async';
import 'dart:js_interop';
import 'dart:typed_data';
import 'package:web/web.dart' as web;
import 'picked_image.dart';

/// Triggers a browser file download for the generated PDF bytes.
Future<String?> downloadPdfBytes(Uint8List bytes, String fileName) async {
  final blobParts = <JSAny>[bytes.toJS].toJS;
  final blob = web.Blob(
    blobParts,
    web.BlobPropertyBag(type: 'application/pdf'),
  );
  final url = web.URL.createObjectURL(blob);
  final anchor = web.HTMLAnchorElement()
    ..href = url
    ..download = fileName
    ..style.display = 'none';

  web.document.body?.appendChild(anchor);
  anchor.click();
  anchor.remove();
  web.URL.revokeObjectURL(url);
  return fileName;
}

/// Opens an external URL in a new browser tab.
Future<bool> openExternalUrl(String url) async {
  final opened = web.window.open(url, '_blank');
  return opened != null;
}

/// Compresses an image file via an HTML canvas (max 960px, JPEG 0.78)
/// so it fits safely in localStorage and uploads quickly to Supabase Storage.
Future<PickedImage?> _compressImageFile(web.File file) async {
  final objectUrl = web.URL.createObjectURL(file);
  final completer = Completer<PickedImage?>();
  final img = web.HTMLImageElement();

  void finish(PickedImage? result) {
    web.URL.revokeObjectURL(objectUrl);
    if (!completer.isCompleted) completer.complete(result);
  }

  img.addEventListener(
    'load',
    (web.Event _) {
      try {
        const maxDim = 960;
        var width = img.naturalWidth;
        var height = img.naturalHeight;
        if (width <= 0 || height <= 0) {
          finish(null);
          return;
        }
        if (width > maxDim || height > maxDim) {
          if (width >= height) {
            height = (height * maxDim / width).round();
            width = maxDim;
          } else {
            width = (width * maxDim / height).round();
            height = maxDim;
          }
        }
        final canvas = web.HTMLCanvasElement()
          ..width = width
          ..height = height;
        final ctx =
            canvas.getContext('2d') as web.CanvasRenderingContext2D?;
        if (ctx == null) {
          finish(null);
          return;
        }
        ctx.drawImage(img, 0, 0, width.toDouble(), height.toDouble());
        final dataUrl = canvas.toDataURL('image/jpeg', 0.78.toJS);
        final commaIdx = dataUrl.indexOf(',');
        if (commaIdx == -1) {
          finish(null);
          return;
        }
        final b64 = dataUrl.substring(commaIdx + 1);
        final rawBytes = _decodeBase64(b64);
        final baseName = file.name.replaceAll(RegExp(r'\.[^.]+$'), '');
        finish(
          PickedImage(
            bytes: rawBytes,
            name: '$baseName.jpg',
            mimeType: 'image/jpeg',
          ),
        );
      } catch (_) {
        finish(null);
      }
    }.toJS,
  );

  img.addEventListener(
    'error',
    ((web.Event _) => finish(null)).toJS,
  );

  img.src = objectUrl;
  return completer.future;
}

Uint8List _decodeBase64(String b64) {
  final binaryStr = web.window.atob(b64);
  final bytes = Uint8List(binaryStr.length);
  for (var i = 0; i < binaryStr.length; i++) {
    bytes[i] = binaryStr.codeUnitAt(i);
  }
  return bytes;
}

/// Opens the native browser file picker and reads the selected image bytes
/// (automatically resized/compressed for fast upload & safe localStorage persistence).
Future<PickedImage?> pickImageBytes() async {
  final completer = Completer<PickedImage?>();
  final input = web.HTMLInputElement()
    ..type = 'file'
    ..accept = 'image/*'
    ..style.display = 'none';

  void cleanup() {
    input.remove();
  }

  Future<void> handleFileChange() async {
    final files = input.files;
    if (files == null || files.length == 0) {
      cleanup();
      if (!completer.isCompleted) completer.complete(null);
      return;
    }
    final file = files.item(0);
    if (file == null) {
      cleanup();
      if (!completer.isCompleted) completer.complete(null);
      return;
    }

    // Try canvas compression first for smaller payload
    final compressed = await _compressImageFile(file);
    if (compressed != null) {
      cleanup();
      if (!completer.isCompleted) completer.complete(compressed);
      return;
    }

    // Fallback: raw bytes via FileReader
    final reader = web.FileReader();
    reader.addEventListener(
      'load',
      (web.Event _) {
        cleanup();
        try {
          final result = reader.result;
          if (result != null && result.isA<JSArrayBuffer>()) {
            final buffer = (result as JSArrayBuffer).toDart;
            final bytes = Uint8List.view(buffer);
            final mime = file.type.isNotEmpty ? file.type : 'image/jpeg';
            if (!completer.isCompleted) {
              completer.complete(
                PickedImage(bytes: bytes, name: file.name, mimeType: mime),
              );
            }
            return;
          }
        } catch (_) {}
        if (!completer.isCompleted) completer.complete(null);
      }.toJS,
    );
    reader.addEventListener(
      'error',
      (web.Event _) {
        cleanup();
        if (!completer.isCompleted) completer.complete(null);
      }.toJS,
    );
    reader.readAsArrayBuffer(file);
  }

  input.addEventListener(
    'change',
    (web.Event _) {
      handleFileChange();
    }.toJS,
  );

  input.addEventListener(
    'cancel',
    (web.Event _) {
      cleanup();
      if (!completer.isCompleted) completer.complete(null);
    }.toJS,
  );

  web.document.body?.appendChild(input);
  input.click();
  return completer.future;
}

String? readStorage(String key) {
  try {
    return web.window.localStorage.getItem(key);
  } catch (_) {
    return null;
  }
}

void writeStorage(String key, String value) {
  try {
    web.window.localStorage.setItem(key, value);
  } catch (_) {}
}

void removeStorage(String key) {
  try {
    web.window.localStorage.removeItem(key);
  } catch (_) {}
}

String? readSessionStorage(String key) {
  try {
    return web.window.sessionStorage.getItem(key);
  } catch (_) {
    return null;
  }
}

void writeSessionStorage(String key, String value) {
  try {
    web.window.sessionStorage.setItem(key, value);
  } catch (_) {}
}

void removeSessionStorage(String key) {
  try {
    web.window.sessionStorage.removeItem(key);
  } catch (_) {}
}
