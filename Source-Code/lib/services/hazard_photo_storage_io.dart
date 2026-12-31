import 'dart:io';
import 'dart:typed_data';

import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';

const isSupported = true;

Future<String> save(XFile photo) async {
  final supportDirectory = await getApplicationSupportDirectory();
  final photoDirectory = Directory(
    '${supportDirectory.path}${Platform.pathSeparator}hazard_photos',
  );
  await photoDirectory.create(recursive: true);

  final extension = photo.name.split('.').last.toLowerCase();
  final safeExtension =
      const {'jpg', 'jpeg', 'png', 'webp'}.contains(extension)
          ? extension
          : 'img';
  final fileName = '${DateTime.now().microsecondsSinceEpoch}.$safeExtension';
  final destination = File(
    '${photoDirectory.path}${Platform.pathSeparator}$fileName',
  );
  await destination.writeAsBytes(await photo.readAsBytes(), flush: true);
  return destination.path;
}

Future<Uint8List> read(String path) => File(path).readAsBytes();

Future<void> delete(String path) async {
  final file = File(path);
  if (await file.exists()) await file.delete();
}
