import 'package:flutter/material.dart';

import 'package:sipup_app/utilities/assets_path/assets_path.dart';
import 'package:sipup_app/utilities/colors_path/colors_path.dart';

/// SipUp logo with a safe fallback (never shows an empty box).
class AppLogo extends StatelessWidget {
  final double width;
  final double height;

  const AppLogo({super.key, required this.width, required this.height});

  /// Call once early (splash) so the logo is decoded before first paint.
  static Future<void> precache(BuildContext context) =>
      precacheImage(const AssetImage(ImagePath.logo), context);

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      ImagePath.logo,
      width: width,
      height: height,
      fit: BoxFit.contain,
      gaplessPlayback: true,
      errorBuilder: (_, __, ___) => SizedBox(
        width: width,
        height: height,
        child: FittedBox(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: const [
              Icon(Icons.water_drop, color: ColorsPath.primary, size: 64),
              Text(
                'SipUp',
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.w800,
                  color: ColorsPath.textPrimary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
