# MAVORA — Phase 4 Quality Engineering & Release Candidate

## Target rubric

| Indikator | Bobot | Artefak / perubahan pada RC |
|---|---:|---|
| Automated testing & defect resolution | 30% | `test/product_policy_test.dart` covers minimum price, prohibited terms, and normal listings. Existing widget smoke test retained. Run the full Flutter test suite before acceptance. |
| Code quality & refactoring | 20% | Listing policy extracted to `lib/core/product_policy.dart`; report UI removed; Home navigation and store directory separated from product listing. |
| Performance & accessibility | 15% | Store and product lists use lazy list builders; images use the shared MAVORA image provider; search and follow controls have labels/tooltips. Device profiling and accessibility traversal remain required on the target emulator. |
| Security review MASVS-lite | 15% | Product price and prohibited-content checks are enforced in the client and in `supabase/migrations/20261211_product_listing_guard.sql`; delete operation is owner-scoped; follow operations rely on existing RLS policies. Review Supabase RLS and storage policies against the deployed project before release. |
| Release build & documentation | 20% | Version bumped to `1.1.0+2`; this document and release notes included. A signed APK/AAB still requires the team's release keystore and a successful release build. |

## Functional changes

- Home no longer shows the region picker or the sold-products section.
- Bottom navigation replaces Favorit with Toko. The Toko page lists active stores, supports name search, shows each store's products, and supports follow/unfollow.
- Favorites are shown in Profile. Seller Profile shows the seller's product inventory, including sold items; buyer Profile does not show seller follower statistics.
- Profile rating/review panels and product-report UI have been removed. User Guide is available from the Profile menu.
- Product create/edit requires the core fields and a photo; minimum price is Rp1,000. Prohibited listing terms are rejected by the client and database trigger.
- Seller product detail includes a delete action; delete is scoped to the signed-in owner.
- Product detail seller information opens a seller product list and provides a follow action.
- WhatsApp opens with `Halo kak`, product name, price, product ID, and primary image URL where available. WhatsApp's `wa.me` text handoff does not attach an image file automatically; a share-sheet/native attachment flow is needed for guaranteed image attachment. A public product URL is not generated because the project does not yet configure product App Links.
- Chat conversation summaries are ordered newest-first; the product card in a conversation displays the product image and details.
- Login errors explain that users without an account should register; registration guidance tells users to check inbox and spam for verification.

## Verification status

The source changes and tests are prepared, but this environment does not contain the Flutter/Dart SDK or the team's Android release keystore. Therefore `flutter analyze`, `flutter test`, emulator acceptance, performance profiling, and signed APK/AAB generation have **not** been executed here. Do not mark the rubric Level 4 as achieved until those checks pass on the team's Flutter/Android environment.

## Release commands

```bash
flutter pub get
flutter analyze
flutter test
flutter build apk --release
# or
flutter build appbundle --release
```

Before release, apply the migration in `supabase/migrations/20261211_product_listing_guard.sql` to the Supabase project and verify RLS/storage policies. Configure the release keystore outside source control.
