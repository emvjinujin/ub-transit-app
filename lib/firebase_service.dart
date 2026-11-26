import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

typedef PlaceMap = Map<String, dynamic>;

class TransitFirebaseService {
  TransitFirebaseService._();
  static final instance = TransitFirebaseService._();

  final FirebaseAuth auth = FirebaseAuth.instance;
  final FirebaseFirestore db = FirebaseFirestore.instance;

  User? get currentUser => auth.currentUser;
  String? get uid => auth.currentUser?.uid;

  Future<User> ensureSignedIn() async {
    final existing = auth.currentUser;
    if (existing != null) return existing;
    final cred = await auth.signInAnonymously();
    return cred.user!;
  }

  Future<void> savePlace(String placeId, PlaceMap data) async {
    final user = await ensureSignedIn();
    await db
        .collection('users')
        .doc(user.uid)
        .collection('saved_places')
        .doc(placeId)
        .set({
          ...data,
          'updatedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
  }

  Stream<List<PlaceMap>> watchSavedPlaces() {
    final userId = uid;
    if (userId == null) return const Stream.empty();
    return db
        .collection('users')
        .doc(userId)
        .collection('saved_places')
        .snapshots()
        .map(
          (snap) => snap.docs.map((d) => {'id': d.id, ...d.data()}).toList(),
        );
  }

  Future<void> logCompletedJourney(PlaceMap summary) async {
    final user = await ensureSignedIn();
    await db.collection('users').doc(user.uid).collection('journeys').add({
      ...summary,
      'completedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> saveNickname(String nickname) async {
    final user = await ensureSignedIn();
    await db.collection('users').doc(user.uid).set({
      'nickname': nickname.trim(),
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  Stream<String?> watchNickname() {
    final userId = uid;
    if (userId == null) return const Stream.empty();
    return db.collection('users').doc(userId).snapshots().map((doc) {
      final data = doc.data();
      return data?['nickname'] as String?;
    });
  }

  Future<void> testConnection() async {
    try {
      final user = await ensureSignedIn();
      await savePlace('test-sukhbaatar', {
        'name': 'Sukhbaatar Square',
        'source': 'smoke-test',
      });
      debugPrint('Firebase OK! UID: ${user.uid}');
    } catch (e) {
      debugPrint('Firebase error: $e');
    }
  }
}
