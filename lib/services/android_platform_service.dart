import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

abstract class AndroidPlatformService {
  Future<void> updateHomeWidget({
    required String periodLabel,
    required String balanceText,
    required String incomeText,
    required String expenseText,
    required bool isPrivacyMode,
  });

  Future<String?> consumeLaunchAction();

  void setQuickActionListener(void Function(String action)? listener);

  Future<String?> pickAutoBackupFolder();

  Future<bool> writeFileToBackupFolder({
    required String treeUri,
    required String fileName,
    required String content,
  });
}

class MethodChannelAndroidPlatformService implements AndroidPlatformService {
  static const String channelName = 'com.yarkintas.harcama_takibi/android_platform';
  static const MethodChannel _channel = MethodChannel(channelName);

  void Function(String action)? _quickActionListener;

  MethodChannelAndroidPlatformService() {
    _channel.setMethodCallHandler(_handleIncomingCall);
  }

  bool get _isAndroid => !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  Future<dynamic> _handleIncomingCall(MethodCall call) async {
    if (call.method == 'onQuickAction') {
      final arg = call.arguments;
      if (arg is String && arg.isNotEmpty) {
        _quickActionListener?.call(arg);
      }
    }
    return null;
  }

  @override
  Future<void> updateHomeWidget({
    required String periodLabel,
    required String balanceText,
    required String incomeText,
    required String expenseText,
    required bool isPrivacyMode,
  }) async {
    if (!_isAndroid) return;
    try {
      await _channel.invokeMethod<void>('updateHomeWidget', {
        'periodLabel': periodLabel,
        'balanceText': balanceText,
        'incomeText': incomeText,
        'expenseText': expenseText,
        'isPrivacyMode': isPrivacyMode,
        'updatedAt': DateTime.now().toIso8601String(),
      });
    } on MissingPluginException {
      // Safe no-op in tests or unsupported runners.
    } on PlatformException {
      // Ignore transient widget update failures.
    }
  }

  @override
  Future<String?> consumeLaunchAction() async {
    if (!_isAndroid) return null;
    try {
      return await _channel.invokeMethod<String>('consumeLaunchAction');
    } on MissingPluginException {
      return null;
    } on PlatformException {
      return null;
    }
  }

  @override
  void setQuickActionListener(void Function(String action)? listener) {
    _quickActionListener = listener;
  }

  @override
  Future<String?> pickAutoBackupFolder() async {
    if (!_isAndroid) return null;
    try {
      return await _channel.invokeMethod<String>('pickAutoBackupFolder');
    } on MissingPluginException {
      return null;
    } on PlatformException {
      return null;
    }
  }

  @override
  Future<bool> writeFileToBackupFolder({
    required String treeUri,
    required String fileName,
    required String content,
  }) async {
    if (!_isAndroid) return false;
    try {
      final result = await _channel.invokeMethod<bool>(
        'writeFileToBackupFolder',
        {
          'treeUri': treeUri,
          'fileName': fileName,
          'content': content,
        },
      );
      return result ?? false;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }
}

class NoopAndroidPlatformService implements AndroidPlatformService {
  const NoopAndroidPlatformService();

  @override
  Future<void> updateHomeWidget({
    required String periodLabel,
    required String balanceText,
    required String incomeText,
    required String expenseText,
    required bool isPrivacyMode,
  }) async {}

  @override
  Future<String?> consumeLaunchAction() async => null;

  @override
  void setQuickActionListener(void Function(String action)? listener) {}

  @override
  Future<String?> pickAutoBackupFolder() async => null;

  @override
  Future<bool> writeFileToBackupFolder({
    required String treeUri,
    required String fileName,
    required String content,
  }) async =>
      false;
}
