import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/db/app_database.dart';
import '../../../core/errors/app_error.dart';
import '../../../core/errors/error_mapper.dart';
import '../../../core/router/sign_in_gate.dart';
import '../../../core/ui/date_format_fr.dart';
import '../../../core/ui/empty_state.dart';
import '../../../core/ui/error_view.dart';
import '../../../core/ui/offline_banner.dart';
import '../../../core/ui/skeleton.dart';
import '../../../core/util/clock.dart';
import '../../../core/sync/refresh_outcome.dart';
import '../../lists/ui/add_to_list_sheet.dart';
import '../state/offers_controller.dart';
import '../state/offers_providers.dart';
import 'offer_card.dart';
import 'offer_detail_sheet.dart';
import 'offer_shortcuts.dart';
import '../data/offer_facts.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/ui/brand_logo.dart';

/// Offers tab: the current flyer, searchable and filterable by category.
class OffersHomeScreen extends ConsumerStatefulWidget {
  const OffersHomeScreen({super.key});

  @override
  ConsumerState<OffersHomeScreen> createState() => _OffersHomeScreenState();
}

class _OffersHomeScreenState extends ConsumerState<OffersHomeScreen> {
  static const _debounce = Duration(milliseconds: 300);
  static const _maxCardExtent = 220.0;
  static const _gridSpacing = 12.0;

  final _search = TextEditingController();
  Timer? _timer;
  RefreshFailed? _dismissed;

