import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';

typedef PlaceMap = Map<String, dynamic>;

class TransitFirebaseService {
  TransitFirebaseService._();
  static final instance = TransitFirebaseService._();

  final FirebaseAuth auth = FirebaseAuth.instance;
  final FirebaseFirestore db = FirebaseFirestore.instance;
  final FirebaseAnalytics analytics = FirebaseAnalytics.instance;
  final FirebaseMessaging messaging = FirebaseMessaging.instance;

  User? get currentUser => auth.currentUser;
  String? get uid => auth.currentUser?.uid;

  Future<User> ensureSignedIn() async {
    final existing = auth.currentUser;
    if (existing != null) {
      await analytics.setUserId(id: existing.uid);
      return existing;
    }
    final cred = await auth.signInAnonymously();
    await analytics.setUserId(id: cred.user!.uid);
    return cred.user!;
  }

  Future<void> initMessaging() async {
    try {
      await messaging.requestPermission();
      messaging.onRegistered
          .listen((String installationId) {
            debugPrint('FCM Installation ID: $installationId');
          })
          .onError((Object err) {
            debugPrint('FCM registration error: $err');
          });
      await messaging.register();
      FirebaseMessaging.onMessage.listen((message) {
        debugPrint('FCM foreground message: ${message.notification?.title}');
      });
    } catch (e) {
      debugPrint('FCM init skipped/error: $e');
    }
  }

  Future<void> logEvent(String name, {Map<String, Object>? params}) async {
    try {
      await analytics.logEvent(name: name, parameters: params);
    } catch (e) {
      debugPrint('Analytics log error: $e');
    }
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
    await logEvent('place_saved', params: {'place_id': placeId});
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
    await logEvent('journey_completed');
  }

  Future<void> saveNickname(String nickname) async {
    final user = await ensureSignedIn();
    final clean = nickname.trim();
    await db.collection('users').doc(user.uid).set({
      'nickname': clean,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
    await logEvent(
      'nickname_updated',
      params: {'has_nickname': clean.isNotEmpty ? 1 : 0},
    );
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
      await logEvent('firebase_smoke_test_ok');
      debugPrint('Firebase OK! UID: ${user.uid}');
    } catch (e) {
      debugPrint('Firebase error: $e');
    }
  }
}
