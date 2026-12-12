import 'package:flutter/material.dart';

import '../../core/theme/app_icons.dart';

class CategoryAvatar extends StatelessWidget {
  const CategoryAvatar({
    super.key,
    required this.iconName,
    required this.colorValue,
    this.size = 42,
    this.iconSize = 20,
  });

  final String iconName;
  final int colorValue;
  final double size;
  final double iconSize;

  @override
  Widget build(BuildContext context) {
    final color = Color(colorValue);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.18),
        borderRadius: BorderRadius.circular(size * 0.32),
      ),
      child: Icon(
        AppIcons.fromName(iconName),
        color: color,
        size: iconSize,
      ),
    );
  }
}
