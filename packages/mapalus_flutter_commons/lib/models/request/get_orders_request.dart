import 'package:flutter/material.dart';
import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:mapalus_flutter_commons/models/models.dart';
import 'package:mapalus_flutter_commons/shared/enums.dart';

part 'get_orders_request.freezed.dart';

@freezed
abstract class GetOrdersRequest with _$GetOrdersRequest {
  const factory GetOrdersRequest({
    DateTimeRange? dateRange,
    UserApp? userApp,
    String? partnerId,
    String? driverId,

    /// Empty for every status.
    @Default(<OrderStatus>{}) Set<OrderStatus> statuses,

    /// The newest ones only; 0 for all.
    @Default(0) int limit,
  }) = _GetOrdersRequest;
}
