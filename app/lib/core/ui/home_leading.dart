import 'package:flutter/material.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';
import 'package:go_router/go_router.dart';

import '../router/routes.dart';

/// For a page that can be reached with nothing behind it (an address typed or reloaded in a browser): a way home. Null: the usual back arrow.
Widget? homeLeading(BuildContext context) => context.canPop()
    ? null
    : IconButton(
        icon: const Icon(Icons.home_outlined),
        tooltip: AppLocalizations.of(context).actionHome,
        onPressed: () => context.go(Routes.offers),
      );
