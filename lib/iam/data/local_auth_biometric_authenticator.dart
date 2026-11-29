import 'package:local_auth/local_auth.dart';
import 'package:mdeps_flutter/iam/domain/biometric_authenticator.dart';

class LocalAuthBiometricAuthenticator implements BiometricAuthenticator {
  LocalAuthBiometricAuthenticator({LocalAuthentication? localAuth})
    : _localAuth = localAuth ?? LocalAuthentication();

  final LocalAuthentication _localAuth;

  @override
  Future<bool> authenticate() async {
    if (!await _localAuth.isDeviceSupported()) return false;
    return _localAuth.authenticate(
      localizedReason: 'Authenticate to access your saved Vantage PMO profile.',
      biometricOnly: false,
      persistAcrossBackgrounding: true,
    );
  }
}
