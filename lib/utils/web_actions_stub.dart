import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'picked_image.dart';

Map<String, String>? _diskCache;

File _storageFile() => File(
  '${Directory.systemTemp.path}${Platform.pathSeparator}sahlu_kontrakan_storage.json',
);

bool get _isFlutterTest => Platform.environment.containsKey('FLUTTER_TEST');

Map<String, String> _ensureLoaded() {
  if (_diskCache != null) return _diskCache!;
  _diskCache = {};
  if (_isFlutterTest) return _diskCache!;
  try {
    final file = _storageFile();
    if (file.existsSync()) {
      final raw = jsonDecode(file.readAsStringSync());
      if (raw is Map) {
        raw.forEach((k, v) {
          if (k is String && v is String) _diskCache![k] = v;
        });
      }
    }
  } catch (_) {}
  return _diskCache!;
}

void _flushStorage() {
  if (_isFlutterTest) return;
  try {
    final file = _storageFile();
    file.writeAsStringSync(jsonEncode(_ensureLoaded()), flush: true);
  } catch (_) {}
}

/// Saves PDF bytes to the system temporary directory on non-web platforms.
Future<String?> downloadPdfBytes(Uint8List bytes, String fileName) async {
  final file = File('${Directory.systemTemp.path}${Platform.pathSeparator}$fileName');
  file.writeAsBytesSync(bytes, flush: true);
  return file.path;
}

/// Returns false on non-web platforms when no external browser launcher plugin is enabled.
Future<bool> openExternalUrl(String url) async {
  return false;
}

/// Opens a native image picker on Windows desktop using PowerShell OpenFileDialog.
Future<PickedImage?> pickImageBytes() async {
  if (!Platform.isWindows) return null;
  try {
    final result = await Process.run('powershell', [
      '-NoProfile',
      '-STA',
      '-Command',
      r'''
Add-Type -AssemblyName System.Windows.Forms
$dlg = New-Object System.Windows.Forms.OpenFileDialog
$dlg.Title = "Pilih Foto Unit Kontrakan"
$dlg.Filter = "Image Files (*.jpg;*.jpeg;*.png;*.webp)|*.jpg;*.jpeg;*.png;*.webp"
if ($dlg.ShowDialog() -eq [System.Windows.Forms.DialogResult]::OK) {
  Write-Output $dlg.FileName
}
''',
    ]);
    if (result.exitCode != 0) return null;
    final path = (result.stdout as String).trim();
    if (path.isEmpty) return null;
    final file = File(path);
    if (!file.existsSync()) return null;
    final bytes = await file.readAsBytes();
    final name = path.split(Platform.pathSeparator).last;
    final lower = name.toLowerCase();
    final mime = lower.endsWith('.png')
        ? 'image/png'
        : lower.endsWith('.webp')
        ? 'image/webp'
        : 'image/jpeg';
    return PickedImage(bytes: bytes, name: name, mimeType: mime);
  } catch (_) {
    return null;
  }
}

String? readStorage(String key) => _ensureLoaded()[key];

void writeStorage(String key, String value) {
  _ensureLoaded()[key] = value;
  _flushStorage();
}

void removeStorage(String key) {
  _ensureLoaded().remove(key);
  _flushStorage();
}

String? readSessionStorage(String key) => readStorage(key);

void writeSessionStorage(String key, String value) => writeStorage(key, value);

void removeSessionStorage(String key) => removeStorage(key);
