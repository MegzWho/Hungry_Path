import 'package:flutter/material.dart';

abstract final class AppSpacing {
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 16;
  static const double lg = 24;
  static const double xl = 32;
  static const double xxl = 48;

  static const EdgeInsets screenPadding = EdgeInsets.all(md);
  static const EdgeInsets screenPaddingHorizontal = EdgeInsets.symmetric(
    horizontal: md,
  );

  static const EdgeInsets cardPadding = EdgeInsets.all(md);
  static const EdgeInsets cardPaddingCompact = EdgeInsets.all(sm);

  static const EdgeInsets listItemPadding = EdgeInsets.symmetric(
    horizontal: md,
    vertical: sm,
  );

  static const EdgeInsets buttonPadding = EdgeInsets.symmetric(
    horizontal: md,
    vertical: sm + xs,
  );

  static const EdgeInsets dialogPadding = EdgeInsets.all(lg);

  static const double cardGap = sm;
  static const double sectionGap = lg;
  static const double screenGap = xl;

  static const double iconSize = 24;
  static const double iconSizeSmall = 20;
  static const double iconSizeLarge = 32;

  static const double borderRadius = 8;
  static const double borderRadiusSmall = 4;
  static const double borderRadiusLarge = 16;
  static const double borderRadiusCircular = 999;

  static const SizedBox verticalXs = SizedBox(height: xs);
  static const SizedBox verticalSm = SizedBox(height: sm);
  static const SizedBox verticalMd = SizedBox(height: md);
  static const SizedBox verticalLg = SizedBox(height: lg);
  static const SizedBox verticalXl = SizedBox(height: xl);

  static const SizedBox horizontalXs = SizedBox(width: xs);
  static const SizedBox horizontalSm = SizedBox(width: sm);
  static const SizedBox horizontalMd = SizedBox(width: md);
  static const SizedBox horizontalLg = SizedBox(width: lg);
  static const SizedBox horizontalXl = SizedBox(width: xl);
}

abstract final class AppInteraction {
  static const double minTouchTarget = 48;
  static const double iconButtonSize = 44;
  static const double smallIconButtonSize = 36;
  static const double fabSize = 56;
  static const double miniFabSize = 40;
}
