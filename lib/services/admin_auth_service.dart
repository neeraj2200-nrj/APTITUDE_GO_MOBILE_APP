/// Service to handle validation of the admin secret key.
/// Keeps authentication logic modular and isolated.
class AdminAuthService {
  /// TO CHANGE THE SECRET ADMIN KEY:
  /// Update the string value below. In production apps, this should ideally
  /// be retrieved from secure environment variables or a remote configuration service.
  static const String secretAdminKey = 'AdminSecret123';

  /// Validates the entered admin access key.
  /// Returns [true] if the key is valid.
  /// 
  /// FOR FUTURE BACKEND / FIREBASE INTEGRATION:
  /// Replace this local validation logic with a call to your backend or Firebase:
  ///
  /// ```dart
  /// Future<bool> validateAdminKey(String enteredKey) async {
  ///   // 1. Fetch the secret key from Firebase Remote Config or Firestore:
  ///   //    var remoteKey = FirebaseRemoteConfig.instance.getString('admin_secret_key');
  ///   // 2. Or call a secure Firebase Cloud Function:
  ///   //    HttpsCallable callable = FirebaseFunctions.instance.httpsCallable('verifyAdminKey');
  ///   //    final results = await callable.call({'key': enteredKey});
  ///   //    return results.data['isValid'] == true;
  /// }
  /// ```
  static Future<bool> validateKey(String enteredKey) async {
    // Simulate minor network/processing delay for realism
    await Future.delayed(const Duration(milliseconds: 300));
    return enteredKey == secretAdminKey;
  }
}
