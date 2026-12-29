import 'package:flutter/material.dart';
import 'package:mapalus_flutter_commons/mapalus_flutter_commons.dart';

/// Opens [location] in Google Maps.
class MapButton extends StatelessWidget {
  const MapButton(this.location, {super.key});

  final Location location;

  @override
  Widget build(BuildContext context) {
    // Both are 0 once the customer has deleted the account.
    if (location.latitude == 0 && location.longitude == 0) {
      return const SizedBox.shrink();
    }
    return IconButton(
      tooltip: 'Buka di peta',
      onPressed: () => launchUrl(
        Uri.https('www.google.com', '/maps/search/', {
          'api': '1',
          'query':
              '${location.latitude},'
              '${location.longitude}',
        }),
        mode: LaunchMode.externalApplication,
      ),
      icon: Icon(Icons.directions_outlined, color: context.colors.brandInk),
    );
  }
}
