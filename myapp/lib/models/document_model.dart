import 'package:cloud_firestore/cloud_firestore.dart';

const documentTypes = ['Lease Agreement', 'ID Proof', 'Address Proof', 'Receipt', 'Photo', 'Other'];

/// Metadata for a file stored in Firebase Storage under the property's folder.
class DocumentModel {
  final String id;
  final String ownerId;
  final String propertyId;
  final String? unitId;
  final String? tenantId;
  final String name;
  final String type;
  final String storagePath;
  final String url;
  final String contentType;
  final int size;
  final DateTime uploadedAt;

  const DocumentModel({
    required this.id,
    required this.ownerId,
    required this.propertyId,
    this.unitId,
    this.tenantId,
    required this.name,
    required this.type,
    required this.storagePath,
    required this.url,
    required this.contentType,
    required this.size,
    required this.uploadedAt,
  });

  factory DocumentModel.fromFirestore(DocumentSnapshot doc) {
    final d = doc.data() as Map<String, dynamic>;
    return DocumentModel(
      id: doc.id,
      ownerId: d['ownerId'] ?? '',
      propertyId: d['propertyId'] ?? '',
      unitId: d['unitId'] as String?,
      tenantId: d['tenantId'] as String?,
      name: d['name'] ?? '',
      type: d['type'] ?? 'Other',
      storagePath: d['storagePath'] ?? '',
      url: d['url'] ?? '',
      contentType: d['contentType'] ?? '',
      size: (d['size'] as num?)?.toInt() ?? 0,
      uploadedAt: (d['uploadedAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toFirestore() => {
        'ownerId': ownerId,
        'propertyId': propertyId,
        'unitId': unitId,
        'tenantId': tenantId,
        'name': name,
        'type': type,
        'storagePath': storagePath,
        'url': url,
        'contentType': contentType,
        'size': size,
        'uploadedAt': Timestamp.fromDate(uploadedAt),
      };
}
