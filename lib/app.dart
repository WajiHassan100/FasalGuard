import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/l10n/generated/app_localizations.dart';
import 'core/l10n/locale_provider.dart';
import 'core/router/app_router.dart';
import 'core/theme/app_theme.dart';
import 'features/mandi/domain/price_alert_evaluator.dart';

/// Root application widget wired to Riverpod state, GoRouter, and l10n.
class FasalGuardApp extends ConsumerStatefulWidget {
  const FasalGuardApp({super.key});

  @override
  ConsumerState<FasalGuardApp> createState() => _FasalGuardAppState();
}

class _FasalGuardAppState extends ConsumerState<FasalGuardApp>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    Future.microtask(_evaluateAlerts);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _evaluateAlerts();
    }
  }

  Future<void> _evaluateAlerts() async {
    if (!mounted) return;
    await ref.read(priceAlertEvaluatorProvider).evaluateAll();
  }

  @override
  Widget build(BuildContext context) {
    final router = ref.watch(appRouterProvider);
    final appLanguage = ref.watch(localeControllerProvider);

    return MaterialApp.router(
      onGenerateTitle: (context) => AppLocalizations.of(context)!.appName,
      debugShowCheckedModeBanner: false,
      routerConfig: router,
      locale: appLanguage.locale,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      theme: AppTheme.light(useUrduArabicFont: appLanguage.isUrduArabic),
      builder: (context, child) {
        // Explicit Directionality ensures Roman Urdu (ur_Latn) remains LTR
        // while Arabic-script Urdu (ur) flips cleanly to RTL.
        return Directionality(
          textDirection: appLanguage.isRtl
              ? TextDirection.rtl
              : TextDirection.ltr,
          child: child ?? const SizedBox.shrink(),
        );
      },
    );
  }
}
