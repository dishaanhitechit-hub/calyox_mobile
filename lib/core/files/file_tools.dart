import 'dart:io';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:open_filex/open_filex.dart';
import 'package:path_provider/path_provider.dart';

typedef PickedFile = ({String path, String name});

/// Tests replace this, because the real one needs a phone.
final fileToolsProvider = Provider<FileTools>((ref) => const FileTools());

/// The camera, the files on the phone, and other apps that can show a file.
class FileTools {
  const FileTools();

  /// Null when the person changes their mind.
  Future<PickedFile?> takePhoto() async {
    // Smaller than the camera's own size, but text on a bill stays readable.
    final photo = await ImagePicker().pickImage(
      source: ImageSource.camera,
      maxWidth: 2560,
      maxHeight: 2560,
      imageQuality: 85,
      requestFullMetadata: false,
    );
    if (photo == null) return null;
    final now = DateTime.now();
    String two(int number) => '$number'.padLeft(2, '0');
    final name =
        'Photo ${now.year}-${two(now.month)}-${two(now.day)} '
        '${two(now.hour)}.${two(now.minute)}.${two(now.second)}.jpg';
    return (path: photo.path, name: name);
  }

  Future<PickedFile?> chooseFile() async {
    final file = await FilePicker.pickFile();
    if (file == null) return null;
    // Some sources, such as cloud storage, give no path.
    final path = file.path ?? await _keep(await file.readAsBytes(), file.name);
    return (path: path, name: file.name);
  }

  /// Opens the file in another app. False if no app can.
  Future<bool> open(Uint8List bytes, String name) async {
    final result = await OpenFilex.open(await _keep(bytes, name));
    return result.type == ResultType.done;
  }

  /// Asks where to save the file. False when the person changes their mind.
  Future<bool> save(Uint8List bytes, String name) async =>
      await FilePicker.saveFile(fileName: name, bytes: bytes) != null;

  /// Removes the copies made for opening. Called at sign-out.
  Future<void> clear() async {
    try {
      final folder = await _folder();
      if (folder.existsSync()) await folder.delete(recursive: true);
    } on Object {
      return; // The phone empties this folder by itself too.
    }
  }

  static Future<Directory> _folder() async =>
      Directory('${(await getTemporaryDirectory()).path}/documents');

  static Future<String> _keep(Uint8List bytes, String name) async {
    final folder = await _folder();
    await folder.create(recursive: true);
    // The name comes from another person, so it must not choose the folder.
    final safe = name.replaceAll(RegExp(r'[/\\]'), '_');
    final own = await folder.createTemp();
    final file = File('${own.path}/$safe');
    await file.writeAsBytes(bytes, flush: true);
    return file.path;
  }
}
