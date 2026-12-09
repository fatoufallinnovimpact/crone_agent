import 'package:flutter/foundation.dart';

import '../../../../core/config/app_config.dart';
import '../datasources/kyc_remote_data_source.dart';
import '../models/kyc_submission_model.dart';

abstract class KycRepository {
  Future<KycSubmissionModel> submitFullKyc({
    required String externalUserId,
    required String firstName,
    required String lastName,
    required String dateOfBirth,
    required String documentNumber,
    required String rectoPath,
    required String versoPath,
    required String selfiePath,
    String nationality,
  });
}

class KycRepositoryImpl implements KycRepository {
  KycRepositoryImpl({required this._remote});

  final KycRemoteDataSource _remote;

  @override
  Future<KycSubmissionModel> submitFullKyc({
    required String externalUserId,
    required String firstName,
    required String lastName,
    required String dateOfBirth,
    required String documentNumber,
    required String rectoPath,
    required String versoPath,
    required String selfiePath,
    String nationality = AppConfig.kycDefaultNationality,
  }) async {
    // 1. Soumission sur le Core Banking Crone (`POST /kyc/documents` x3 +
    //    `POST /kyc/submit`) pour mettre à jour `kycStatus` dans `/auth/users/me`.
    await _remote.uploadCoreDocument(
      documentType: AppConfig.kycCoreDocFront,
      filePath: rectoPath,
      firstName: firstName,
      lastName: lastName,
      dateOfBirth: dateOfBirth,
      documentNumber: documentNumber,
    );
    await _remote.uploadCoreDocument(
      documentType: AppConfig.kycCoreDocBack,
      filePath: versoPath,
    );
    await _remote.uploadCoreDocument(
      documentType: AppConfig.kycCoreDocSelfie,
      filePath: selfiePath,
    );
    await _remote.submitCoreKyc();

    // 2. Synchronisation eKYC externe (même pipeline que Crone Marchand).
    try {
      final submission = await _remote.createSubmission(
        externalUserId: externalUserId,
        firstName: firstName,
        lastName: lastName,
        dateOfBirth: dateOfBirth,
        documentNumber: documentNumber,
        nationality: nationality,
      );
      await _remote.uploadDocument(
        submissionId: submission.id,
        documentType: AppConfig.kycDocFront,
        filePath: rectoPath,
      );
      await _remote.uploadDocument(
        submissionId: submission.id,
        documentType: AppConfig.kycDocBack,
        filePath: versoPath,
      );
      await _remote.uploadDocument(
        submissionId: submission.id,
        documentType: AppConfig.kycDocSelfie,
        filePath: selfiePath,
      );
      return await _remote.submitSubmission(submission.id);
    } catch (e) {
      debugPrint('[KYC] Sync eKYC externe ignorée (Core Banking OK): $e');
      return KycSubmissionModel(
        id: externalUserId,
        externalUserId: externalUserId,
        status: 'SUBMITTED',
        firstName: firstName,
        lastName: lastName,
      );
    }
  }
}
