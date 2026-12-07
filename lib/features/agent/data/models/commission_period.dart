/// Période de consultation des commissions.
enum CommissionPeriod {
  today,
  week,
  month;

  String get i18nKey => 'commissions.period_$name';

  /// Bornes [from, to] de la période (utilisées comme query params à l'intégration).
  (DateTime, DateTime) range(DateTime now) {
    final end = DateTime(now.year, now.month, now.day, 23, 59, 59);
    final startOfDay = DateTime(now.year, now.month, now.day);
    return switch (this) {
      CommissionPeriod.today => (startOfDay, end),
      CommissionPeriod.week => (startOfDay.subtract(const Duration(days: 6)), end),
      CommissionPeriod.month => (DateTime(now.year, now.month), end),
    };
  }
}
