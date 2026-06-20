import 'dart:developer' show log;

import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mapalus_flutter_commons/mapalus_flutter_commons.dart';
import 'package:mapalus_partner/shared/app_router.dart';

import 'firebase_options.dart';

Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  log('[FCM Background Partner] Received message: ${message.messageId}');
}

Future<void> bootstrap() async {
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  // Integration tests pass --dart-define=useFirebaseEmulator=true to point
  // Auth/Firestore/Storage at the local emulator suite. Inert in shipped builds
  // (kUseFirebaseEmulator is false). See ADR-0011.
  if (kUseFirebaseEmulator) {
    await connectFirebaseEmulators();
  }

  // Debug mode → debug provider; release → Play Integrity.
  await FirebaseAppCheck.instance.activate(
    providerAndroid: kDebugMode
        ? const AndroidDebugProvider()
        : const AndroidPlayIntegrityProvider(),
  );

  await Hive.initFlutter();
  await HiveService().init();
  await Jiffy.setLocale('id');

  FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);

  await FirebaseMessaging.instance.setAutoInitEnabled(true);
  await FirebaseMessaging.instance.subscribeToTopic('mapalus_partner');

  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
}

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await bootstrap();

  runApp(const ProviderScope(child: MyApp()));
}

class MyApp extends ConsumerStatefulWidget {
  const MyApp({super.key});

  @override
  ConsumerState<MyApp> createState() => _MyAppState();
}

class _MyAppState extends ConsumerState<MyApp> {
  @override
  void initState() {
    super.initState();
    _setupNotificationTaps();
  }

  /// Routes a `new_order` notification tap to its order detail. Handles both a
  /// tap that opened the app from background and one that launched it cold.
  Future<void> _setupNotificationTaps() async {
    FirebaseMessaging.onMessageOpenedApp.listen(_handleMessage);
    final initial = await FirebaseMessaging.instance.getInitialMessage();
    if (initial != null) _handleMessage(initial);
  }

  void _handleMessage(RemoteMessage message) {
    final orderId = message.data['order_id'];
    if (orderId == null || orderId.isEmpty) return;
    ref.read(appRouterProvider).push('/order-detail', extra: orderId);
  }

  @override
  Widget build(BuildContext context) {
    final router = ref.watch(appRouterProvider);

    return ScreenUtilInit(
      designSize: const Size(360, 800),
      minTextAdapt: true,
      splitScreenMode: false,
      builder: (context, _) => MaterialApp.router(
        title: 'Mapalus Partner',
        theme: appThemeData,
        debugShowCheckedModeBanner: false,
        routerConfig: router,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: const TextScaler.linear(1.0)),
          child: child!,
        ),
      ),
    );
  }
}
