import 'package:flutter/material.dart';
import 'package:mapalus_flutter_commons/mapalus_flutter_commons.dart';

class ImageWrapperWidget extends StatelessWidget {
  const ImageWrapperWidget({
    super.key,
    required this.imageUrl,
  });

  final String imageUrl;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: BaseSize.customWidth(76),
      height: BaseSize.customWidth(76),
      decoration: BoxDecoration(
        color: BaseColor.secondaryText.withValues(alpha: .5),
        borderRadius: BorderRadius.circular(
          BaseSize.roundnessMedium,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: CachedNetworkImage(
        imageUrl: imageUrl,
        fit: BoxFit.cover,
        placeholder: (context, url) => const Center(
          child: SizedBox(
            width: 24,
            height: 24,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
        ),
        errorWidget: (context, url, error) => const Icon(
          Icons.image_not_supported_outlined,
          size: 32,
        ),
      ),
    );
  }
}
