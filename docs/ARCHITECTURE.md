# Wasl Chat architecture (current state and direction)

Standard applied: Adaptive Engineering Architecture (owner-adopted engineering standard). Rule: pick the simplest architecture that meets present and foreseeable needs, change in small verified batches, never rewrite wholesale.

## Shape today
- Flutter app, Arabic-first RTL, one deployable. Supabase backend (Postgres, Realtime, Edge Functions, Storage). Firebase only for push (FCM).
- `lib/screens` (48 files): UI per screen. `lib/services` (114 files): business rules, data access, integrations. `lib/widgets` (24): shared UI. `lib/theme.dart`: design tokens. `lib/data`: static data.
- Tests in `test/` (about 1,120, three batches). Goldens and a11y audits guard UI. Migrations in `supabase/migrations`, numbered, never edited after merge.

## Decision: stay a modular monolith with layer folders for now
See `docs/decisions/0001-modular-monolith.md`.

## Known structural debt (measured 2026-12-01)
- `lib/screens/chat_screen.dart` is 5,975 lines and mixes rendering, composer logic, selection mode, media and call entry points. Next largest screens are 1,000 to 1,300 lines.
- Screens that call Supabase in `initState` cannot be widget-tested without a realtime fake.

## Direction (incremental, behavior-preserving)
1. Extract self-contained parts of `chat_screen.dart` (composer, message list item, selection bar, attachment sheet) into `lib/widgets/chat/`, one batch at a time. After each batch: analyze, all 3 test batches, golden compare.
2. Put a thin data interface in front of the Supabase calls that block testing, so a fake can be injected. Only where a test needs it.
3. Keep storage keys, migrations and public service APIs stable. Feature-centric structure adopted (ADR 0002): lib/{app,features,shared} with 23 feature slices; see docs/decisions/0002-feature-centric-structure.md.
