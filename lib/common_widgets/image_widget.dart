import 'package:cached_network_image/cached_network_image.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ride_sharing_user_app/core/widgets/app_image.dart';
import 'package:ride_sharing_user_app/util/images.dart';

class ImageWidget extends StatelessWidget {
  final String image;
  final double? height;
  final double? width;
  final BoxFit? fit;
  final String? placeholder;
  final double radius;
  const ImageWidget({super.key, required this.image, this.height, this.width, this.fit = BoxFit.cover, this.placeholder = Images.placeholder, this.radius = 0});

  @override
  Widget build(BuildContext context) {
    // Decode the image near its on-screen size instead of full resolution. BoxFit.cover crops, so
    // the decode width must also cover the box height for wide images: it uses twice the larger
    // side, which stays sharp for images up to 2:1 wider than the box (never upscaled).
    final bool isCover = (fit ?? BoxFit.cover) == BoxFit.cover;
    final double? coverSide = (height != null && height!.isFinite && height! > (width ?? 0)) ? height : width;
    final double? decodeWidth = isCover ? (coverSide == null ? null : coverSide * 2) : width;
    final int? memCacheWidth = (width != null && width!.isFinite && width! > 0 && decodeWidth != null && decodeWidth.isFinite)
        ? (decodeWidth * MediaQuery.devicePixelRatioOf(context)).round() : null;

    return ClipRRect(borderRadius: BorderRadius.circular(radius),
      child: CachedNetworkImage(
        placeholder: (context, url) => AppImage(placeholder?? Images.placeholder, height: height, width: width, fit: fit?? BoxFit.cover),
        imageUrl: image, fit: fit?? BoxFit.cover,
        height: height,width: width,
        memCacheWidth: memCacheWidth,
        errorWidget: (c, o, s) => AppImage(placeholder?? Images.placeholder, height: height, width: width, fit: fit?? BoxFit.cover),
      ),
    );
  }
}
