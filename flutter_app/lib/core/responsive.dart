import 'package:flutter/material.dart';

class Responsive {
  Responsive._();

  static bool isLarge(BuildContext context) {
    return MediaQuery.of(context).size.width >= 700;
  }

  static EdgeInsetsGeometry safePadding(BuildContext context) {
    final padding = MediaQuery.of(context).padding;
    return EdgeInsets.only(
      left: padding.left + 16,
      right: padding.right + 16,
      top: padding.top + 16,
      bottom: padding.bottom + 16,
    );
  }
}
