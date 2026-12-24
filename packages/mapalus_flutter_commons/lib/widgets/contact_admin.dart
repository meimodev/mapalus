import 'package:mapalus_flutter_commons/repos/repos.dart';
import 'package:url_launcher/url_launcher.dart';

/// Opens a WhatsApp chat with Mapalus, or its web page where WhatsApp is not installed.
Future<void> contactAdmin() =>
    launchUrl(AppRepo.contactUrl, mode: LaunchMode.externalApplication);
