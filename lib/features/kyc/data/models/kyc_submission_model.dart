import 'package:equatable/equatable.dart';

/// Document uploadé dans un dossier eKYC (`POST /api/v1/kyc/submissions/{id}/documents`).
class KycDocumentModel extends Equatable {
  const KycDocumentModel({
    required this.id,
    required this.documentType,
    required this.originalFilename,
    this.uploadedAt,
  });

  final String id;
  final String documentType;
  final String originalFilename;
  final String? uploadedAt;

  factory KycDocumentModel.fromJson(Map<String, dynamic> json) {
    return KycDocumentModel(
      id: json['id']?.toString() ?? '',
      documentType: json['documentType']?.toString() ?? '',
      originalFilename: json['originalFilename']?.toString() ?? '',
      uploadedAt: json['uploadedAt']?.toString(),
    );
  }

  @override
  List<Object?> get props => [id, documentType, originalFilename, uploadedAt];
}

/// Dossier eKYC (`POST /api/v1/kyc/submissions`, `/documents`, `/submit`).
class KycSubmissionModel extends Equatable {
  const KycSubmissionModel({
    required this.id,
    required this.externalUserId,
    required this.status,
    this.firstName,
    this.lastName,
    this.rejectionReason,
    this.documents = const [],
  });

  final String id;
  final String externalUserId;
  final String status;
  final String? firstName;
  final String? lastName;
  final String? rejectionReason;
  final List<KycDocumentModel> documents;

  factory KycSubmissionModel.fromJson(Map<String, dynamic> json) {
    final rawDocs = json['documents'];
    final docs = rawDocs is List
        ? rawDocs
            .whereType<Map<String, dynamic>>()
            .map(KycDocumentModel.fromJson)
            .toList()
        : const <KycDocumentModel>[];

    return KycSubmissionModel(
      id: json['id']?.toString() ?? '',
      externalUserId: json['externalUserId']?.toString() ?? '',
      status: json['status']?.toString() ?? '',
      firstName: json['firstName']?.toString(),
      lastName: json['lastName']?.toString(),
      rejectionReason: json['rejectionReason']?.toString(),
      documents: docs,
    );
  }

  @override
  List<Object?> get props => [
        id,
        externalUserId,
        status,
        firstName,
        lastName,
        rejectionReason,
        documents,
      ];
}
