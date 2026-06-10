import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:mapalus_flutter_commons/models/models.dart';
import 'package:mapalus_flutter_commons/services/logging_service.dart';

class NotificationService {
  final ScopedLogger _log;

  NotificationService({required ScopedLogger logger}) : _log = logger;

  Future<String?> postNotification(PostNotificationRequest req) async {
    return await buildNotification(req);
  }

  static const _baseUrl =
      'https://sendpushnotification-npbv7h5k5q-uc.a.run.app';

  Future<String?> buildNotification(PostNotificationRequest req) async {
    final response = await _log.timed(
      'sendNotification dest=${req.destination}',
      () => http.post(
        Uri.parse(_baseUrl),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'data': {
            'destination': req.destination,
            'title': req.title,
            'body': req.body,
            ...req.data,
          },
        }),
      ),
    );

    if (response == null) return 'local error: request failed';

    if (response.statusCode == 200) {
      return null;
    } else {
      _log.warning(
        'sendNotification',
        'status=${response.statusCode} body=${response.body}',
      );
      return 'fcm response error: ${response.statusCode}';
    }
  }
}
