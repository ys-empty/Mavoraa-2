# MAVORA MASVS-lite Security Review

## Reviewed controls

- **Authentication/session:** Supabase Auth is used; app startup validates the active student record before opening the authenticated area. Invalid sessions are signed out.
- **Authorization:** Product deletion is constrained by both `id_produk` and the authenticated `id_mahasiswa`. Existing RLS policy `produk_delete_own` additionally checks owner identity and active-account status.
- **Store follow:** Operations use the authenticated student ID; existing `pengikut_toko` insert/delete/select RLS policies restrict follow relationships to the current student and other active stores.
- **Product integrity:** Rp1,000 minimum is checked in Flutter, service layer, existing database check constraint, and the new migration trigger. Prohibited terms are checked in Flutter/service and by a database trigger.
- **Storage:** Product image upload has a 5 MB per-image limit and uses user-scoped storage paths. Product deletion attempts to remove associated storage objects after deleting the owner-scoped row.
- **Data exposure:** Product and conversation queries rely on Supabase views/RLS; conversation reads and writes are participant-scoped in the existing database policies.
- **Secrets:** Do not commit Supabase service-role keys or Android signing credentials. Client app should use only the intended public/anon key and rely on RLS.

## Release checks still required

- Confirm the deployed Supabase project has the current RLS policies and apply `20261211_product_listing_guard.sql`.
- Verify Storage policies for `mavora-public` allow only intended authenticated access.
- Test login, email verification, account suspension, owner/non-owner product deletion, store follow/unfollow, and conversation access using separate buyer/seller accounts.
- Run MASVS-lite manual checks on a release build; this document records source-level review, not a certified penetration test.
