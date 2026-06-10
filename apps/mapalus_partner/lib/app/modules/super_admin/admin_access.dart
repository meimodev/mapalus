import 'package:mapalus_flutter_commons/mapalus_flutter_commons.dart';

/// Hardcoded super-admin allowlist. Admins are matched by their authenticated
/// phone number (E.164). This is a deliberate client-side gate for now; a
/// server-authoritative role/rules system is future scope when the super_admin
/// module is rebuilt.
const List<String> kAdminPhones = <String>[
  // TODO(admin): replace with real admin phone numbers in E.164 form.
  '+6281234567890',
];

/// Whether the currently signed-in account is a super-admin.
bool isCurrentAccountAdmin() {
  final phone = FirebaseAuth.instance.currentUser?.phoneNumber;
  if (phone == null) return false;
  return kAdminPhones.contains(phone);
}
