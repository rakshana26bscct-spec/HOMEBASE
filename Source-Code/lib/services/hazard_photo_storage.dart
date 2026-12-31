import 'dart:typed_data';

import 'package:image_picker/image_picker.dart';

import 'hazard_photo_storage_stub.dart'
    if (dart.library.io) 'hazard_photo_storage_io.dart' as platform;

abstract final class HazardPhotoStorage {
  static bool get isSupported => platform.isSupported;

  static Future<String> save(XFile photo) => platform.save(photo);

  static Future<Uint8List> read(String path) => platform.read(path);

  static Future<void> delete(String path) => platform.delete(path);
}
