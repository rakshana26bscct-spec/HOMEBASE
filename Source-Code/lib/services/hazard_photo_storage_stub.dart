import 'dart:typed_data';

import 'package:image_picker/image_picker.dart';

const isSupported = false;

Future<String> save(XFile photo) async {
  throw UnsupportedError(
    'Hazard photo storage is not available on this platform.',
  );
}

Future<Uint8List> read(String path) async {
  throw UnsupportedError(
    'Hazard photo storage is not available on this platform.',
  );
}

Future<void> delete(String path) async {
  throw UnsupportedError(
    'Hazard photo storage is not available on this platform.',
  );
}
