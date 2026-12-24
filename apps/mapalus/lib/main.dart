import 'dart:async';

import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mapalus/shared/app_router.dart';
import 'package:mapalus/shared/routes.dart';
import 'package:mapalus_flutter_commons/mapalus_flutter_commons.dart';

import 'firebase_options.dart';

Future<void> bootstrap() async {
  final log = LoggingService().logger(LogCategory.general);

  await HiveService().init();
  log.info('HiveService.init');

  // First-run onboarding flag — opened before runApp so the router redirect
  // resolves synchronously on cold start (REVAMP_PLAN Iter 6).
  await Hive.openBox<bool>('onboarding');
  log.info('onboarding box opened');

  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  log.info('Firebase.initializeApp');

  await initSupabase();
  log.info('initSupabase');

  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);

  await FirebaseAppCheck.instance.activate(
    providerAndroid: const AndroidPlayIntegrityProvider(),
  );
  log.info('FirebaseAppCheck.activate');

  await Jiffy.setLocale('id');
}

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await bootstrap();

  runApp(const ProviderScope(retry: retryNetwork, child: MyApp()));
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
    ref.read(pushServiceProvider)
      ..followLogin('consumer')
      ..listen(_openNotification);
  }

  /// Opens the notification's order, or the list of notifications if it cannot be read.
  Future<void> _openNotification(Map<String, dynamic> data) async {
    final orderId = data['order_id'];
    if (orderId is! String || orderId.isEmpty) return;
    final router = ref.read(appRouterProvider);
    try {
      final order = await ref
          .read(orderRepoProvider)
          .readOrderDetailStream(orderId)
          .first;
      unawaited(router.pushNamed(Routes.orderDetail, extra: order));
    } catch (_) {
      unawaited(router.pushNamed(Routes.notifications));
    }
  }

  @override
  Widget build(BuildContext context) {
    final router = ref.watch(appRouterProvider);

    return ScreenUtilInit(
      designSize: const Size(360, 800),
      minTextAdapt: true,
      splitScreenMode: false,
      builder: (context, _) => MaterialApp.router(
        title: 'Mapalus',
        theme: appThemeData,
        debugShowCheckedModeBanner: false,
        routerConfig: router,
        builder: (context, child) {
          return MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: const TextScaler.linear(1.0)),
            child: child!,
          );
        },
      ),
    );
  }
}
