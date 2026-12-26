import 'package:mapalus_flutter_commons/models/models.dart';
import 'package:mapalus_flutter_commons/repos/repos.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'delivery_location_controller.g.dart';

/// Where the order goes, shared by every step of one visit to the ordering flow.
@riverpod
class DeliveryLocationNotifier extends _$DeliveryLocationNotifier {
  @override
  Location? build() => null;

  void pick(Location location) => state = location;

  /// Starts at the phone, unless the customer has picked a place by the time its address
  /// is known.
  Future<void> startAt(Location device) async {
    final place = await LocationRepo.instance.addressAt(
      device.latitude,
      device.longitude,
    );
    if (ref.mounted && state == null) state = device.copyWith(place: place);
  }
}
