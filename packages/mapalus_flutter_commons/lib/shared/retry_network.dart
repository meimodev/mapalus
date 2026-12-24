import 'package:mapalus_flutter_commons/shared/app_exception.dart';

/// For `ProviderScope(retry: ...)` in every app. Riverpod would otherwise retry each failed load ten
/// times and show a spinner meanwhile, even when the answer can only be "no".
Duration? retryNetwork(int retryCount, Object error) =>
    retryCount < 2 && error is AppException && error.code == 'network'
    ? const Duration(seconds: 1)
    : null;
