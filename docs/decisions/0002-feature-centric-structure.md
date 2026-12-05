# ADR 0002: Adopt feature-centric structure (supersedes ADR 0001)

Status: Accepted (owner decision, 2026-12-05). Supersedes ADR 0001.
Reference design: docx spec «البنية المعيارية لوصل شات» + wasl_features_map.json + migrate_to_features.py.

Context: ADR 0001 deferred a folder-by-feature migration until a second contributor or a real
coupling problem appeared. Both triggers are now met: the owner mandated the feature-centric
reorganization, and measured coupling grew (chat_screen ~6.6k lines, centralized settings_screen
importing ~10 domains, 505 relative imports).

Decision: three layers — lib/app (composition root), lib/features (23 feature slices owning
screens/services/widgets/data/settings and a public API barrel), lib/shared (blind shared
widgets/services). Contextual settings: each feature registers its SettingsSection; the settings
hub renders registered sections only. Migration was executed as one mechanical batch per feature
(git mv + import rewrite to package: form) on branch refactor/feature-structure, each batch
holding the import-resolution audit green.

Stability guarantees: storage keys, public service APIs and behavior unchanged; lib/main.dart
stays the Flutter entry point via a 5-line shim; goldens stay in test/goldens.

Consequences: file budget (300 target / 600 warn / 900 hard) becomes a CI check; cross-feature
imports must go through feature barrels; chat_screen decomposition proceeds inside
lib/features/chats per the existing plan. ADR 0001's revisit condition fired — its guidance is
retired, its stability rules (keys, small verified batches) remain in force.
