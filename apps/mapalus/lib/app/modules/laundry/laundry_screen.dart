import 'package:flutter/material.dart';
import 'package:mapalus_flutter_commons/shared/shared.dart';
import 'package:mapalus_flutter_commons/widgets/widgets.dart';

class LaundryScreen extends StatelessWidget {
  const LaundryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ScreenWrapper(
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: BaseSize.w12,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.max,
          children: [
            Text(
              'MAPALUS',
              style: BaseTypography.displayLarge.bold.toPrimary,
            ),
            Gap.h12,
            Text(
              'Karena laundry punya orang, makanya tim mapalus perlu waktu untuk belajar dlu ya bro',
              textAlign: TextAlign.center,
              style: BaseTypography.displaySmall,
            ),
            Gap.h24,
            Text(
              'Tunggu layanan antar jemput laundry langsung dari aplikasi ya guys yaaaaa',
              textAlign: TextAlign.center,
              style: BaseTypography.displaySmall,
            ),
            Gap.h48,
            ButtonWidget(
              text: 'Kembali',
              backgroundColor: BaseColor.accent,
              textStyle: BaseTypography.bodyMedium.toPrimary,
              onPressed: () {
                Navigator.pop(context);
              },
            ),
          ],
        ),
      ),
    );
  }
}
