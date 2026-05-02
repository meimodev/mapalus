import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mapalus_flutter_commons/mapalus_flutter_commons.dart';
import 'package:mapalus_partner/app/modules/home/app_settings/app_settings_controller.dart';
import 'package:mapalus_partner/app/modules/home/app_settings/app_settings_state.dart';
import 'package:mapalus_partner/app/widgets/card_navigation.dart';

class AppSettingsScreen extends ConsumerWidget {
  const AppSettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final asyncState = ref.watch(appSettingsControllerProvider);
    final state = asyncState.valueOrNull;

    return ScreenWrapper(
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 400),
        child: (state?.isLoading ?? true)
            ? const Center(
                child: CircularProgressIndicator(
                color: BaseColor.primary3,
              ))
            : Column(
                children: [
                  const CardNavigation(title: 'App Settings'),
                  Expanded(
                    child: SingleChildScrollView(
                      physics: const BouncingScrollPhysics(),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Gap.h12,
                          _DeliveryFeeCard(),
                          Gap.h12,
                          _AppInfoCard(state: state),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}

class _DeliveryFeeCard extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notifier = ref.read(appSettingsControllerProvider.notifier);

    return Padding(
      padding: EdgeInsets.all(BaseSize.radiusMd),
      child: Container(
        padding: EdgeInsets.all(BaseSize.radiusMd),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(9.sp),
          color: Colors.white,
          border: Border.all(),
        ),
        child: Column(
          children: [
            _buildListItem(
              context: context,
              title: "Distance Price",
              controller: notifier.tecDistancePrice,
            ),
            _buildListItem(
              context: context,
              title: "Distance Unit",
              controller: notifier.tecDistanceUnit,
            ),
            _buildListItem(
              context: context,
              title: "Weight Price",
              controller: notifier.tecWeightPrice,
            ),
            _buildListItem(
              context: context,
              title: "Weight Unit",
              controller: notifier.tecWeightUnit,
            ),
            Gap.h12,
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              mainAxisSize: MainAxisSize.max,
              children: [
                _SaveButton(
                  text: "Save Delivery Settings ",
                  onPressed: notifier.onPressedSaveSettings,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildListItem({
    required BuildContext context,
    required String title,
    required TextEditingController controller,
    Function(String)? onTextChanged,
    bool numbersOnly = true,
    int maxLines = 1,
  }) =>
      Container(
        margin: EdgeInsets.symmetric(
          vertical: BaseSize.h6,
        ),
        padding: EdgeInsets.symmetric(
          horizontal: BaseSize.w6,
          vertical: 2,
        ),
        decoration: BoxDecoration(
          color: BaseColor.editable,
          borderRadius: BorderRadius.circular(BaseSize.radiusMd),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              controller: controller,
              maxLines: maxLines,
              autocorrect: false,
              onChanged: onTextChanged,
              keyboardType:
                  numbersOnly ? TextInputType.number : TextInputType.text,
              textInputAction: TextInputAction.next,
              style: TextStyle(
                color: BaseColor.accent,
                fontFamily: fontFamily,
                fontSize: 12.sp,
              ),
              cursorColor: BaseColor.primary3,
              decoration: InputDecoration(
                labelStyle: TextStyle(
                  fontFamily: fontFamily,
                  fontSize: 12.sp,
                  fontWeight: FontWeight.w300,
                  color: BaseColor.primaryText,
                ),
                isDense: true,
                border: InputBorder.none,
                labelText: title,
              ),
            ),
          ],
        ),
      );
}

class _SaveButton extends StatelessWidget {
  const _SaveButton({
    this.onPressed,
    required this.text,
  });

  final VoidCallback? onPressed;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: BaseColor.primary3,
      elevation: 2,
      child: InkWell(
        onTap: onPressed,
        child: Padding(
          padding: EdgeInsets.all(BaseSize.radiusMd),
          child: Center(
            child: Text(
              text,
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 12.sp,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _AppInfoCard extends StatelessWidget {
  const _AppInfoCard({required this.state});

  final AppSettingsState? state;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.all(BaseSize.radiusMd),
      child: Container(
        padding: EdgeInsets.all(BaseSize.radiusMd),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(9.sp),
          color: Colors.white,
          border: Border.all(),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              "VALID UNTIL = ${state?.lastQuery ?? ''}",
              textAlign: TextAlign.right,
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 12.sp,
              ),
            ),
            Text(
              "Verified Account = ${state?.verifiedAccountCount ?? 0}",
              style: TextStyle(
                fontSize: 12.sp,
              ),
            ),
            Text(
              "Account with order = ${state?.hadOrderCount ?? 0}",
              style: TextStyle(
                fontSize: 12.sp,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
