import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/auth/session_controller.dart';
import 'core/web_tabs/cross_tab.dart';
import 'core/web_tabs/cross_tab_factory.dart';
import 'core/config/app_config.dart';
import 'features/card/data/card_repository.dart';
import 'core/router/app_router.dart';
import 'core/sync/sync_coordinator.dart';
import 'core/theme/app_theme.dart';
import 'core/theme/brand.dart';
import 'core/ui/web_frame.dart';
import 'core/ui/web_storage_gate.dart';

class SupermarketApp extends ConsumerStatefulWidget {
  const SupermarketApp({super.key});

  @override
  ConsumerState<SupermarketApp> createState() => _SupermarketAppState();
}

class _SupermarketAppState extends ConsumerState<SupermarketApp> {
  StreamSubscription<void>? _ownerChanges;

  @override
  void dispose() {
    _ownerChanges?.cancel();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    // Browser: another tab signed in, out or switched account: start again.
    final tabs = ref.read(crossTabProvider);
    _ownerChanges = tabs.ownerChanges.listen((_) {
      if (mustReload(ref.read(sessionProvider), tabs.readOwner())) {
        tabs.reload();
      }
    });
    // Restore the session without blocking the first frame; the app shows
    // content (as a guest) meanwhile. restore() never throws.
    Future<void>(() => ref.read(sessionProvider.notifier).restore());
    // Offline-first list sync: starts after the first frame is requested and
    // reacts to sign-in, connectivity and app resume by itself.
    Future<void>(() => ref.read(syncCoordinatorProvider).start());
    // Loyalty card cache: refreshed after sign-in and at start (best effort).
    Future<void>(() => ref.read(cardAutoRefreshProvider));
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      onGenerateTitle: (context) => AppLocalizations.of(context).appTitle,
      debugShowCheckedModeBanner: false,
      theme: lightTheme(Brand.neutral),
      themeMode: ThemeMode.light,
      locale: AppConfig.locale,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      routerConfig: ref.watch(appRouterProvider),
      builder: (context, child) =>
          WebFrame(child: WebStorageGate(child: child!)),
    );
  }
}
