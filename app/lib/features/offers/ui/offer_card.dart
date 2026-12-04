import 'package:flutter/material.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/db/daos/public_dao.dart';
import '../../../core/money/xof.dart';
import '../../../core/ui/price_text.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/ui/date_format_fr.dart';
import '../../../core/util/clock.dart';
import '../data/offer_facts.dart';

/// Product photo with a placeholder while loading, on error or when absent.
/// Photos are not cached for offline use in v1.
class OfferImage extends StatelessWidget {
  const OfferImage({super.key, required this.url, this.fit = BoxFit.cover});

  final String? url;
  final BoxFit fit;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final placeholder = ColoredBox(
      color: scheme.surfaceContainerHighest,
      child: Center(
        child: Icon(
          Icons.image_outlined,
          color: scheme.onSurfaceVariant,
          size: 32,
        ),
      ),
    );
    final u = url;
    return ExcludeSemantics(
      child: u == null || u.isEmpty
          ? placeholder
          : Image.network(
              u,
              fit: fit,
              errorBuilder: (_, __, ___) => placeholder,
              loadingBuilder: (_, child, progress) =>
                  progress == null ? child : placeholder,
            ),
    );
  }
}

/// What an offer shows besides its price.
class OfferExtras {
  const OfferExtras._({this.discount, this.unitPrice, this.startsOn});

  factory OfferExtras.of(OfferWithProduct item, DateTime now) {
    final offer = item.offer;
    final percent = discountPercent(offer.price, offer.oldPrice);
    final from = offer.validFrom;
    return OfferExtras._(
      // A retailer badge such as "-25%" already says it.
      discount: percent == null || offer.badgeText.contains('%')
          ? null
          : '-$percent\u00a0%',
      unitPrice: unitPriceLabel(
        offer.price,
        item.product.sizeQuantity,
        item.product.sizeUnit,
      ),
      startsOn:
          from != null && isFutureFr(from, now) ? formatDayFr(from) : null,
    );
  }

  final String? discount;
  final String? unitPrice;

  /// Day the offer starts, only when it has not started yet.
  final String? startsOn;
}

/// Card of one offer in the grid. The whole card is the tap target.
class OfferCard extends ConsumerWidget {
  const OfferCard({super.key, required this.item, required this.onTap});

  final OfferWithProduct item;
  final VoidCallback onTap;

  /// Image height = width * 3/4.
  static const imageAspectRatio = 4 / 3;

  /// Height of the text block at text scale 1.0 (name over two lines, unit,
  /// price and old price on two lines, price per kg, start day, paddings).
  static const _textBlockHeight = 204.0;

  /// Card height for a given width; grows with the text scale so large fonts
  /// do not overflow.
  static double heightFor(double width, TextScaler scaler) =>
      width / imageAspectRatio + scaler.scale(_textBlockHeight);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final l = AppLocalizations.of(context);
    final offer = item.offer;
    final product = item.product;
    final badge = offer.badgeText;
    final extras = OfferExtras.of(item, ref.watch(clockProvider)());
    final muted = theme.textTheme.bodySmall?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );

    final priceLabel = offer.oldPrice == null
        ? formatXof(offer.price)
        : l.priceWithOld(formatXof(offer.price), formatXof(offer.oldPrice!));
    final label = [
      product.name,
      priceLabel,
      if (extras.discount != null) extras.discount!,
      if (extras.unitPrice != null) extras.unitPrice!,
      if (extras.startsOn != null) l.offerStartsOn(extras.startsOn!),
      if (badge.isNotEmpty) badge,
    ].join(', ');

    return Semantics(
      container: true,
      button: true,
      label: label,
      onTap: onTap,
      excludeSemantics: true,
      child: Card(
        margin: EdgeInsets.zero,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AspectRatio(
                aspectRatio: imageAspectRatio,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    OfferImage(url: product.imageUrl),
                    if (badge.isNotEmpty || extras.discount != null)
                      Positioned(
                        left: 8,
                        top: 8,
                        right: 8,
                        bottom: 4,
                        // Scaled down rather than cut off with large text.
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: AlignmentDirectional.topStart,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              if (extras.discount != null)
                                _BadgeChip(text: extras.discount!),
                              if (extras.discount != null && badge.isNotEmpty)
                                const SizedBox(height: Space.xs),
                              if (badge.isNotEmpty) _BadgeChip(text: badge),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.all(8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        product.name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleSmall,
                      ),
                      if (product.unit.isNotEmpty)
                        Text(
                          product.unit,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      const SizedBox(height: Space.xs),
                      PriceText(
                        price: offer.price,
                        oldPrice: offer.oldPrice,
                        style: theme.textTheme.titleMedium,
                      ),
                      if (extras.unitPrice != null)
                        Text(
                          extras.unitPrice!,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: muted,
                        ),
                      if (extras.startsOn != null)
                        Text(
                          l.offerStartsOn(extras.startsOn!),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: muted?.copyWith(fontWeight: FontWeight.w700),
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BadgeChip extends StatelessWidget {
  const _BadgeChip({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: scheme.tertiaryContainer,
        borderRadius: BorderRadius.circular(Radii.md),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
        child: Text(
          text,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: scheme.onTertiaryContainer,
                fontWeight: FontWeight.w700,
              ),
        ),
      ),
    );
  }
}

/// Badge chip shared with the detail sheet.
class OfferBadge extends StatelessWidget {
  const OfferBadge({super.key, required this.text});
  final String text;

  @override
  Widget build(BuildContext context) => _BadgeChip(text: text);
}
