import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_colors.dart';

/// Standardized AppBar supporting both Dark Emerald shell tabs and Light pushed routes.
class FasalAppBar extends StatelessWidget implements PreferredSizeWidget {
  const FasalAppBar._({
    super.key,
    required this.isShell,
    this.title,
    this.titleWidget,
    this.actions,
    this.leading,
    this.onBack,
    this.showBack = false,
  });

  /// Dark-green top bar with white title and icons for main shell tabs.
  factory FasalAppBar.shell({
    Key? key,
    String? title,
    Widget? titleWidget,
    List<Widget>? actions,
    Widget? leading,
  }) {
    return FasalAppBar._(
      key: key,
      isShell: true,
      title: title,
      titleWidget: titleWidget,
      actions: actions,
      leading: leading,
    );
  }

  /// Light warm cream/white top bar with dark title and back arrow for pushed routes.
  factory FasalAppBar.light({
    Key? key,
    String? title,
    Widget? titleWidget,
    List<Widget>? actions,
    VoidCallback? onBack,
    bool showBack = true,
  }) {
    return FasalAppBar._(
      key: key,
      isShell: false,
      title: title,
      titleWidget: titleWidget,
      actions: actions,
      onBack: onBack,
      showBack: showBack,
    );
  }

  final bool isShell;
  final String? title;
  final Widget? titleWidget;
  final List<Widget>? actions;
  final Widget? leading;
  final VoidCallback? onBack;
  final bool showBack;

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final bgColor = isShell ? AppColors.primary : AppColors.background;
    final fgColor = isShell ? Colors.white : AppColors.textPrimary;

    final effectiveLeading = leading ??
        (!isShell && showBack
            ? IconButton(
                onPressed: onBack ??
                    () {
                      if (context.canPop()) {
                        context.pop();
                      }
                    },
                icon: const BackButtonIcon(),
              )
            : null);

    return AppBar(
      backgroundColor: bgColor,
      foregroundColor: fgColor,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      automaticallyImplyLeading: !isShell && showBack,
      leading: effectiveLeading,
      titleTextStyle: theme.textTheme.titleLarge?.copyWith(color: fgColor),
      iconTheme: IconThemeData(color: fgColor),
      actionsIconTheme: IconThemeData(color: fgColor),
      title: titleWidget ?? (title != null ? Text(title!) : null),
      actions: actions,
      bottom: isShell
          ? null
          : PreferredSize(
              preferredSize: const Size.fromHeight(1),
              child: Divider(
                height: 1,
                thickness: 1,
                color: AppColors.border.withValues(alpha: 0.55),
              ),
            ),
    );
  }
}
