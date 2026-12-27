import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
// GoogleFonts is re-exported by the commons barrel.
import 'package:mapalus_flutter_commons/mapalus_flutter_commons.dart';
import 'package:mapalus_flutter_commons/testing.dart';

/// Shared harness for hub-screen golden tests.
///
/// Goldens are rendered at the app's 360×800 design size, dark unless [expectGoldens] says so. Callers
/// wrap [goldenApp] in their own `ProviderScope` (with any provider overrides)
/// — riverpod 3 doesn't publicly export the `Override` type, so the scope is
/// built at the call site where the override list is inferred.
///
/// [useOfflineHttp] makes runs deterministic: it 404s every request, so no
/// network image or font can flake. [loadGoldenFonts] loads the bundled fonts,
/// so text shows its real letters; icons show as boxes.

const Size kGoldenSurface = Size(360, 800);

/// Wraps [screen] in the app's ScreenUtil + theme shell. Wrap the result
/// in a `ProviderScope` at the call site.
Widget goldenApp(Widget screen, {Size designSize = kGoldenSurface}) {
  return ScreenUtilInit(
    designSize: designSize,
    // builder (not child): defers reading the themes — which call `.sp` —
    // until after ScreenUtil is initialised.
    builder: (context, _) => ValueListenableBuilder(
      valueListenable: goldenMode,
      builder: (_, mode, _) => MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: appLightTheme,
        darkTheme: appDarkTheme,
        themeMode: mode,
        home: screen,
      ),
    ),
  );
}

/// Pins the test surface to a phone viewport at 1.0 DPR and registers teardown.
Future<void> setGoldenSurface(
  WidgetTester tester, {
  Size surfaceSize = kGoldenSurface,
}) async {
  await tester.binding.setSurfaceSize(surfaceSize);
  tester.view.physicalSize = surfaceSize;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  addTearDown(() => tester.binding.setSurfaceSize(null));
}

/// Lets google_fonts finish loading the bundled TTFs from the asset bundle
/// before a golden is captured. Call after `pumpWidget`, before `expectLater`.
/// [settle] uses `pumpAndSettle`; pass false for screens that contain a
/// perpetual animation (e.g. a looping shimmer/empty-state) where
/// `pumpAndSettle` would never return — then a bounded pump is used instead.
Future<void> loadGoldenFonts(WidgetTester tester, {bool settle = true}) async {
  await tester.runAsync(() async {
    await GoogleFonts.pendingFonts();
  });
  if (settle) {
    await tester.pumpAndSettle();
  } else {
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
  }
}

/// Installs the offline HTTP layer for the whole test file, and forgives tiny drawing differences.
void useOfflineHttp() {
  setUpAll(() {
    // Never hit the network for fonts — fall back deterministically instead.
    GoogleFonts.config.allowRuntimeFetching = false;
    HttpOverrides.global = _OfflineHttpOverrides();
    allowSmallGoldenDifference();
  });
  tearDownAll(() => HttpOverrides.global = null);
}

class _OfflineHttpOverrides extends HttpOverrides {
  @override
  HttpClient createHttpClient(SecurityContext? context) => _OfflineHttpClient();
}

/// Minimal client whose requests resolve to an empty 404 — enough for
/// google_fonts and NetworkImage to fall back cleanly.
class _OfflineHttpClient implements HttpClient {
  @override
  bool autoUncompress = true;
  @override
  Duration? connectionTimeout;
  @override
  Duration idleTimeout = const Duration(seconds: 15);
  @override
  int? maxConnectionsPerHost;
  @override
  String? userAgent;

  @override
  Future<HttpClientRequest> openUrl(String method, Uri url) async =>
      _OfflineHttpClientRequest();

  @override
  noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _OfflineHttpClientRequest implements HttpClientRequest {
  @override
  final HttpHeaders headers = _OfflineHttpHeaders();

  @override
  Future<HttpClientResponse> close() async => _OfflineHttpClientResponse();

  @override
  Future<HttpClientResponse> get done => close();

  @override
  noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _OfflineHttpClientResponse implements HttpClientResponse {
  @override
  int statusCode = 404;
  @override
  int get contentLength => 0;
  @override
  HttpHeaders get headers => _OfflineHttpHeaders();
  @override
  HttpClientResponseCompressionState get compressionState =>
      HttpClientResponseCompressionState.notCompressed;

  @override
  StreamSubscription<List<int>> listen(
    void Function(List<int> event)? onData, {
    Function? onError,
    void Function()? onDone,
    bool? cancelOnError,
  }) {
    return const Stream<List<int>>.empty().listen(
      onData,
      onError: onError,
      onDone: onDone,
      cancelOnError: cancelOnError,
    );
  }

  @override
  noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _OfflineHttpHeaders implements HttpHeaders {
  @override
  noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
