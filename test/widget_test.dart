import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';

import 'package:crone_agent/core/services/push_notification_service.dart';
import 'package:crone_agent/core/utils/formatters.dart';
import 'package:crone_agent/core/utils/jwt_utils.dart';
import 'package:crone_agent/features/agent/data/models/agent_account_model.dart';
import 'package:crone_agent/features/agent/data/models/agent_profile_model.dart';
import 'package:crone_agent/features/agent/data/models/agent_transaction_model.dart';
import 'package:crone_agent/features/agent/data/models/cash_operation_result_model.dart';
import 'package:crone_agent/features/agent/data/models/commission_item_model.dart';
import 'package:crone_agent/features/agent/data/models/notification_item_model.dart';
import 'package:crone_agent/features/agent/data/models/qr_scan_result_model.dart';
import 'package:crone_agent/features/auth/data/models/user_profile_model.dart';

String _fakeJwt(Map<String, dynamic> payload) {
  final header = base64Url.encode(utf8.encode('{"alg":"HS512"}'));
  final body = base64Url.encode(utf8.encode(jsonEncode(payload)));
  return '$header.$body.sig';
}

void main() {
  test('Formatters formate correctement un numéro sénégalais', () {
    expect(Formatters.localPhone('771234567'), '77 123 45 67');
    expect(Formatters.fullPhone('77 123 45 67'), '+221771234567');
    expect(Formatters.toLocalPhone('+221771234567'), '771234567');
  });

  test('Formatters extrait les initiales', () {
    expect(Formatters.initials('Koun Kande'), 'KK');
    expect(Formatters.initials('Crone'), 'CR');
  });

  test('JwtUtils autorise uniquement le rôle AGENT', () {
    expect(JwtUtils.isAgentToken(_fakeJwt({'roles': ['AGENT']})), isTrue);
    expect(JwtUtils.isAgentToken(_fakeJwt({'roles': ['MERCHANT']})), isFalse);
    expect(JwtUtils.isAgentToken(_fakeJwt({'roles': ['CLIENT']})), isFalse);
    expect(JwtUtils.isAgentToken(_fakeJwt({'roles': ['PARTICULIER']})), isFalse);
    expect(JwtUtils.isAgentToken(_fakeJwt({'roles': []})), isFalse);
  });

  test('UserProfileModel parse GET /auth/users/me et le statut KYC', () {
    final user = UserProfileModel.fromEnvelope({
      'success': true,
      'data': {
        'id': 'dfa8b3c8-95e6-489c-9560-4897e2cce5df',
        'phone': '+221******34',
        'email': null,
        'firstName': 'Koun',
        'lastName': 'Kande',
        'dateOfBirth': '01-01-2000',
        'status': 'ACTIVE',
        'kycLevel': 'STANDARD',
        'kycStatus': 'NOT_STARTED',
        'country': 'SN',
      },
    });
    expect(user, isNotNull);
    expect(user!.fullName, 'Koun Kande');
    expect(user.isVerified, isFalse);
  });

  test('AgentProfileModel parse GET /agents/me', () {
    final agent = AgentProfileModel.fromEnvelope({
      'success': true,
      'data': {
        'id': 'd89eb3a6-e6fb-4916-9c2d-a92fd5ca5e7f',
        'agentCode': 'AG993835',
        'commercialName': 'kounkande',
        'city': null,
        'region': null,
        'commissionRateBps': 10000,
        'isActive': true,
      },
    });
    expect(agent, isNotNull);
    expect(agent!.agentCode, 'AG993835');
    expect(agent.commercialName, 'kounkande');
    expect(agent.commissionRateBps, 10000);
    expect(agent.formattedCommissionRate, '100 %');
    expect(agent.isActive, isTrue);
  });

  test('CommissionItemModel parse GET /agents/me/commissions', () {
    final list = CommissionItemModel.listFromEnvelope({
      'success': true,
      'data': [
        {
          'id': '01a159d9-72e9-4b16-b5fc-c8fbbefa3c92',
          'transactionId': 'd1eae22b-1064-4a23-8664-ee6320e653d7',
          'baseAmount': 5000,
          'commissionAmount': 5000,
          'commissionRateBps': 10000,
          'createdAt': '2026-12-07T10:51:18.706836Z',
          'settledAt': null,
        },
      ],
    });
    expect(list.length, 1);
    expect(list.first.baseAmount, 5000);
    expect(list.first.commissionAmount, 5000);
    expect(list.first.isSettled, isFalse);
  });

  test('CashOperationResultModel parse POST /agents/cash-in & cash-out', () {
    final res = CashOperationResultModel.fromEnvelope({
      'success': true,
      'message': 'Cash-in effectué',
      'data': {
        'id': 'd1eae22b-1064-4a23-8664-ee6320e653d7',
        'functionalReference': 'CRN-TXN-20261207-HKS8XFAX',
        'transactionType': 'CASH_IN_AGENT',
        'status': 'COMPLETED',
        'amount': 5000,
        'feeAmount': 5000,
        'totalAmount': 10000,
        'currency': 'XOF',
        'counterpartyName': 'Maimouna Alioune DIAGNE',
        'counterpartyPhone': '+221******43',
      },
    });
    expect(res, isNotNull);
    expect(res!.functionalReference, 'CRN-TXN-20261207-HKS8XFAX');
    expect(res.counterpartyName, 'Maimouna Alioune DIAGNE');
    expect(res.totalAmount, 10000);
    expect(res.message, 'Cash-in effectué');
  });

  test('AgentAccountModel parse GET /accounts/me & /accounts/{id}', () {
    const accountJson = {
      'id': '2a4b5e79-496d-460a-b33d-4e34cf264b81',
      'accountNumber': 'CRN751893605240',
      'accountType': 'WALLET',
      'status': 'ACTIVE',
      'currency': 'XOF',
      'isPrimary': true,
      'balance': 91000,
      'availableBalance': 91000,
      'conditionedBalance': 0,
      'reservedBalance': 0,
    };
    final list = AgentAccountModel.listFromEnvelope({
      'success': true,
      'data': [accountJson],
    });
    expect(list.length, 1);
    expect(list.first.availableBalance, 91000);
    expect(list.first.accountNumber, 'CRN751893605240');

    final detail = AgentAccountModel.fromEnvelope({
      'success': true,
      'data': accountJson,
    });
    expect(detail, isNotNull);
    expect(detail!.availableBalance, 91000);
  });

  test('AgentTransactionModel parse GET /transactions (paginé) & détail', () {
    const txJson = {
      'id': '82d50c19-19a7-430b-9576-5adf2d081e50',
      'functionalReference': 'CRN-TXN-20261207-6K7BN9ER',
      'transactionType': 'CASH_OUT_AGENT',
      'status': 'COMPLETED',
      'amount': 1000,
      'feeAmount': 0,
      'totalAmount': 1000,
      'currency': 'XOF',
      'counterpartyName': 'Maimouna Alioune DIAGNE',
      'counterpartyPhone': '+221******43',
    };
    final list = AgentTransactionModel.listFromEnvelope({
      'success': true,
      'data': {
        'content': [txJson],
      },
    });
    expect(list.length, 1);
    expect(list.first.isCashOut, isTrue);
    expect(list.first.functionalReference, 'CRN-TXN-20261207-6K7BN9ER');

    final detail = AgentTransactionModel.fromEnvelope({
      'success': true,
      'data': txJson,
    });
    expect(detail, isNotNull);
    expect(detail!.counterpartyName, 'Maimouna Alioune DIAGNE');
  });

  test('QrScanResultModel extrait le token CRONE:v1 et parse /qr/scan', () {
    final token = QrScanResultModel.extractTokenFromPayload(
      'CRONE:v1:yv_SO-N3eaCwtJAogvxYC6y_wGUjjSTU:sig123:b64',
    );
    expect(token, 'yv_SO-N3eaCwtJAogvxYC6y_wGUjjSTU');

    final res = QrScanResultModel.fromEnvelope({
      'success': true,
      'data': {
        'token': 'yv_SO-N3eaCwtJAogvxYC6y_wGUjjSTU',
        'qrType': 'P2P',
        'displayName': 'Maimouna Alioune DIAGNE',
        'phone': '+221779947443',
      },
    });
    expect(res, isNotNull);
    expect(res!.displayName, 'Maimouna Alioune DIAGNE');
    expect(res.unmaskedLocalPhone, '779947443');
  });

  test('NotificationItemModel parse GET /notifications (paginé)', () {
    final list = NotificationItemModel.listFromEnvelope({
      'success': true,
      'data': {
        'content': [
          {
            'id': 'notif-1',
            'title': 'Cash-in effectué',
            'message': 'Dépôt de 5 000 FCFA validé',
            'isRead': false,
            'createdAt': '2026-12-09T10:20:00Z',
          },
        ],
      },
    });
    expect(list.length, 1);
    expect(list.first.id, 'notif-1');
    expect(list.first.isRead, isFalse);
    expect(list.first.copyWith(isRead: true).isRead, isTrue);
  });

  test('PushNotificationService utilise le topic crone_user_{uuid}', () {
    expect(
      PushNotificationService.formatUserTopic(
        'dfa8b3c8-95e6-489c-9560-4897e2cce5df',
      ),
      'crone_user_dfa8b3c8-95e6-489c-9560-4897e2cce5df',
    );
  });
}
