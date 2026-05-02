import 'package:mapalus_flutter_commons/providers.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'laundry_controller.g.dart';

@riverpod
class LaundryNotifier extends _$LaundryNotifier {
  @override
  void build() {
    ref.read(userRepoProvider);
  }
}
