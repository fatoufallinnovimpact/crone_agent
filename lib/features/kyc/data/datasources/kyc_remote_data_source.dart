import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../../../../core/config/api_endpoints.dart';
import '../../../../core/config/app_config.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/network/api_exception.dart';
import '../../../../core/utils/formatters.dart';
import '../models/kyc_submission_model.dart';

/// Client HTTP KYC :
/// - Core Banking authentifié (`POST /kyc/documents` & `POST /kyc/submit`)
///   qui met à jour `kycStatus` sur `GET /auth/users/me`.
/// - Service eKYC (`https://ekyc.innovimpactdev.cloud/api/v1/kyc/...`).
class KycRemoteDataSource {
  KycRemoteDataSource({required this._coreClient, Dio? ekycDio})
      : _ekycDio = ekycDio ??
            Dio(
              BaseOptions(
                baseUrl: ApiEndpoints.kycBase,
                connectTimeout: AppConfig.kycTimeout,
                receiveTimeout: AppConfig.kycTimeout,
                headers: {
                  AppConfig.headerKycApiKey: AppConfig.kycApiKey,
                  AppConfig.headerKycApiSecret: AppConfig.kycApiSecret,
                  AppConfig.headerAccept: AppConfig.mimeJson,
                },
              ),
            ) {
    if (kDebugMode) {
      _ekycDio.interceptors.add(
        LogInterceptor(requestBody: false, responseBody: true),
      );
    }
  }

  final ApiClient _coreClient;
  final Dio _ekycDio;

  // ── Core Banking KYC (met à jour kycStatus dans /auth/users/me) ──────────

  /// POST /kyc/documents (multipart: `file` + `metadata` JSON)
  Future<void> uploadCoreDocument({
    required String documentType,
    required String filePath,
    String? firstName,
    String? lastName,
    String? dateOfBirth,
    String? documentNumber,
  }) async {
    try {
      final isoDob = Formatters.toIsoDate(dateOfBirth);
      final metadata = <String, dynamic>{
        'documentType': documentType,
        'targetKycLevel': AppConfig.kycTargetLevelVerified,
        if (firstName != null && firstName.trim().isNotEmpty)
          'firstName': firstName.trim(),
        if (lastName != null && lastName.trim().isNotEmpty)
          'lastName': lastName.trim(),
        'dateOfBirth': ?isoDob,
        if (documentNumber != null && documentNumber.trim().isNotEmpty)
          'documentNumber': documentNumber.trim(),
      };
      final fileName = filePath.split('/').last;
      final ext = fileName.split('.').last.toLowerCase();
      final subType = ext == 'png' ? 'png' : 'jpeg';

      final formData = FormData.fromMap({
        'file': await MultipartFile.fromFile(
          filePath,
          filename: fileName,
          contentType: DioMediaType('image', subType),
        ),
        'metadata': MultipartFile.fromString(
          jsonEncode(metadata),
          contentType: DioMediaType('application', 'json'),
        ),
      });

      await _coreClient.dio.post(
        ApiEndpoints.coreKycDocuments,
        data: formData,
        options: Options(
          headers: {AppConfig.headerContentType: AppConfig.mimeMultipart},
        ),
      );
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  /// POST /kyc/submit (soumet le dossier pour revue et met à jour `kycStatus`)
  Future<void> submitCoreKyc() async {
    try {
      await _coreClient.dio.post(ApiEndpoints.coreKycSubmit);
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  // ── eKYC externe (identique à Crone Marchand) ────────────────────────────

  /// POST /api/v1/kyc/submissions
  Future<KycSubmissionModel> createSubmission({
    required String externalUserId,
    required String firstName,
    required String lastName,
    required String dateOfBirth,
    required String documentNumber,
    String nationality = AppConfig.kycDefaultNationality,
  }) async {
    try {
      final isoDob = Formatters.toIsoDate(dateOfBirth) ?? dateOfBirth;
      final res = await _ekycDio.post(
        ApiEndpoints.kycSubmissions,
        data: {
          'externalUserId': externalUserId,
          'firstName': firstName,
          'lastName': lastName,
          'dateOfBirth': isoDob,
          'documentNumber': documentNumber,
          'nationality': nationality,
        },
        options: Options(
          headers: {AppConfig.headerContentType: AppConfig.mimeJson},
        ),
      );
      return _parse(res.data);
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  /// POST /api/v1/kyc/submissions/{submissionId}/documents
  Future<KycSubmissionModel> uploadDocument({
    required String submissionId,
    required String documentType,
    required String filePath,
  }) async {
    try {
      final file = await MultipartFile.fromFile(filePath);
      final formData = FormData.fromMap({
        'documentType': documentType,
        'file': file,
      });
      final res = await _ekycDio.post(
        ApiEndpoints.kycDocuments(submissionId),
        data: formData,
        options: Options(
          headers: {AppConfig.headerContentType: AppConfig.mimeMultipart},
        ),
      );
      return _parse(res.data);
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  /// POST /api/v1/kyc/submissions/{submissionId}/submit
  Future<KycSubmissionModel> submitSubmission(String submissionId) async {
    try {
      final res = await _ekycDio.post(ApiEndpoints.kycSubmit(submissionId));
      return _parse(res.data);
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  KycSubmissionModel _parse(dynamic body) {
    if (body is Map<String, dynamic>) {
      final data = body['data'];
      if (data is Map<String, dynamic>) {
        return KycSubmissionModel.fromJson(data);
      }
      return KycSubmissionModel.fromJson(body);
    }
    throw const ApiException.key('errors.invalid_response');
  }
}
