import 'dart:typed_data';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:myapp/models/document_model.dart';

class DocumentService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final FirebaseStorage _storage = FirebaseStorage.instance;

  static const maxBytes = 10 * 1024 * 1024;
  static const allowedExtensions = ['pdf', 'jpg', 'jpeg', 'png', 'webp', 'heic'];

  static String contentTypeFor(String fileName) {
    final ext = fileName.split('.').last.toLowerCase();
    return switch (ext) {
      'pdf' => 'application/pdf',
      'jpg' || 'jpeg' => 'image/jpeg',
      'png' => 'image/png',
      'webp' => 'image/webp',
      'heic' => 'image/heic',
      _ => 'application/octet-stream',
    };
  }

  /// Documents for a property, optionally narrowed to a unit or tenant.
  Stream<List<DocumentModel>> forProperty(String propertyId, {String? unitId, String? tenantId}) {
    return _db
        .collection('documents')
        .where('propertyId', isEqualTo: propertyId)
        .snapshots()
        .map((s) => s.docs
            .map(DocumentModel.fromFirestore)
            .where((d) => unitId == null || d.unitId == unitId)
            .where((d) => tenantId == null || d.tenantId == tenantId)
            .toList()
          ..sort((a, b) => b.uploadedAt.compareTo(a.uploadedAt)));
  }

  Future<void> upload({
    required String ownerId,
    required String propertyId,
    String? unitId,
    String? tenantId,
    required String type,
    required String fileName,
    required Uint8List bytes,
  }) async {
    if (bytes.length > maxBytes) {
      throw Exception('File is larger than 10 MB.');
    }
    final ext = fileName.split('.').last.toLowerCase();
    if (!allowedExtensions.contains(ext)) {
      throw Exception('Only PDF and image files are supported.');
    }
    final docRef = _db.collection('documents').doc();
    final safeName = fileName.replaceAll(RegExp(r'[^A-Za-z0-9._-]'), '_');
    final path = 'property_documents/$propertyId/${docRef.id}_$safeName';
    final contentType = contentTypeFor(fileName);
    final ref = _storage.ref(path);
    await ref.putData(bytes, SettableMetadata(contentType: contentType));
    final url = await ref.getDownloadURL();
    try {
      await docRef.set(DocumentModel(
        id: docRef.id,
        ownerId: ownerId,
        propertyId: propertyId,
        unitId: unitId,
        tenantId: tenantId,
        name: fileName,
        type: type,
        storagePath: path,
        url: url,
        contentType: contentType,
        size: bytes.length,
        uploadedAt: DateTime.now(),
      ).toFirestore());
    } catch (e) {
      // Don't leave an orphaned file if the metadata write fails.
      await ref.delete().catchError((_) {});
      rethrow;
    }
  }

  Future<void> delete(DocumentModel doc) async {
    try {
      await _storage.ref(doc.storagePath).delete();
    } on FirebaseException catch (e) {
      if (e.code != 'object-not-found') rethrow;
    }
    await _db.collection('documents').doc(doc.id).delete();
  }
}
