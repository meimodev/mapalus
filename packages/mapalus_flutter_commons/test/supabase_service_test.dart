import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:mapalus_flutter_commons/services/services.dart';
import 'package:mapalus_flutter_commons/shared/shared.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show SupabaseClient;

void main() {
  test('a server function gets its values, and says why it refuses', () async {
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    addTearDown(() => server.close(force: true));
    Object? sent;
    server.listen((request) async {
      sent = jsonDecode(await utf8.decodeStream(request));
      request.response
        ..statusCode = 400
        ..headers.contentType = ContentType.json
        ..write(jsonEncode({'error': 'phone_taken'}));
      await request.response.close();
    });
    final client = SupabaseClient('http://127.0.0.1:${server.port}', 'key');
    addTearDown(client.dispose);
    final db = SupabaseService(
      client,
      logger: LoggingService(
        minimumLevel: LogLevel.error,
      ).logger(LogCategory.general),
    );

    Matcher fails(String code) =>
        throwsA(isA<AppException>().having((e) => e.code, 'code', code));
    await expectLater(
      db.invoke('change-phone', {'phone': '+62812'}),
      fails('phone_taken'),
    );
    expect(sent, {'phone': '+62812'});

    await server.close(force: true);
    await expectLater(db.invoke('change-phone'), fails('network'));
  });
}
