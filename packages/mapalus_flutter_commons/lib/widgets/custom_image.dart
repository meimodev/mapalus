import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:mapalus_flutter_commons/shared/theme/theme.dart';
import 'package:mapalus_flutter_commons/widgets/mapalus_ds/m_loading.dart';

class CustomImage extends StatelessWidget {
  const CustomImage({
    super.key,
    required this.imageUrl,
    this.assetPath,
    this.fit,
  });

  final String imageUrl;
  final String? assetPath;
  final BoxFit? fit;

  @override
  Widget build(BuildContext context) {
    if (imageUrl.isEmpty || !imageUrl.contains("http")) {
      return _buildInvalidUrl(context);
    }

    if (assetPath != null) {
      return Image.asset(assetPath!, fit: fit ?? BoxFit.cover);
    }

    return SizedBox.expand(
      child: CachedNetworkImage(
        imageUrl: imageUrl,
        fadeInDuration: const Duration(milliseconds: 400),
        fit: fit ?? BoxFit.cover,
        placeholder: (_, _) => const Center(child: MLoading(size: 32)),
        errorWidget: (context, _, _) => Container(
          color: context.colors.surface,
          child: Center(
            child: SvgPicture.asset(
              'assets/images/mapalus.svg',
              colorFilter: ColorFilter.mode(
                context.colors.brandInk,
                BlendMode.srcIn,
              ),
              width: BaseSize.w64,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildInvalidUrl(BuildContext context) {
    return Container(
      width: BaseSize.w32,
      height: BaseSize.w32,
      decoration: const BoxDecoration(
        color: Colors.transparent,
        shape: BoxShape.circle,
      ),
      child: Center(
        child: Icon(
          Icons.photo,
          size: BaseSize.customRadius(30),
          color: context.colors.brandInk,
        ),
      ),
    );
  }
}
