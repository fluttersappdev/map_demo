// lib/core/theme/glassmorphism.dart
import 'package:flutter/material.dart';

class GlassMorphism extends StatelessWidget {
  final Widget child;
  final double borderRadius;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry margin;

  const GlassMorphism({
    Key? key,
    required this.child,
    this.borderRadius = 12.0,
    this.padding = const EdgeInsets.all(16),
    this.margin = EdgeInsets.zero,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(borderRadius),
      child: Container(
        margin: margin,
        padding: padding,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(borderRadius),
          color: Colors.white, // Set to solid white
          // Removed: border, boxShadow, and opacity for a non-glass look
        ),
        child: child,
      ),
    );
  }
}