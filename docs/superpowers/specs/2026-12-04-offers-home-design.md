# Offers home, offer cards and unit price (approved 2026-12-04)

**Why:** make the app feel as clear as a large retailer's offers page (reference: lidl.de), with our own
colours and name. Shoppers find deals here and go to the store; there is no online ordering.

**Approaches:** (a) restyle only: cheap, but no "next week" and no unit price. (b) the three points below:
chosen. (c) coupons, points, page-by-page flyer, public website: later.

## What gets built
1. **Home:** "Cette semaine / La semaine prochaine" when an upcoming published flyer exists; days left;
   shortcuts to card, lists and nearest store (with open/closed); top deals; offers grouped by category.
2. **Offer cards and detail:** discount percentage from old and new price; "Dès …" for offers not started.
3. **Unit price:** products get optional `size_quantity` and `size_unit` (`g, kg, ml, cl, l`), both or
   neither; the app shows the price per kg or per litre.

## Builder's calls
- "Next week" uses the existing public flyer list; no new endpoint.
- Categories have no icon field: they stay text chips.
- No current flyer: the empty state stays, even if an upcoming one exists.
- The CSV product import keeps its columns; sizes are set through the staff API or admin.

## Tasks (test first)
1. Server: product size fields, constraint, public + staff serializers, admin, `openapi.yaml`, API client.
2. App storage: schema v2 (two product columns), migration test, mapping.
3. Pure helpers: discount percent, unit price, days left, start hint.
4. Offer card and detail sheet.
5. Upcoming flyer: repository and cache.
6. Home layout.
7. Full tests, analyze, web build.
