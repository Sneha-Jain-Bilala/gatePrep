import 'package:flutter/material.dart';

enum ScreenSizeClass { mobile, tablet, desktop }

/// Shared responsive breakpoints and adaptive layout helpers for
/// mobile (<600), tablet (600-1023), and desktop (>=1024).
class ResponsiveLayout {
  ResponsiveLayout._();

  static const double tabletBreakpoint = 600;
  static const double desktopBreakpoint = 1024;
  static const double maxContentWidth = 1160;

  static ScreenSizeClass of(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    if (width >= desktopBreakpoint) return ScreenSizeClass.desktop;
    if (width >= tabletBreakpoint) return ScreenSizeClass.tablet;
    return ScreenSizeClass.mobile;
  }

  static bool isMobile(BuildContext context) =>
      MediaQuery.sizeOf(context).width < tabletBreakpoint;

  static bool isTablet(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    return width >= tabletBreakpoint && width < desktopBreakpoint;
  }

  static bool isDesktop(BuildContext context) =>
      MediaQuery.sizeOf(context).width >= desktopBreakpoint;

  static EdgeInsets pagePadding(BuildContext context) {
    switch (of(context)) {
      case ScreenSizeClass.desktop:
        return const EdgeInsets.fromLTRB(28, 20, 28, 32);
      case ScreenSizeClass.tablet:
        return const EdgeInsets.fromLTRB(20, 16, 20, 28);
      case ScreenSizeClass.mobile:
        return const EdgeInsets.fromLTRB(16, 12, 16, 24);
    }
  }

  /// Shows a modal bottom sheet on mobile and a centered dialog on tablet/desktop.
  static Future<T?> showAdaptiveSheetOrDialog<T>({
    required BuildContext context,
    required WidgetBuilder builder,
    double maxDialogWidth = 540,
  }) {
    if (isMobile(context)) {
      return showModalBottomSheet<T>(
        context: context,
        isScrollControlled: true,
        showDragHandle: true,
        builder: builder,
      );
    }
    return showDialog<T>(
      context: context,
      builder: (dialogContext) => Dialog(
        insetPadding: const EdgeInsets.all(24),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: maxDialogWidth),
          child: builder(dialogContext),
        ),
      ),
    );
  }
}

/// Centers content cleanly on wide desktop screens while remaining full-width on mobile.
class ResponsiveCenter extends StatelessWidget {
  const ResponsiveCenter({
    super.key,
    required this.child,
    this.maxWidth = ResponsiveLayout.maxContentWidth,
  });

  final Widget child;
  final double maxWidth;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: child,
      ),
    );
  }
}

/// Renders [left] and [right] side-by-side above [breakpoint] and stacked below it.
class ResponsiveSplitRow extends StatelessWidget {
  const ResponsiveSplitRow({
    super.key,
    required this.left,
    required this.right,
    this.breakpoint = 900,
    this.spacing = 16,
    this.leftFlex = 1,
    this.rightFlex = 1,
  });

  final Widget left;
  final Widget right;
  final double breakpoint;
  final double spacing;
  final int leftFlex;
  final int rightFlex;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth >= breakpoint) {
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(flex: leftFlex, child: left),
              SizedBox(width: spacing),
              Expanded(flex: rightFlex, child: right),
            ],
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            left,
            SizedBox(height: spacing),
            right,
          ],
        );
      },
    );
  }
}
