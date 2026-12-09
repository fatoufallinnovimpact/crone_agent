import 'package:intl/intl.dart';

import '../config/app_config.dart';

/// Formatage téléphone / montants (aucune logique de format dans les widgets).
class Formatters {
  Formatters._();

  static final NumberFormat _amount =
      NumberFormat.decimalPattern(AppConfig.amountLocale);
  static final DateFormat _apiDate = DateFormat('yyyy-MM-dd');
  static final DateFormat _displayDateTime = DateFormat('dd/MM/yyyy • HH:mm');

  /// 771234567 -> 77 123 45 67
  static String localPhone(String digits) {
    final b = StringBuffer();
    for (var i = 0; i < digits.length; i++) {
      if (i == 2 || i == 5 || i == 7) b.write(' ');
      b.write(digits[i]);
    }
    return b.toString();
  }

  /// Numéro local (9 chiffres) -> +221XXXXXXXXX
  static String fullPhone(String local) {
    var clean = local.replaceAll(RegExp(r'[\s-]'), '');
    if (clean.startsWith('+')) return clean;
    if (clean.startsWith('0')) clean = clean.substring(1);
    return '${AppConfig.dialCode}$clean';
  }

  /// +221XXXXXXXXX / 221XXXXXXXXX -> XXXXXXXXX
  static String toLocalPhone(String raw) {
    var clean = raw.replaceAll(RegExp(r'[\s-]'), '');
    if (clean.startsWith(AppConfig.dialCode)) {
      clean = clean.substring(AppConfig.dialCode.length);
    } else if (clean.startsWith(AppConfig.dialCodeDigits) &&
        clean.length > AppConfig.phoneLength) {
      clean = clean.substring(AppConfig.dialCodeDigits.length);
    } else if (clean.startsWith('+')) {
      clean = clean.substring(1);
    }
    if (clean.length > AppConfig.phoneLength) {
      clean = clean.substring(0, AppConfig.phoneLength);
    }
    return clean;
  }

  static String amount(num value) => _amount.format(value);

  static String amountWithCurrency(num value) =>
      '${amount(value)} ${AppConfig.currency}';

  static String apiDate(DateTime dt) => _apiDate.format(dt);

  /// Normalise une date `dd-MM-yyyy` / `dd/MM/yyyy` / `yyyy-MM-dd` en ISO `yyyy-MM-dd`.
  static String? toIsoDate(String? raw) {
    if (raw == null) return null;
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return null;
    if (RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(trimmed)) return trimmed;
    final match = RegExp(r'^(\d{2})[-/](\d{2})[-/](\d{4})$').firstMatch(trimmed);
    if (match != null) {
      return '${match.group(3)}-${match.group(2)}-${match.group(1)}';
    }
    final parsed = DateTime.tryParse(trimmed);
    return parsed != null ? apiDate(parsed) : null;
  }

  static String displayDate(DateTime dt) =>
      DateFormat('dd/MM/yyyy').format(dt.toLocal());

  static String displayDateTime(DateTime dt) =>
      _displayDateTime.format(dt.toLocal());

  static String initials(String name) {
    final parts =
        name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (parts.isEmpty) return '';
    if (parts.length == 1) {
      final w = parts.first;
      return (w.length >= 2 ? w.substring(0, 2) : w).toUpperCase();
    }
    return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
  }
}
