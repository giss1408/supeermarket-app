import 'package:flutter/material.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../db/database_provider.dart';
import '../db/storage_safety.dart';
import '../theme/tokens.dart';

/// Says on screen when the browser cannot keep the local database safely.
class WebStorageGate extends ConsumerWidget {
  const WebStorageGate({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final safety = ref.watch(webStorageProvider);
    if (safety == StorageSafety.safe) return child;
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    if (safety == StorageSafety.blockedOtherTab) {
      return Scaffold(
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(Space.lg),
            child: Text(
              l.webStorageOtherTab,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyLarge,
            ),
          ),
        ),
      );
    }
    return Column(
      children: [
        Material(
          color: theme.colorScheme.errorContainer,
          child: SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.all(Space.md),
              child: Text(
                l.webStorageMemoryOnly,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onErrorContainer,
                ),
              ),
            ),
          ),
        ),
        Expanded(
          child: MediaQuery.removePadding(
            context: context,
            removeTop: true,
            child: child,
          ),
        ),
      ],
    );
  }
}
