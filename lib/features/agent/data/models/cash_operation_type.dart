/// Type d'opération de caisse agent.
enum CashOperationType {
  /// L'agent crédite le wallet du client contre du cash.
  cashIn,

  /// L'agent débite le wallet du client et lui remet le cash.
  cashOut;

  /// Préfixe des clés de traduction : `cash_in.*` / `cash_out.*`.
  String get i18nPrefix => switch (this) {
        CashOperationType.cashIn => 'cash_in',
        CashOperationType.cashOut => 'cash_out',
      };
}
