import 'package:flutter/material.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/router/routes.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/util/clock.dart';
import '../../../core/util/store_utils.dart';
import '../../stores/state/stores_controller.dart';
import '../../stores/state/stores_providers.dart';

/// All cached stores, whatever is typed in the search of the stores tab.
final _allStoresProvider = StreamProvider.autoDispose(
  (ref) => ref.watch(storesRepositoryProvider).watchStores(),
);

/// The store worth naming on the home screen: the nearest one when the
/// location is already allowed, or the only one there is.
final _homeStoreProvider = Provider.autoDispose<StoreListItem?>((ref) {
  final stores = ref.watch(_allStoresProvider).valueOrNull ?? const [];
  final hours = ref.watch(allHoursProvider).valueOrNull ?? const [];
  final location = ref.watch(
    storesListControllerProvider.select((s) => s.location),
  );
  final sorted = sortStores(stores, hours, location);
  if (sorted.isEmpty) return null;
  final known = sorted.first.distanceKm != null || sorted.length == 1;
  return known ? sorted.first : null;
});

/// Loyalty card, shopping lists and store, one tap away from the offers.
class OfferShortcuts extends ConsumerStatefulWidget {
  const OfferShortcuts({super.key});

  @override
  ConsumerState<OfferShortcuts> createState() => _OfferShortcutsState();
}

class _OfferShortcutsState extends ConsumerState<OfferShortcuts> {
  @override
  void initState() {
    super.initState();
    Future<void>(() async {
      if (!mounted) return;
      // Silent: asking for the location is left to the stores tab.
      await ref.read(storesListControllerProvider.notifier).locate();
      if (!mounted) return;
      await ref.read(storesRefreshProvider.notifier).refresh();
    });
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final item = ref.watch(_homeStoreProvider);
    var storeLabel = l.shortcutStores;
    if (item != null) {
      final open = isOpenNow(item.hours, ref.watch(clockProvider)());
      final state = open ? l.storeBadgeOpen : l.storeBadgeClosed;
      storeLabel = '${item.store.name} · $state';
    }
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, Space.sm, 16, 0),
      // One row, whatever the text size: the offers must stay in sight.
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            _Shortcut(
              icon: Icons.credit_card,
              label: l.shortcutCard,
              onTap: () => context.push(Routes.card),
            ),
            const SizedBox(width: Space.sm),
            _Shortcut(
              icon: Icons.checklist,
              label: l.shortcutLists,
              onTap: () => context.go(Routes.lists),
            ),
            const SizedBox(width: Space.sm),
            _Shortcut(
              icon: Icons.storefront,
              label: storeLabel,
              onTap: () => item == null
                  ? context.go(Routes.stores)
                  : context.push(Routes.storeDetail(item.store.id)),
            ),
            const SizedBox(width: Space.sm),
            _Shortcut(
              icon: Icons.history,
              label: l.offersArchiveAction,
              onTap: () => context.push(Routes.flyerArchive),
            ),
          ],
        ),
      ),
    );
  }
}

class _Shortcut extends StatelessWidget {
  const _Shortcut({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => OutlinedButton.icon(
        onPressed: onTap,
        icon: Icon(icon),
        label: Text(label, overflow: TextOverflow.ellipsis),
        style: OutlinedButton.styleFrom(minimumSize: const Size(48, 48)),
      );
}
