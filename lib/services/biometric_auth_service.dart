import 'package:flutter/services.dart';
import 'package:local_auth/local_auth.dart';

abstract class BiometricAuthService {
  Future<bool> isAvailable();

  Future<bool> authenticate({required String reason});
}

class LocalBiometricAuthService implements BiometricAuthService {
  final LocalAuthentication _auth;

  LocalBiometricAuthService({LocalAuthentication? auth})
      : _auth = auth ?? LocalAuthentication();

  @override
  Future<bool> isAvailable() async {
    try {
      final canCheck = await _auth.canCheckBiometrics;
      final supported = await _auth.isDeviceSupported();
      return canCheck || supported;
    } on LocalAuthException {
      return false;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }

  @override
  Future<bool> authenticate({required String reason}) async {
    try {
      return await _auth.authenticate(
        localizedReason: reason,
        biometricOnly: false,
        persistAcrossBackgrounding: true,
      );
    } on LocalAuthException {
      return false;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }
}

class NoopBiometricAuthService implements BiometricAuthService {
  final bool allow;

  const NoopBiometricAuthService({this.allow = true});

  @override
  Future<bool> isAvailable() async => allow;

  @override
  Future<bool> authenticate({required String reason}) async => allow;
}
