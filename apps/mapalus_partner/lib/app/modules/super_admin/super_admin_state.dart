import 'package:flutter/material.dart';
import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:mapalus_flutter_commons/models/models.dart';
import 'package:mapalus_flutter_commons/shared/shared.dart';

part 'super_admin_state.freezed.dart';

@freezed
abstract class SuperAdminState with _$SuperAdminState {
  const factory SuperAdminState({
    @Default([]) List<OrderApp> orders,
    @Default(true) bool loading,
    OrderStatus? filterOrderStatus,
    DateTimeRange? filterDateTimeRange,
  }) = _SuperAdminState;
}
