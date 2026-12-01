import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'package:windenergy/features/data/services/db_service.dart';

import 'package:windenergy/features/domain/entities/profile.dart';
import 'package:windenergy/features/domain/entities/turbine.dart';
import 'package:windenergy/features/domain/entities/position.dart';
import 'package:windenergy/features/domain/entities/pairing_code.dart';

import 'package:windenergy/utils/exceptions.dart';
import 'package:windenergy/utils/result.dart';

class FirebaseService extends DbService {
  final FirebaseAuth firebaseAuth;
  final FirebaseFirestore firestore;

  FirebaseService({
    required this.firebaseAuth,
    required this.firestore,
  });

  // ============================================================
  // 1. PROFILS : INSCRIPTION
  // ============================================================

  @override
  FutureResult<String> signUp({
    String fullName = "",
    String email = "",
    String password = "",
  }) async {
    try {
      final credential =
      await firebaseAuth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );

      final user = credential.user!;

      await user.updateDisplayName(fullName);

      await firestore.collection('profiles').doc(user.uid).set({
        'id': user.uid,
        'full_name': fullName,
        'email': email,
        'created_at': FieldValue.serverTimestamp(),
      });

      return Success<String>(value: user.uid);
    } on FirebaseAuthException catch (e) {
      throw ServerException(
        reason: e.message ?? "Registration failed",
      );
    } catch (e) {
      throw ServerException(reason: "Unable to create profile");
    }
  }

  // ============================================================
  // 2. CONNEXION
  // ============================================================

  @override
  FutureResult<String> signIn({
    String email = "",
    String password = "",
  }) async {
    try {
      final credential =
      await firebaseAuth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );

      return Success<String>(
        value: credential.user!.uid,
      );
    } on FirebaseAuthException catch (e) {
      throw ServerException(
        reason: e.message ?? "Authentication failed",
      );
    }
  }

  // ============================================================
  // 3. DECONNEXION
  // ============================================================

  @override
  FutureResult signOut() async {
    try {
      await firebaseAuth.signOut();
      return Success();
    } catch (e) {
      throw ServerException(reason: "Sign out failed");
    }
  }

  // ============================================================
  // 4. LECTURE DU PROFIL
  // ============================================================

  @override
  FutureResult<Profile> readProfile({
    String userId = "",
  }) async {
    try {
      final response = await firestore
          .collection('profiles')
          .doc(userId)
          .get();

      if (!response.exists) {
        throw ServerException(reason: "Profile not found");
      }

      final data = response.data()!;

      final profile = Profile(
        id: response.id,
        email: data['email'] ?? "",
        fullName: data['full_name'] ?? "",
        createdAt:
        (data['created_at'] as Timestamp?)?.toDate(),
      );

      return Success<Profile>(value: profile);
    } catch (e) {
      throw ServerException(reason: "Unable to read profile");
    }
  }

  // ============================================================
  // 5. NOMBRE DE TURBINES
  // ============================================================

  @override
  FutureResult<int> readCount({
    String userId = "",
  }) async {
    try {
      final response = await firestore
          .collection('turbines')
          .where('profile_id', isEqualTo: userId)
          .count()
          .get();

      return Success<int>(
        value: response.count ?? 0,
      );
    } catch (e) {
      throw ServerException(reason: "Unable to count turbines");
    }
  }

  // ============================================================
  // 6. SYNCHRONISATION DE TOTAL_POWER_VIEW
  // ============================================================

  Future<double> _calculateTotalPower(String userId) async {
    final turbines = await firestore
        .collection('turbines')
        .where('profile_id', isEqualTo: userId)
        .get();

    double totalPower = 0.0;

    for (final turbine in turbines.docs) {
      final turbineId = turbine.data()['id'];

      if (turbineId == null) continue;

      final telemetry = await firestore
          .collection('telemetries')
          .where('turbine_id', isEqualTo: turbineId)
          .get();

      for (final document in telemetry.docs) {
        final power = document.data()['power_w'];

        if (power is num) {
          totalPower += power.toDouble();
        }
      }
    }

    await firestore
        .collection('total_power_view')
        .doc(userId)
        .set({
      'profile_id': userId,
      'total_power_w': totalPower,
      'updated_at': FieldValue.serverTimestamp(),
    });

    return totalPower;
  }

  // ============================================================
  // 7. LECTURE DE LA PUISSANCE TOTALE
  // ============================================================

  @override
  FutureResult<double> readTotalPowerW({
    String userId = "",
  }) async {
    try {
      final totalPower = await _calculateTotalPower(userId);

      return Success<double>(value: totalPower);
    } catch (e) {
      throw ServerException(reason: "Unable to read total power");
    }
  }

  // ============================================================
  // 8. SYNCHRONISATION DE TURBINES_WITH_STATUS
  // ============================================================

  Future<void> _syncTurbineStatus(
      DocumentSnapshot<Map<String, dynamic>> document,
      ) async {
    final data = document.data();

    if (data == null) return;

    final lastSeen =
    (data['last_seen_at'] as Timestamp?)?.toDate();

    final isActive = lastSeen != null &&
        DateTime.now().difference(lastSeen).inSeconds < 30;

    await firestore
        .collection('turbines_with_status')
        .doc(document.id)
        .set({
      ...data,
      'status': isActive ? 'ACTIVE' : 'INACTIVE',
      'updated_at': FieldValue.serverTimestamp(),
    });
  }

  // ============================================================
  // 9. LECTURE DES TURBINES
  // ============================================================

  @override
  FutureResult<List<Turbine>> readTurbines({
    String userId = "",
  }) async {
    try {
      final response = await firestore
          .collection('turbines')
          .where('profile_id', isEqualTo: userId)
          .get();

      final turbines = <Turbine>[];

      for (final doc in response.docs) {
        final data = doc.data();

        final lastSeen =
        (data['last_seen_at'] as Timestamp?)?.toDate();

        final isActive = lastSeen != null &&
            DateTime.now().difference(lastSeen).inSeconds < 30;

        await _syncTurbineStatus(doc);

        turbines.add(
          Turbine(
            id: (data['id'] as num?)?.toInt() ?? 0,
            serialNumber: data['serial_number'] ?? "",
            customName: data['custom_name'] ?? "",
            position: Position(
              latitude:
              (data['latitude'] as num?)?.toDouble() ?? 0.0,
              longitude:
              (data['longitude'] as num?)?.toDouble() ?? 0.0,
            ),
            status: isActive
                ? TurbineStatus.active
                : TurbineStatus.inactive,
            createdAt:
            (data['created_at'] as Timestamp?)?.toDate(),
          ),
        );
      }

      return Success<List<Turbine>>(value: turbines);
    } catch (e) {
      throw ServerException(reason: "Unable to read turbines");
    }
  }

  // ============================================================
  // 10. CREATION D'UNE TURBINE
  // ============================================================

  @override
  FutureResult<int> createTurbine({
    String userId = "",
    String serialNumber = "",
    String customName = "",
    Position position = const Position(),
  }) async {
    try {
      final counterRef =
      firestore.collection('counters').doc('turbines');

      final turbineId =
      await firestore.runTransaction((transaction) async {
        final counter = await transaction.get(counterRef);

        final newId =
            ((counter.data()?['last_id'] as num?)?.toInt() ?? 0) + 1;

        transaction.set(counterRef, {
          'last_id': newId,
        });

        final turbineRef =
        firestore.collection('turbines').doc();

        final now = Timestamp.now();

        final turbineData = {
          'id': newId,
          'profile_id': userId,
          'serial_number': serialNumber,
          'custom_name': customName,
          'sec_hash_code': '',
          'latitude': position.latitude,
          'longitude': position.longitude,
          'activated': false,
          'last_seen_at': now,
          'created_at': now,
        };

        transaction.set(turbineRef, turbineData);

        final statusRef = firestore
            .collection('turbines_with_status')
            .doc(turbineRef.id);

        transaction.set(statusRef, {
          ...turbineData,
          'status': 'ACTIVE',
          'updated_at': now,
        });

        return newId;
      });

      return Success<int>(value: turbineId);
    } catch (e) {
      throw ServerException(reason: "Unable to create turbine");
    }
  }

  // ============================================================
  // 11. SYNCHRONISATION DE PAIRING_CODES_WITH_STATUS
  // ============================================================

  Future<void> _syncPairingCode(
      String documentId,
      Map<String, dynamic> data,
      ) async {
    final expiresAt =
    (data['expires_at'] as Timestamp?)?.toDate();

    final validatedAt =
    (data['validated_at'] as Timestamp?)?.toDate();

    final isValid = validatedAt == null &&
        expiresAt != null &&
        expiresAt.isAfter(DateTime.now());

    await firestore
        .collection('pairing_codes_with_status')
        .doc(documentId)
        .set({
      ...data,
      'status': isValid ? 'VALID' : 'INVALID',
      'updated_at': FieldValue.serverTimestamp(),
    });
  }

  // ============================================================
  // 12. LECTURE DU CODE D'ASSOCIATION
  // ============================================================

  @override
  FutureResult<PairingCode> readPairingCode({
    int turbineId = 0,
  }) async {
    try {
      final response = await firestore
          .collection('pairing_codes')
          .where('turbine_id', isEqualTo: turbineId)
          .get();

      if (response.docs.isEmpty) {
        throw ServerException(reason: "Pairing code not found");
      }

      final sortedCodes = response.docs.toList();

      sortedCodes.sort((a, b) {
        final dateA =
            (a.data()['created_at'] as Timestamp?)?.toDate() ??
                DateTime(1970);

        final dateB =
            (b.data()['created_at'] as Timestamp?)?.toDate() ??
                DateTime(1970);

        return dateB.compareTo(dateA);
      });

      final document = sortedCodes.first;
      final data = document.data();

      await _syncPairingCode(document.id, data);

      final expiresAt =
      (data['expires_at'] as Timestamp?)?.toDate();

      final validatedAt =
      (data['validated_at'] as Timestamp?)?.toDate();

      final isValid = validatedAt == null &&
          expiresAt != null &&
          expiresAt.isAfter(DateTime.now());

      final pairingCode = PairingCode(
        turbineId: data['turbine_id'] ?? 0,
        codeHash: data['code_hash'] ?? "",
        status: isValid
            ? PairingStatus.valid
            : PairingStatus.invalid,
        expiresAt: expiresAt,
        createdAt:
        (data['created_at'] as Timestamp?)?.toDate(),
        validatedAt: validatedAt,
      );

      return Success<PairingCode>(value: pairingCode);
    } catch (e) {
      throw ServerException(reason: "Unable to read pairing code");
    }
  }

  // ============================================================
  // 13. LECTURE DES ACTIVATIONS
  // ============================================================

  @override
  FutureResult readTurbineActivation() async {
    try {
      final user = firebaseAuth.currentUser;

      if (user == null) {
        throw ServerException(reason: "User not authenticated");
      }

      final response = await firestore
          .collection('turbines')
          .where('profile_id', isEqualTo: user.uid)
          .get();

      return Success(value: response.docs);
    } catch (e) {
      throw ServerException(
        reason: "Unable to read turbine activation",
      );
    }
  }

  // ============================================================
  // 14. MODIFICATION D'UNE TURBINE
  // ============================================================

  @override
  FutureResult updateTurbine({
    int turbineId = 0,
    String customName = "",
    Position position = const Position(),
  }) async {
    try {
      final response = await firestore
          .collection('turbines')
          .where('id', isEqualTo: turbineId)
          .limit(1)
          .get();

      if (response.docs.isEmpty) {
        throw ServerException(reason: "Turbine not found");
      }

      final document = response.docs.first;

      await document.reference.update({
        'custom_name': customName,
        'latitude': position.latitude,
        'longitude': position.longitude,
      });

      final updated = await document.reference.get();

      await _syncTurbineStatus(updated);

      return Success();
    } catch (e) {
      throw ServerException(reason: "Unable to update turbine");
    }
  }

  // ============================================================
  // 15. SUPPRESSION D'UNE TURBINE
  // ============================================================

  @override
  FutureResult deleteTurbine({
    int turbineId = 0,
  }) async {
    try {
      final response = await firestore
          .collection('turbines')
          .where('id', isEqualTo: turbineId)
          .limit(1)
          .get();

      if (response.docs.isEmpty) {
        throw ServerException(reason: "Turbine not found");
      }

      final document = response.docs.first;

      final batch = firestore.batch();

      batch.delete(document.reference);

      batch.delete(
        firestore
            .collection('turbines_with_status')
            .doc(document.id),
      );

      await batch.commit();

      return Success();
    } catch (e) {
      throw ServerException(reason: "Unable to delete turbine");
    }
  }

  // ============================================================
  // 16. GENERATION D'UN CODE D'ASSOCIATION
  // ============================================================

  Future<String> createPairingCode({
    required int turbineId,
  }) async {
    final random = Random.secure();

    const chars =
        'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789';

    final code = List.generate(
      10,
          (_) => chars[random.nextInt(chars.length)],
    ).join();

    final now = DateTime.now();
    final expiresAt = now.add(const Duration(minutes: 15));

    final document =
    firestore.collection('pairing_codes').doc();

    final data = {
      'turbine_id': turbineId,
      'code_hash': code,
      'created_at': Timestamp.fromDate(now),
      'expires_at': Timestamp.fromDate(expiresAt),
      'validated_at': null,
    };

    final batch = firestore.batch();

    batch.set(document, data);

    batch.set(
      firestore
          .collection('pairing_codes_with_status')
          .doc(document.id),
      {
        ...data,
        'status': 'VALID',
        'updated_at': Timestamp.fromDate(now),
      },
    );

    await batch.commit();

    return code;
  }

  // ============================================================
  // 17. ACTIVATION D'UNE TURBINE
  // ============================================================

  Future<String?> activateTurbine({
    required String serialNumber,
    required String pairingCode,
  }) async {
    final turbines = await firestore
        .collection('turbines')
        .where('serial_number', isEqualTo: serialNumber)
        .limit(1)
        .get();

    if (turbines.docs.isEmpty) return null;

    final turbine = turbines.docs.first;
    final turbineId = turbine.data()['id'];

    final codes = await firestore
        .collection('pairing_codes')
        .where('turbine_id', isEqualTo: turbineId)
        .get();

    for (final code in codes.docs) {
      final data = code.data();

      if (data['code_hash'] != pairingCode ||
          data['validated_at'] != null) {
        continue;
      }

      final expiresAt =
      (data['expires_at'] as Timestamp?)?.toDate();

      if (expiresAt != null &&
          expiresAt.isAfter(DateTime.now())) {
        final random = Random.secure();

        final secret = List.generate(
          32,
              (_) => random.nextInt(16).toRadixString(16),
        ).join();

        final now = Timestamp.now();

        final batch = firestore.batch();

        batch.update(code.reference, {
          'validated_at': now,
        });

        batch.update(turbine.reference, {
          'activated': true,
          'sec_hash_code': secret,
        });

        batch.update(
          firestore
              .collection('pairing_codes_with_status')
              .doc(code.id),
          {
            'validated_at': now,
            'status': 'INVALID',
            'updated_at': now,
          },
        );

        await batch.commit();

        return secret;
      }
    }

    return null;
  }

  // ============================================================
  // 18. ENREGISTREMENT DES TELEMETRIES
  // ============================================================

  Future<bool> insertTelemetry({
    required String serialNumber,
    required String secretCode,
    required double powerW,
    required double rotationRpm,
    required double orientationDeg,
  }) async {
    final turbines = await firestore
        .collection('turbines')
        .where('serial_number', isEqualTo: serialNumber)
        .where('sec_hash_code', isEqualTo: secretCode)
        .where('activated', isEqualTo: true)
        .limit(1)
        .get();

    if (turbines.docs.isEmpty) return false;

    final turbine = turbines.docs.first;
    final turbineData = turbine.data();

    final now = Timestamp.now();

    final batch = firestore.batch();

    batch.update(turbine.reference, {
      'last_seen_at': now,
    });

    batch.set(
      firestore.collection('telemetries').doc(),
      {
        'turbine_id': turbineData['id'],
        'power_w': powerW,
        'rotation_rpm': rotationRpm,
        'orientation_deg': orientationDeg,
        'recorded_at': now,
        'received_at': now,
      },
    );

    // Actualisation du statut de la turbine.
    batch.set(
      firestore
          .collection('turbines_with_status')
          .doc(turbine.id),
      {
        ...turbineData,
        'last_seen_at': now,
        'status': 'ACTIVE',
        'updated_at': now,
      },
    );

    await batch.commit();

    // Actualisation de la puissance totale de son propriétaire.
    final userId = turbineData['profile_id'];

    if (userId != null) {
      await _calculateTotalPower(userId.toString());
    }

    return true;
  }
}