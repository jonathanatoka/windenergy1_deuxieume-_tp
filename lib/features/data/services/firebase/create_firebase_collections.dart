import 'package:cloud_firestore/cloud_firestore.dart';

class CreateFirebaseCollections {
  static Future<void> create() async {
    final db = FirebaseFirestore.instance;
    final batch = db.batch();
    final now = Timestamp.now();

    // 1. PROFILES
    batch.set(db.collection('profiles').doc('schema'), {
      'id': 'schema',
      'full_name': 'Exemple utilisateur',
      'email': 'test@example.com',
      'created_at': now,
    });

    // 2. TURBINES
    batch.set(db.collection('turbines').doc('schema'), {
      'id': 0,
      'profile_id': 'demo-profile',
      'serial_number': 'DEMO-001',
      'custom_name': 'Turbine test',
      'sec_hash_code': 'demo-hash',
      'latitude': 0.0,
      'longitude': 0.0,
      'activated': false,
      'last_seen_at': now,
      'created_at': now,
    });

    // 3. PAIRING_CODES
    batch.set(db.collection('pairing_codes').doc('schema'), {
      'turbine_id': 0,
      'code_hash': 'DEMO123456',
      'created_at': now,
      'expires_at': Timestamp.fromDate(
        now.toDate().add(const Duration(minutes: 15)),
      ),
      'validated_at': null,
    });

    // 4. PAIRING_CODES_WITH_STATUS
    batch.set(
      db.collection('pairing_codes_with_status').doc('schema'),
      {
        'turbine_id': 0,
        'code_hash': 'DEMO123456',
        'status': 'VALID',
        'created_at': now,
        'expires_at': Timestamp.fromDate(
          now.toDate().add(const Duration(minutes: 15)),
        ),
        'validated_at': null,
      },
    );

    // 5. TELEMETRIES
    batch.set(db.collection('telemetries').doc('schema'), {
      'turbine_id': 0,
      'power_w': 0.0,
      'rotation_rpm': 0.0,
      'orientation_deg': 0.0,
      'recorded_at': now,
      'received_at': now,
    });

    // 6. TELEMETRIES_HOURLY
    batch.set(db.collection('telemetries_hourly').doc('schema'), {
      'turbine_id': 0,
      'avg_power_w': 0.0,
      'max_power_w': 0.0,
      'energy_wh': 0.0,
      'avg_rpm': 0.0,
      'bucket_start': now,
    });

    // 7. TOTAL_POWER_VIEW
    batch.set(db.collection('total_power_view').doc('schema'), {
      'profile_id': 'demo-profile',
      'total_power_w': 0.0,
    });

    await batch.commit();

    print('Les 7 collections Firebase ont été créées avec succès !');
  }
}