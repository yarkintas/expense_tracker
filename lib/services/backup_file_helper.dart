import 'dart:convert';
import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

abstract final class BackupFileHelper {
  static Future<String> shareTextAsFile({
    required String content,
    required String fileName,
    required String mimeType,
    required String subject,
  }) async {
    final directory = await getTemporaryDirectory();
    final filePath = p.join(directory.path, fileName);
    final file = File(filePath);
    await file.writeAsString(content, encoding: utf8, flush: true);

    await SharePlus.instance.share(
      ShareParams(
        files: [XFile(filePath, mimeType: mimeType, name: fileName)],
        subject: subject,
      ),
    );
    return filePath;
  }

  static Future<Uri?> saveTextToDevice({
    required String content,
    required String fileName,
    required String mimeType,
  }) async {
    return FilePicker.saveFile(
      fileName: fileName,
      bytes: utf8.encode(content),
      mimeType: mimeType,
    );
  }

  static Future<String?> pickBackupJson() async {
    final picked = await FilePicker.pickFile(
      dialogTitle: 'Yedek JSON Dosyası Seç',
      type: FileType.custom,
      allowedExtensions: const ['json'],
    );
    if (picked == null) return null;
    final bytes = await picked.readAsBytes();
    return utf8.decode(bytes);
  }
}
