import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import 'app.dart';
import 'core/config/app_config.dart';
import 'core/remote_config.dart';
import 'core/remote_config_source.dart';
import 'core/theme/app_theme.dart';
import 'core/theme/brand.dart';

void main() {
  final l10n = lookupAppLocalizations(AppConfig.locale);
  runApp(ProviderScope(
    child: UpdateGate(
      load: fetchRemoteConfig,
      buildNumber: appBuildNumber,
      title: l10n.updateTitle,
      message: kIsWeb ? l10n.updateReload : l10n.updateMessage,
      button: l10n.updateButton,
      theme: lightTheme(Brand.neutral),
      openUrl: (url) => launchUrl(url, mode: LaunchMode.externalApplication),
      child: const SupermarketApp(),
    ),
  ));
}
