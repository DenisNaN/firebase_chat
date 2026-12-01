import 'package:chat_with_firebase/core/services/hive_client.dart';
import 'package:chat_with_firebase/core/services/messaging_service.dart';
import 'package:chat_with_firebase/core/services/presence_service.dart';
import 'package:chat_with_firebase/features/auth/data/repositories/auth_repository_impl.dart';
import 'package:chat_with_firebase/features/auth/domain/repositories/auth_repository.dart';
import 'package:chat_with_firebase/features/chat/data/repositories/chat_repository_impl.dart';
import 'package:chat_with_firebase/features/chat/domain/repositories/chat_repository.dart';
import 'package:chat_with_firebase/features/contacts/data/repositories/contacts_repository_impl.dart';
import 'package:chat_with_firebase/features/contacts/domain/repositories/contacts_repository.dart';
import 'package:chat_with_firebase/firebase_options.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:get_it/get_it.dart';

/// GetIt instance
final GetIt getIt = GetIt.instance;

/// Initialize application dependencies
Future<void> initDependencies() async {
  await dotenv.load(fileName: '.env.dev');
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  FlutterError.onError = (errorDetails) {
    FirebaseCrashlytics.instance.recordFlutterFatalError(errorDetails);
  };
  PlatformDispatcher.instance.onError = (error, stack) {
    FirebaseCrashlytics.instance.recordError(error, stack, fatal: true);
    return true;
  };

  final FirebaseFirestore firestore = FirebaseFirestore.instance;
  firestore.settings = const Settings(
    persistenceEnabled: true,
    cacheSizeBytes: Settings.CACHE_SIZE_UNLIMITED,
  );
  final FirebaseAuth firebaseAuth = FirebaseAuth.instance;
  final FirebaseStorage storage = FirebaseStorage.instance;
  final FirebaseDatabase realtimeDb = FirebaseDatabase.instance;
  getIt.registerSingleton<FirebaseFirestore>(firestore);
  getIt.registerSingleton<FirebaseAuth>(firebaseAuth);
  getIt.registerSingleton<FirebaseStorage>(storage);
  getIt.registerSingleton<FirebaseDatabase>(realtimeDb);

  final FirebaseMessaging firebaseMessaging = FirebaseMessaging.instance;
  final messagingService = MessagingService(
    fcm: firebaseMessaging,
    firestore: firestore,
    auth: firebaseAuth,
  );
  getIt.registerSingleton<MessagingService>(messagingService);

  PresenceService().init();

  final authRepo = AuthRepositoryImpl(
    firebaseAuth: firebaseAuth,
    firestore: firestore,
    storage: storage,
  );
  getIt.registerSingleton<AuthRepository>(authRepo);

  final chatRepository = ChatRepositoryImpl(
    firestore: firestore,
    firebaseAuth: firebaseAuth,
  );
  final contactsRepository = ContactsRepositoryImpl(firestore: firestore);
  getIt.registerSingleton<ChatRepository>(chatRepository);
  getIt.registerSingleton<ContactsRepository>(contactsRepository);

  final HiveClient hiveClient = HiveClient();
  await hiveClient.init();
  getIt.registerSingleton<HiveClient>(hiveClient);
}
