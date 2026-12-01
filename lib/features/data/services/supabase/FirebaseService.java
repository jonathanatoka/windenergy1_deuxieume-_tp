import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:windenergy/features/data/services/db_service.dart';
import 'package:windenergy/utils/exceptions.dart';
import 'package:windenergy/utils/result.dart';

class FirebaseService extends DbService {
  final FirebaseAuth firebaseAuth;
  final FirebaseFirestore firestore;

  FirebaseService({
    required this.firebaseAuth,
    required this.firestore,
  });

  @override
  FutureResult<String> signIn({
    String email = "",
    String password = "",
  }) async {
    try {
      final credential = await firebaseAuth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );

      return Success<String>(value: credential.user!.uid);
    } on FirebaseAuthException catch (e) {
      throw ServerException(reason: e.message ?? "Authentication failed");
    }
  }

  @override
  FutureResult<String> signUp({
    String fullName = "",
    String email = "",
    String password = "",
  }) async {
    try {
      final credential = await firebaseAuth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );

      await credential.user!.updateDisplayName(fullName);

      return Success<String>(value: credential.user!.uid);
    } on FirebaseAuthException catch (e) {
      throw ServerException(reason: e.message ?? "Registration failed");
    }
  }

  @override
  FutureResult signOut() async {
    try {
      await firebaseAuth.signOut();
      return Success();
    } catch (e) {
      throw ServerException(reason: "Sign out failed");
    }
  }
}