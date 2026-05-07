import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:mapalus_flutter_commons/mapalus_flutter_commons.dart';

part 'dashboard_state.freezed.dart';

@freezed
abstract class DashboardData with _$DashboardData {
  const factory DashboardData({
    required Partner? partner,
    @Default(0) int totalOrders,
    @Default(0) int completedOrders,
    @Default(0) int pendingOrders,
    @Default(0) double revenue,
  }) = _DashboardData;
}
