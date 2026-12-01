import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:firebase_core/firebase_core.dart' hide FirebaseService;
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:get_it/get_it.dart';

import 'firebase_options.dart';
import 'features/data/services/firebase/create_firebase_collections.dart';
import 'features/data/services/db_service.dart';
import 'features/data/services/firebase/firebase_service.dart';

final getIt = GetIt.instance;

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await dotenv.load(fileName: ".env");

  // Initialisation Supabase
  await Supabase.initialize(
    url: dotenv.env['supabase_url']!,
    anonKey: dotenv.env['supabase_key']!,
  );

  // Initialisation Firebase
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  // Enregistrement du service Firebase
  if (!getIt.isRegistered<DbService>()) {
    getIt.registerSingleton<DbService>(
      FirebaseService(
        firebaseAuth: FirebaseAuth.instance,
        firestore: FirebaseFirestore.instance,
      ),
    );
  }

  // Création des collections
  await CreateFirebaseCollections.create();

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  Future<String> testSupabase() async {
    try {
      await Supabase.instance.client
          .from('profiles')
          .select('id')
          .limit(1);
      return 'Connexion Supabase réussie !';
    } catch (e) {
      return 'Erreur Supabase : $e';
    }
  }

  Future<String> testFirebase() async {
    try {
      await FirebaseFirestore.instance
          .collection('profiles')
          .limit(1)
          .get();
      return 'Connexion Firebase réussie !';
    } catch (e) {
      return 'Erreur Firebase : $e';
    }
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      home: Scaffold(
        appBar: AppBar(title: const Text('Wind Energy')),
        body: Center(
          child: FutureBuilder<List<String>>(
            future: Future.wait([
              testSupabase(),
              testFirebase(),
            ]),
            builder: (context, snapshot) {
              if (snapshot.connectionState != ConnectionState.done) {
                return const CircularProgressIndicator();
              }

              if (snapshot.hasError) {
                return Text('Erreur : ${snapshot.error}');
              }

              return Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(snapshot.data![0]),
                  const SizedBox(height: 20),
                  Text(snapshot.data![1]),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}