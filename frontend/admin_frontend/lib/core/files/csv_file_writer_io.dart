import 'dart:io';
import 'dart:typed_data';

Future<void> writeCsvBytes(String path, Uint8List bytes) async {
  if (Platform.isWindows || Platform.isLinux || Platform.isMacOS) {
    await File(path).writeAsBytes(bytes, flush: true);
  }
}
