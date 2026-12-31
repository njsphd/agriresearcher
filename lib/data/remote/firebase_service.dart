import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../../domain/models/library_models.dart';
import '../../domain/models/publication.dart';
import '../../domain/models/user_profile.dart';
import '../../firebase_options.dart';

class FirebaseService {
  bool _available = false;
  bool get isAvailable => _available;

  Future<void> initialize() async {
    if (!DefaultFirebaseOptions.isConfigured) {
      _available = false;
      return;
    }
    try {
      await Firebase.initializeApp();
      _available = true;
      await _configureMessaging();
    } catch (e) {
      debugPrint('Firebase initialization skipped (running local mode): $e');
      _available = false;
    }
  }

  Future<void> _configureMessaging() async {
    if (!_available) return;
    try {
      final messaging = FirebaseMessaging.instance;
      await messaging.requestPermission();
    } catch (e) {
      debugPrint('FCM setup skipped: $e');
    }
  }

  UserProfile? get currentUser {
    if (!_available) return null;
    final u = FirebaseAuth.instance.currentUser;
    if (u == null) return null;
    return UserProfile(
      uid: u.uid,
      displayName: u.displayName ?? u.email?.split('@').first ?? 'Researcher',
      email: u.email ?? '',
      photoUrl: u.photoURL,
      isGuest: false,
    );
  }

  Future<UserProfile> signInWithEmail(String email, String password) async {
    if (!_available) {
      throw StateError(
        'Firebase is not yet configured with google-services.json. '
        'Run `flutterfire configure` to enable cloud accounts, or continue as Guest.',
      );
    }
    final cred = await FirebaseAuth.instance.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    final u = cred.user!;
    return UserProfile(
      uid: u.uid,
      displayName: u.displayName ?? u.email?.split('@').first ?? 'Researcher',
      email: u.email ?? email.trim(),
      photoUrl: u.photoURL,
      isGuest: false,
    );
  }

  Future<UserProfile> registerWithEmail(
    String name,
    String email,
    String password,
  ) async {
    if (!_available) {
      throw StateError(
        'Firebase is not yet configured with google-services.json. '
        'Run `flutterfire configure` to enable cloud accounts, or continue as Guest.',
      );
    }
    final cred = await FirebaseAuth.instance.createUserWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    await cred.user?.updateDisplayName(name.trim());
    final profile = UserProfile(
      uid: cred.user!.uid,
      displayName: name.trim(),
      email: email.trim(),
      isGuest: false,
    );
    await syncUserProfile(profile);
    return profile;
  }

  Future<UserProfile> signInWithGoogle() async {
    if (!_available) {
      throw StateError(
        'Google Sign-In requires Firebase configuration (`flutterfire configure`). '
        'You can continue using all scientific discovery features in Guest mode.',
      );
    }
    await GoogleSignIn.instance.initialize();
    final googleUser = await GoogleSignIn.instance.authenticate();
    final auth = googleUser.authentication;
    final credential = GoogleAuthProvider.credential(idToken: auth.idToken);
    final userCred =
        await FirebaseAuth.instance.signInWithCredential(credential);
    final u = userCred.user!;
    final profile = UserProfile(
      uid: u.uid,
      displayName: u.displayName ?? 'Researcher',
      email: u.email ?? '',
      photoUrl: u.photoURL,
      isGuest: false,
    );
    await syncUserProfile(profile);
    return profile;
  }

  Future<void> signOut() async {
    if (!_available) return;
    await FirebaseAuth.instance.signOut();
  }

  Future<void> syncUserProfile(UserProfile profile) async {
    if (!_available || profile.isGuest) return;
    await FirebaseFirestore.instance
        .collection('users')
        .doc(profile.uid)
        .set(profile.toJson(), SetOptions(merge: true));
  }

  Future<void> syncPreferences(String uid, ResearchPreferences prefs) async {
    if (!_available || uid == 'local_researcher') return;
    await FirebaseFirestore.instance
        .collection('user_preferences')
        .doc(uid)
        .set(prefs.toJson(), SetOptions(merge: true));
  }

  Future<void> syncBookmark(String uid, Publication pub, bool save) async {
    if (!_available || uid == 'local_researcher') return;
    final ref = FirebaseFirestore.instance
        .collection('bookmarks')
        .doc('${uid}_${pub.id}');
    if (save) {
      await ref.set({
        'userId': uid,
        'publicationId': pub.id,
        'publication': pub.toJson(),
        'savedAt': FieldValue.serverTimestamp(),
      });
    } else {
      await ref.delete();
    }
  }

  Future<void> syncAlert(String uid, ResearchAlert alert) async {
    if (!_available || uid == 'local_researcher') return;
    await FirebaseFirestore.instance
        .collection('alerts')
        .doc(alert.id)
        .set({'userId': uid, ...alert.toJson()}, SetOptions(merge: true));
  }
}
