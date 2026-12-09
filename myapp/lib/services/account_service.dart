import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Data export and permanent account deletion (Google Play / GDPR).
class AccountService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseStorage _storage = FirebaseStorage.instance;

  static Object? _jsonSafe(Object? v) {
    if (v is Timestamp) return v.toDate().toIso8601String();
    if (v is DateTime) return v.toIso8601String();
    if (v is GeoPoint) return {'lat': v.latitude, 'lng': v.longitude};
    if (v is DocumentReference) return v.path;
    if (v is Map) return v.map((k, val) => MapEntry(k.toString(), _jsonSafe(val)));
    if (v is Iterable) return v.map(_jsonSafe).toList();
    return v;
  }

  List<Map<String, dynamic>> _rows(QuerySnapshot<Map<String, dynamic>> s) =>
      s.docs.map((d) => {'id': d.id, ...(_jsonSafe(d.data()) as Map<String, dynamic>)}).toList();

  Future<List<QueryDocumentSnapshot<Map<String, dynamic>>>> _accessibleProperties(String uid) async {
    final owned = await _db.collection('properties').where('ownerId', isEqualTo: uid).get();
    final shared = await _db.collection('properties').where('coOwnerIds', arrayContains: uid).get();
    final byId = {for (final d in [...owned.docs, ...shared.docs]) d.id: d};
    return byId.values.toList();
  }

  /// Everything the user can access, as pretty-printed JSON.
  Future<String> exportData() async {
    final user = _auth.currentUser;
    if (user == null) throw Exception('Not signed in.');
    final uid = user.uid;

    final profile = await _db.collection('users').doc(uid).get();
    final properties = await _accessibleProperties(uid);
    final out = <String, dynamic>{
      'exportedAt': DateTime.now().toIso8601String(),
      'account': {'uid': uid, 'email': user.email, ...?(_jsonSafe(profile.data()) as Map<String, dynamic>?)},
      'properties': <Map<String, dynamic>>[],
      'tenants': _rows(await _db.collection('tenants').where('ownerId', isEqualTo: uid).get()),
      'notifications': _rows(await _db.collection('notifications').where('ownerId', isEqualTo: uid).get()),
    };

    for (final p in properties) {
      final units = await p.reference.collection('units').get();
      final unitRows = <Map<String, dynamic>>[];
      for (final u in units.docs) {
        final history = await u.reference.collection('tenancyHistory').get();
        unitRows.add({'id': u.id, ...(_jsonSafe(u.data()) as Map<String, dynamic>), 'tenancyHistory': _rows(history)});
      }
      Future<List<Map<String, dynamic>>> byProperty(String collection) async =>
          _rows(await _db.collection(collection).where('propertyId', isEqualTo: p.id).get());
      (out['properties'] as List).add({
        'id': p.id,
        ...(_jsonSafe(p.data()) as Map<String, dynamic>),
        'units': unitRows,
        'rentRecords': await byProperty('rentRecords'),
        'transactions': await byProperty('transactions'),
        'maintenance': await byProperty('maintenance'),
        'documents': await byProperty('documents'),
      });
    }
    return const JsonEncoder.withIndent('  ').convert(out);
  }

  Future<void> _deleteAll(Iterable<DocumentReference> refs) async {
    final list = refs.toList();
    for (var i = 0; i < list.length; i += 400) {
      final batch = _db.batch();
      for (final r in list.skip(i).take(400)) {
        batch.delete(r);
      }
      await batch.commit();
    }
  }

  Future<void> _deleteStorage(String path) async {
    try {
      await _storage.ref(path).delete();
    } on FirebaseException catch (e) {
      if (e.code != 'object-not-found') rethrow;
    }
  }

  /// Re-authenticates, then permanently deletes the user's data and account.
  /// Property children are removed before the property, because the security
  /// rules check the property to authorise those deletes.
  Future<void> deleteAccount(String password) async {
    final user = _auth.currentUser;
    if (user == null || user.email == null) throw Exception('Not signed in.');
    await user.reauthenticateWithCredential(
      EmailAuthProvider.credential(email: user.email!, password: password),
    );
    final uid = user.uid;

    final profileSnap = await _db.collection('users').doc(uid).get();
    final societyIds = List<String>.from(profileSnap.data()?['societyIds'] ?? const []);

    for (final p in await _accessibleProperties(uid)) {
      if (p.data()['ownerId'] != uid) {
        // Shared property: just leave it; the owner keeps their data.
        await p.reference.update({'coOwnerIds': FieldValue.arrayRemove([uid])});
        continue;
      }
      for (final c in ['rentRecords', 'transactions', 'maintenance']) {
        final s = await _db.collection(c).where('propertyId', isEqualTo: p.id).get();
        await _deleteAll(s.docs.map((d) => d.reference));
      }
      final docs = await _db.collection('documents').where('propertyId', isEqualTo: p.id).get();
      for (final d in docs.docs) {
        final path = d.data()['storagePath'] as String?;
        if (path != null && path.isNotEmpty) await _deleteStorage(path);
      }
      await _deleteAll(docs.docs.map((d) => d.reference));
      final units = await p.reference.collection('units').get();
      for (final u in units.docs) {
        final history = await u.reference.collection('tenancyHistory').get();
        await _deleteAll(history.docs.map((h) => h.reference));
      }
      await _deleteAll(units.docs.map((u) => u.reference));
      await p.reference.delete();
    }

    final tenants = await _db.collection('tenants').where('ownerId', isEqualTo: uid).get();
    for (final t in tenants.docs) {
      await _deleteStorage('tenant_photos/${t.id}');
    }
    await _deleteAll(tenants.docs.map((t) => t.reference));
    final notifications = await _db.collection('notifications').where('ownerId', isEqualTo: uid).get();
    await _deleteAll(notifications.docs.map((n) => n.reference));

    for (final sid in societyIds) {
      try {
        await _db.collection('societies').doc(sid).collection('members').doc(uid).delete();
      } catch (_) {
        // Society admins manage their own membership lists; not fatal.
      }
    }

    await _deleteStorage('profile_photos/$uid');
    await _db.collection('users').doc(uid).delete();

    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('remember_me_email');
    await prefs.remove('remember_me_password');
    await prefs.setBool('remember_me_enabled', false);

    await user.delete();
  }
}
