import 'package:flutter/material.dart';

import '../../core/l10n/l10n_ext.dart';
import '../../core/theme/app_tokens.dart';
import 'fasal_app_bar.dart';
import 'state_cards.dart';

/// Tidy localized placeholder for shell tabs implemented in later modules.
class ComingSoonTabScreen extends StatelessWidget {
  const ComingSoonTabScreen({
    super.key,
    required this.title,
    required this.moduleNumber,
    required this.icon,
  });

  final String title;
  final int moduleNumber;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;

    return Scaffold(
      appBar: FasalAppBar.shell(title: title),
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(AppTokens.spaceLg),
            child: EmptyStateCard(
              icon: icon,
              title: title,
              subtitle: l10n.comingInModule(moduleNumber),
            ),
          ),
        ),
      ),
    );
  }
}
