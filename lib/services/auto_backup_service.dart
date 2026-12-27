import 'dart:convert';
import 'dart:io';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import '../utils/formatters.dart';
import 'android_platform_service.dart';

abstract class AutoBackupService {
  Future<DateTime?> writeBackup({
    required String jsonContent,
    String? externalFolderUri,
    DateTime? now,
  });

  Future<String?> readLatestBackup();
}

class FileAutoBackupService implements AutoBackupService {
  static const String _dirName = 'auto_backups';
  static const String _latestFileName = 'latest_auto_backup.json';
  static const String _externalFileName = 'harcama_takibi_otomatik_yedek.json';
  static const String _dailyPrefix = 'auto_backup_';
  static const int _keepDailyCount = 7;

  final AndroidPlatformService _platformService;

  FileAutoBackupService({
    required AndroidPlatformService platformService,
  }) : _platformService = platformService;

  Future<Directory> _ensureBackupDir() async {
    final docs = await getApplicationDocumentsDirectory();
    final dir = Directory(p.join(docs.path, _dirName));
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    return dir;
  }

  @override
  Future<DateTime?> writeBackup({
    required String jsonContent,
    String? externalFolderUri,
    DateTime? now,
  }) async {
    final timestamp = now ?? DateTime.now();
    try {
      final dir = await _ensureBackupDir();
      final latestFile = File(p.join(dir.path, _latestFileName));
      await latestFile.writeAsString(jsonContent, encoding: utf8, flush: true);

      final dailyName = '$_dailyPrefix${Formatters.dayKey(timestamp)}.json';
      final dailyFile = File(p.join(dir.path, dailyName));
      await dailyFile.writeAsString(jsonContent, encoding: utf8, flush: true);

      await _pruneOldDailySnapshots(dir);
    } on Object {
      // If internal storage write fails unexpectedly, still try external mirror.
      if (externalFolderUri == null || externalFolderUri.isEmpty) {
        return null;
      }
    }

    if (externalFolderUri != null && externalFolderUri.isNotEmpty) {
      await _platformService.writeFileToBackupFolder(
        treeUri: externalFolderUri,
        fileName: _externalFileName,
        content: jsonContent,
      );
    }

    return timestamp;
  }

  Future<void> _pruneOldDailySnapshots(Directory dir) async {
    final entries = await dir.list().toList();
    final dailyFiles = entries.whereType<File>().where((file) {
      final base = p.basename(file.path);
      return base.startsWith(_dailyPrefix) && base.endsWith('.json');
    }).toList()
      ..sort((a, b) => p.basename(b.path).compareTo(p.basename(a.path)));

    for (var i = _keepDailyCount; i < dailyFiles.length; i++) {
      try {
        await dailyFiles[i].delete();
      } on FileSystemException {
        // Ignore deletion race.
      }
    }
  }

  @override
  Future<String?> readLatestBackup() async {
    try {
      final dir = await _ensureBackupDir();
      final latestFile = File(p.join(dir.path, _latestFileName));
      if (!await latestFile.exists()) return null;
      return await latestFile.readAsString(encoding: utf8);
    } on Object {
      return null;
    }
  }
}

class NoopAutoBackupService implements AutoBackupService {
  const NoopAutoBackupService();

  @override
  Future<DateTime?> writeBackup({
    required String jsonContent,
    String? externalFolderUri,
    DateTime? now,
  }) async =>
      null;

  @override
  Future<String?> readLatestBackup() async => null;
}
