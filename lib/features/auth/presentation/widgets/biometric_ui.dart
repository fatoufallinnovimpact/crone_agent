import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../../../core/biometric/biometric_service.dart';

/// Libellés & icônes biométriques (clés de traduction, pas de texte en dur).
extension BiometricTypeUi on BiometricType? {
  bool get _isIos => defaultTargetPlatform == TargetPlatform.iOS;

  IconData get icon => switch (this) {
        BiometricType.face => Icons.face_unlock_outlined,
        BiometricType.iris => Icons.remove_red_eye_outlined,
        BiometricType.fingerprint => Icons.fingerprint,
        // Si l'appareil utilise un code PIN / mot de passe système ou autre
        _ => Icons.pin_outlined,
      };

  /// Nom affiché : Face ID / Touch ID / empreinte / reconnaissance faciale.
  String get nameKey => switch (this) {
        BiometricType.face =>
          _isIos ? 'biometric.face_id' : 'biometric.face_recognition',
        BiometricType.fingerprint =>
          _isIos ? 'biometric.touch_id' : 'biometric.fingerprint',
        BiometricType.iris => 'biometric.iris',
        _ => 'biometric.generic',
      };

  String get loginReasonKey => this == BiometricType.face
      ? 'biometric.reason_login_face'
      : 'biometric.reason_login_finger';
}
