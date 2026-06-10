import 'package:freezed_annotation/freezed_annotation.dart';

enum OrderStatus {
  @JsonValue("PLACED")
  placed,
  @JsonValue("ACCEPTED")
  accepted,
  @JsonValue("CLAIMED")
  claimed,
  @JsonValue("IN_TRANSIT")
  inTransit,
  @JsonValue("REJECTED")
  rejected,
  @JsonValue("DELIVERED")
  delivered,
  @JsonValue("FINISHED")
  finished,
  @JsonValue("CANCELED")
  canceled,
}

extension XOrderStatus on OrderStatus {
  /// An order still in flight: shown in the "Aktif" view. `rejected`,
  /// `finished`, and `canceled` are terminal and land in "Riwayat".
  /// `claimed`/`inTransit` only appear on the driver-fulfilled branch (see
  /// CONTEXT.md "Pengantaran lewat kurir") and are both in-flight.
  bool get isActive =>
      this == OrderStatus.placed ||
      this == OrderStatus.accepted ||
      this == OrderStatus.claimed ||
      this == OrderStatus.inTransit ||
      this == OrderStatus.delivered;

  /// Consumer-facing label for the lifecycle status.
  String get translate {
    switch (this) {
      case OrderStatus.placed:
        return "Menunggu konfirmasi";
      case OrderStatus.accepted:
        return "Diproses";
      case OrderStatus.claimed:
        return "Kurir ditugaskan";
      case OrderStatus.inTransit:
        return "Kurir dalam perjalanan";
      case OrderStatus.rejected:
        return "Ditolak";
      case OrderStatus.delivered:
        return "Diantar";
      case OrderStatus.finished:
        return "Selesai";
      case OrderStatus.canceled:
        return "Dibatalkan";
    }
  }
}

/// How a food/laundry order is delivered. The merchant chooses at accept time.
/// `needsDriver` orders enter the kurir pool and carry the `claimed`/`inTransit`
/// statuses; `selfDeliver` keeps the legacy `accepted → delivered` hop.
enum FulfillmentType {
  @JsonValue("SELF_DELIVER")
  selfDeliver,
  @JsonValue("NEEDS_DRIVER")
  needsDriver,
}

/// Vetting state of a kurir (Driver). A self-registered driver starts `pending`
/// and cannot see the pool or claim until an admin moves it to `approved`.
enum DriverStatus {
  @JsonValue("PENDING")
  pending,
  @JsonValue("APPROVED")
  approved,
  @JsonValue("SUSPENDED")
  suspended,
}

extension XDriverStatus on DriverStatus {
  bool get canClaim => this == DriverStatus.approved;

  String get translate {
    switch (this) {
      case DriverStatus.pending:
        return "Menunggu verifikasi";
      case DriverStatus.approved:
        return "Terverifikasi";
      case DriverStatus.suspended:
        return "Ditangguhkan";
    }
  }
}

enum ProductStatus {
  @JsonValue("AVAILABLE")
  available,
  @JsonValue("UNAVAILABLE")
  unavailable,
}

extension XProductStatus on ProductStatus {
  bool get isAvailable => this == ProductStatus.available;

  String get translate {
    switch (this) {
      case ProductStatus.available:
        return "Tersedia";
      case ProductStatus.unavailable:
        return "Tidak Tersedia";
    }
  }
}

enum ProductType {
  @JsonValue("FOOD")
  food,
  @JsonValue("GROCERY")
  grocery,
  @JsonValue("LAUNDRY")
  laundry,
}

extension XProductType on ProductType {
  String get translate {
    switch (this) {
      case ProductType.food:
        return "Makanan";
      case ProductType.grocery:
        return "Bahan Makanan";
      case ProductType.laundry:
        return "Laundri";
    }
  }
}

enum ProductUnit {
  @JsonValue("SERVE")
  serve,
  @JsonValue("KILOGRAM")
  kilogram,
}

extension XProductUnit on ProductUnit {
  String get translate {
    switch (this) {
      case ProductUnit.serve:
        return "Porsi";
      case ProductUnit.kilogram:
        return "Kilogram";
    }
  }
}

enum PaymentMethod {
  @JsonValue("CASH")
  cash,
  @JsonValue("TRANSFER")
  transfer,
}

enum CardSigningState { oneTimePassword, confirmCode, notRegistered }

enum DeliveryStatus {
  @JsonValue("PLACED")
  placed,
  @JsonValue("PICKED")
  picked,
  @JsonValue("DELIVERED")
  delivered,
  @JsonValue("CANCELED")
  canceled,
}

enum PaymentStatus {
  @JsonValue("PLACED")
  placed,
  @JsonValue("PAID")
  delivered,
  @JsonValue("EXPIRED")
  expired,
  @JsonValue("CANCELED")
  canceled,
}

enum StreamDataWrapperOperation { create, read, update, delete }

enum DeliveryTimeName {
  @JsonValue("NOW")
  now,
  @JsonValue("MORNING")
  morning,
  @JsonValue("NOON")
  noon,
  @JsonValue("AFTERNOON")
  afternoon,
}

extension XDeliveryTimeName on DeliveryTimeName {
  String get translate {
    switch (this) {
      case DeliveryTimeName.now:
        return "Sekarang";
      case DeliveryTimeName.morning:
        return "Pagi";
      case DeliveryTimeName.noon:
        return "Siang";
      case DeliveryTimeName.afternoon:
        return "Sore";
    }
  }
}
