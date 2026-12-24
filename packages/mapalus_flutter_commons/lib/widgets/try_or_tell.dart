import 'package:flutter/material.dart';
import 'package:mapalus_flutter_commons/shared/app_exception.dart';

/// Runs a save or a send. If it fails, tells the user why and returns false.
Future<bool> tryOrTell(
  BuildContext context,
  Future<void> Function() action,
) async {
  final messenger = ScaffoldMessenger.of(context);
  try {
    await action();
    return true;
  } catch (e) {
    messenger.showSnackBar(SnackBar(content: Text(AppException.messageOf(e))));
    return false;
  }
}