  @override
  void initState() {
    super.initState();
    Future<void>(() {
      if (mounted) ref.read(offersRefreshProvider.notifier).refresh();
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _search.dispose();
    super.dispose();
  }

  void _onQueryChanged(String text) {
    setState(() {});
    _timer?.cancel();
    _timer = Timer(_debounce, () {
      if (mounted) ref.read(offersFilterProvider.notifier).setQuery(text);
    });
  }

  void _clearQuery() {
    _timer?.cancel();
    _search.clear();
    setState(() {});
    ref.read(offersFilterProvider.notifier).setQuery('');
  }

  Future<void> _pull() =>
      ref.read(offersRefreshProvider.notifier).refresh(force: true);

  Future<void> _addToList(OfferWithProduct item) async {
    final ok = await requireSignIn(context, ref);
    if (!ok || !mounted) return;
    await AddToListSheet.show(context, item);
  }

  void _retry() =>
      ref.read(offersRefreshProvider.notifier).refresh(force: true);

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final flyerAsync = ref.watch(currentFlyerProvider);
    final status = ref.watch(offersRefreshProvider);
    final flyer = flyerAsync.valueOrNull;

    final List<Widget> slivers;
    if (flyerAsync.hasError && flyer == null) {
      slivers = [
        SliverFillRemaining(
          hasScrollBody: false,
          child: ErrorView(
            error: UnknownError(flyerAsync.error!),
            onRetry: _retry,
          ),
        ),
      ];
    } else if (flyer == null) {
      slivers = switch ((flyerAsync.isLoading, status)) {
        (true, _) || (_, RefreshLoading()) => [_skeletonGrid()],
        (_, RefreshFailed(:final error)) => [
            SliverFillRemaining(
              hasScrollBody: false,
              child: ErrorView(error: error, onRetry: _retry),
            ),
          ],
        _ => [
            SliverFillRemaining(
              hasScrollBody: false,
              child: EmptyState(
                icon: Icons.local_offer_outlined,
                title: l.offersNoFlyerTitle,
                message: l.offersNoFlyerMessage,
              ),
            ),
          ],
      };
    } else {
      final next = ref.watch(nextFlyerProvider).valueOrNull;
      final showNext =
          next != null && ref.watch(offersFilterProvider.select((f) => f.next));
      slivers = [
        SliverToBoxAdapter(child: _statusBanner(status)),
        if (next != null) SliverToBoxAdapter(child: _weeks(l, showNext)),
        SliverToBoxAdapter(
          child: _header(showNext ? next : flyer, upcoming: showNext),
        ),
        const SliverToBoxAdapter(child: OfferShortcuts()),
        SliverToBoxAdapter(child: _searchField(l)),
        SliverToBoxAdapter(child: _chips(l)),
        ..._offerSlivers(l),
      ];
    }

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            const BrandLogo(size: 32),
            const SizedBox(width: Space.sm),
            Flexible(child: Text(l.appName, overflow: TextOverflow.ellipsis)),
          ],
        ),
      ),
      body: RefreshIndicator(
        onRefresh: _pull,
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: slivers,
        ),
      ),
    );
  }

  Widget _statusBanner(RefreshStatus status) {
    if (status is! RefreshFailed) return const SizedBox.shrink();
    final error = status.error;
    if (error is NetworkError || error is AppTimeoutError) {
      return const OfflineBanner();
    }
    if (identical(_dismissed, status)) return const SizedBox.shrink();
    final l = AppLocalizations.of(context);
    return MaterialBanner(
      content: Text(userMessage(error, l)),
      actions: [
        TextButton(
          onPressed: () => setState(() => _dismissed = status),
          child: Text(l.actionClose),
        ),
      ],
    );
  }

  Widget _weeks(AppLocalizations l, bool showNext) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
        child: SegmentedButton<bool>(
          showSelectedIcon: false,
          segments: [
            ButtonSegment(value: false, label: Text(l.offersThisWeek)),
            ButtonSegment(value: true, label: Text(l.offersNextWeek)),
          ],
          selected: {showNext},
          onSelectionChanged: (s) =>
              ref.read(offersFilterProvider.notifier).setNextWeek(s.first),
        ),
      );

  Widget _header(FlyerRow flyer, {required bool upcoming}) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    String? dates;
    try {
      dates = formatDateRangeFr(flyer.validFrom, flyer.validTo);
    } on FormatException {
      dates = null;
    }
    final now = ref.watch(clockProvider)();
    final maybeEnded = isPastFr(flyer.validTo, now);
    final left = upcoming ? null : daysUntil(flyer.validTo, now);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      child: Card(
        margin: EdgeInsets.zero,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(flyer.title, style: theme.textTheme.titleMedium),
              if (dates != null) ...[
                const SizedBox(height: 4),
                Text(
                  l.offersValidity(dates),
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
              if (left != null && left >= 0) ...[
                const SizedBox(height: 4),
                Text(
                  l.offersDaysLeft(left),
                  style: theme.textTheme.titleSmall?.copyWith(
                    color: theme.colorScheme.primary,
                  ),
                ),
              ],
              if (maybeEnded) ...[
                const SizedBox(height: 8),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.info_outline,
                      size: 18,
                      color: theme.colorScheme.error,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        l.offersMaybeEnded,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: theme.colorScheme.error,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _searchField(AppLocalizations l) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
        child: TextField(
          controller: _search,
          onChanged: _onQueryChanged,
          textInputAction: TextInputAction.search,
          decoration: InputDecoration(
            hintText: l.offersSearchHint,
            prefixIcon: const Icon(Icons.search),
            suffixIcon: _search.text.isEmpty
                ? null
                : IconButton(
                    tooltip: l.offersSearchClear,
                    icon: const Icon(Icons.clear),
                    onPressed: _clearQuery,
                  ),
            border: const OutlineInputBorder(),
          ),
        ),
      );

  Widget _chips(AppLocalizations l) {
    final filter = ref.watch(offersFilterProvider);
    final categories =
        ref.watch(categoriesProvider).valueOrNull ?? const <CategoryRow>[];
    final notifier = ref.read(offersFilterProvider.notifier);
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
      child: Row(
        children: [
          Padding(
            padding: const EdgeInsetsDirectional.only(end: 8),
            child: ChoiceChip(
              label: Text(l.offersCategoryAll),
              selected: filter.categorySlug == null,
              onSelected: (_) => notifier.setCategory(null),
            ),
          ),
          for (final c in categories)
            Padding(
              padding: const EdgeInsetsDirectional.only(end: 8),
              child: ChoiceChip(
                label: Text(c.name),
                selected: filter.categorySlug == c.slug,
                onSelected: (_) => notifier.setCategory(c.slug),
              ),
            ),
        ],
      ),
    );
  }

  List<Widget> _offerSlivers(AppLocalizations l) {
    final offers = ref.watch(offersProvider);
    return offers.when(
      loading: () => [_skeletonGrid()],
      error: (e, _) => [
        SliverFillRemaining(
          hasScrollBody: false,
          child: ErrorView(error: UnknownError(e), onRetry: _retry),
        ),
      ],
      data: (items) {
        if (items.isEmpty) {
          return [
            SliverFillRemaining(
              hasScrollBody: false,
              child: EmptyState(
                icon: Icons.search_off,
                title: l.offersNoMatchTitle,
                message: l.offersNoMatchMessage,
              ),
            ),
          ];
        }
        final filter = ref.watch(offersFilterProvider);
        if (filter.categorySlug != null || filter.query.isNotEmpty) {
          return [_offerGrid(items)];
        }
        final deals = _topDeals(items);
        return [
          if (deals.isNotEmpty) ...[
            _sectionTitle(l.offersTopDeals),
            SliverToBoxAdapter(child: _dealsRow(deals)),
          ],
          for (final section in _byCategory(items, l)) ...[
            _sectionTitle(section.title),
            _offerGrid(section.items),
          ],
        ];
      },
    );
  }

  Widget _card(OfferWithProduct item) => OfferCard(
        item: item,
        onTap: () => OfferDetailSheet.show(
          context,
          item,
          onAddToList: () => _addToList(item),
        ),
      );

  Widget _offerGrid(List<OfferWithProduct> items) =>
      _grid(items.length, (context, i) => _card(items[i]));

  /// The six largest discounts, biggest first.
  List<OfferWithProduct> _topDeals(List<OfferWithProduct> items) {
    int percent(OfferWithProduct i) =>
        discountPercent(i.offer.price, i.offer.oldPrice) ?? 0;
    final deals = items.where((i) => percent(i) > 0).toList()
      ..sort((a, b) => percent(b).compareTo(percent(a)));
    return deals.take(6).toList();
  }

  List<({String title, List<OfferWithProduct> items})> _byCategory(
    List<OfferWithProduct> items,
    AppLocalizations l,
  ) {
    final groups = <int?, List<OfferWithProduct>>{};
    for (final item in items) {
      (groups[item.category?.id] ??= []).add(item);
    }
    int order(List<OfferWithProduct> g) =>
        g.first.category?.sortOrder ?? 1 << 30;
    final sorted = groups.values.toList()
      ..sort((a, b) => order(a).compareTo(order(b)));
    return [
      for (final g in sorted)
        (title: g.first.category?.name ?? l.offersOtherCategory, items: g),
    ];
  }

  Widget _sectionTitle(String title) => SliverToBoxAdapter(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
          child: Semantics(
            header: true,
            child: Text(title, style: Theme.of(context).textTheme.titleLarge),
          ),
        ),
      );

  /// Horizontal strip; its cards grow with the text like the grid's.
  Widget _dealsRow(List<OfferWithProduct> deals) {
    final scaler = MediaQuery.textScalerOf(context);
    final screen = MediaQuery.sizeOf(context).width;
    final width =
        (160 * scaler.scale(1).clamp(1.0, 2.0)).clamp(0.0, screen - 32);
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: SizedBox(
        height: OfferCard.heightFor(width, scaler),
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          itemCount: deals.length,
          separatorBuilder: (_, __) => const SizedBox(width: _gridSpacing),
          itemBuilder: (_, i) => SizedBox(width: width, child: _card(deals[i])),
        ),
      ),
    );
  }

  Widget _skeletonGrid() => _grid(
        6,
        (context, i) =>
            const Skeleton(radius: BorderRadius.all(Radius.circular(12))),
      );

  /// Responsive grid: 2 columns on phones, more on wide screens. The columns
  /// get wider as the text scale grows so cards never overflow.
  Widget _grid(int count, NullableIndexedWidgetBuilder builder) {
    final scaler = MediaQuery.textScalerOf(context);
    final maxExtent = _maxCardExtent * scaler.scale(1).clamp(1.0, 3.0);
    return SliverPadding(
      padding: const EdgeInsets.all(16),
      sliver: SliverLayoutBuilder(
        builder: (context, constraints) {
          final width = constraints.crossAxisExtent;
          final columns =
              (width / (maxExtent + _gridSpacing)).ceil().clamp(1, 12);
          final cardWidth = (width - _gridSpacing * (columns - 1)) / columns;
          return SliverGrid(
            gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
              maxCrossAxisExtent: maxExtent,
              mainAxisSpacing: _gridSpacing,
              crossAxisSpacing: _gridSpacing,
              mainAxisExtent: OfferCard.heightFor(cardWidth, scaler),
            ),
            delegate: SliverChildBuilderDelegate(builder, childCount: count),
          );
        },
      ),
    );
  }
}
