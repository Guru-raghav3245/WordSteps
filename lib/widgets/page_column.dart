import 'package:flutter/material.dart';

/// Max content widths (dp), so pages don't run edge to edge on iPad/tablets.
/// App bars and page backgrounds stay full width; phones are unaffected.
class PageWidth {
  static const form = 600.0; // home, settings, support
  static const content = 760.0; // lists, results, practice
}

class PageColumn extends StatelessWidget {
  const PageColumn({required this.child, this.maxWidth = PageWidth.content, super.key});

  final Widget child;
  final double maxWidth;

  @override
  Widget build(BuildContext context) => Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: maxWidth),
          child: SizedBox.expand(child: child),
        ),
      );
}
