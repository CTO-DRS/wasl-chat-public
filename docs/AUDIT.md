# Audit log (3-day program, started 2026-12-04)

Method: `tool/audit/audit_sweep_test.dart` renders every screen that builds without a backend, at 390x844, dark and light, Arabic RTL. It records exceptions and saves a screenshot per screen (`flutter test --update-goldens tool/audit/audit_sweep_test.dart`, output in `tool/audit/audit_out/`, ignored by git, report in `/tmp/audit_report.txt`).

## Day 1, round 1
Covered: 29 screens x 2 themes = 58 renders. 54 render with no exception and no overflow.
Not covered by the sweep (need a stubbed Supabase or arguments): home, profile (throw because Supabase is not initialised in tests), chat_screen, group_info, contact, community screens, call/voice room, image editor, video, album preview, verify_qr, e2e key, admin, shield admin, media gallery.
Harness fix: chip, text button and segmented button labels had no Arabic font fallback in the render harness, so tests drew empty boxes instead of text. Fixed in `test/support/render_harness.dart`; three goldens were regenerated (only label weight/glyphs changed).
Static scan: analyze clean; no TODO/FIXME; every IconButton has a tooltip; 26 debug prints left to review.
Not verified: nothing here ran on a device; emoji glyphs do not render in the test harness.

## Day 1, round 1 fixes
- FIXED (real bug): chip labels had no explicit colour in the app theme, so the "وصل AI" chip on the chats screen drew an empty pill in light mode. `chipTheme.labelStyle` now sets the foreground colour. Before/after seen in `home_light`.
- The sweep now initialises Supabase with a dummy URL, so home and settings render. Profile still throws a null check (needs a signed-in user), not a bug while signed in.
- The 26 `debugPrint` calls are all inside catch blocks that log errors; kept on purpose.

## Day 1, round 1 light-mode review
Viewed all 28 light renders next to the dark ones. No further invisible text, clipped layout or overflow found. Remaining empty boxes in the shots (snackbar and a few app-bar titles) are test-font gaps, not app output.

## Day 1, round 2 (part 1): text scale
The sweep now also renders every screen at 1.6x text scale. 112 of 116 renders are clean (no overflow, no exception); the 4 failures are the profile screen (needs a signed-in user). No fixes were needed.

## Day 1, round 2 (part 2)
- Sweep now fakes a signed-in session, and adds chat screens (DM, group, channel; empty data) and profile. 128 renders, 0 errors after the fix below. Chat chrome (app bar, composer, "posting restricted" bar) is clean at 1x and 1.6x.
- FIXED (real bug): the profile loading skeleton's action row overflowed by 2px at phone width (a yellow-black stripe in debug, a clipped bone in release). `lib/widgets/shimmer.dart` now uses a Wrap.
- Not covered: message bubbles with real data (covered by bubble goldens only), calls, image editor, video.

## Day 1, round 3 (part 1)
- Sweep now covers group info, contact, community (home, events, calendar, moderation), verify QR, admin and shield admin: 160 renders.
- FIXED (real crash): the community moderation screen had `DefaultTabController(length: 6)` with 7 tabs (the bot proposals tab was added later). Opening it threw in debug and would break the tab bar in release. Regression test: `test/community_moderation_tabs_test.dart` (fails without the fix, passes with it).
- `test/support/fake_session.dart` gives tests a fake signed-in Supabase session with no network.
- Suite is now 1,120 tests (362 + 352 + 406 in the three batches).

## Day 1, round 3 (part 2)
- Viewed shots of group info, contact, community, events, calendar, moderation, verify QR, admin, shield admin (dark) and contact at 1.6x (light).
- FIXED: at 1.6x text the contact screen's segmented control cut its labels with dots ("مجموعات م..."). At large text it now drops the icons and allows two lines.

## Day 1, round 3 (part 3): 1.6x text review, first 20 screens
- FIXED: community calendar week header broke day names letter by letter at large text ("الجم ع ة"); now one scaled-down line per day.
- FIXED: app studio and chat studio swatch labels were cut with dots ("ليل و..."); they now allow two lines.
- Seen, not fixed (minor): admin dashboard tile subtitles ellipsize at 1.6x.
- Reviewed the other 20 screens at 1.6x (light): no clipped or broken text found.
- Round 3 closes with 40 screens x dark/light x 1x/1.6x rendered, 0 exceptions, 0 overflows.

## Day 1, round 4 (coverage)
- Sweep adds the end-to-end key screen (4 states) and the call screen (incoming voice, outgoing video): 56 more renders.
- FIXED (real bug): the video call control row (mic, speaker, camera, screen share, flip, hang up) overflowed the screen width on 390dp phones and more on narrower ones. It now scales down to fit, with side padding.
- Not yet covered: image editor, video player, voice room, album preview, bottom sheets and dialogs.

## Next
- Stub Supabase in the sweep so home, profile, settings and chat_screen render with sample data.
- English locale pass (the app has Arabic RTL only in the harness today).
- Remove or guard the 26 prints.

## Round 4, part 2
- Voice room and call screens: dim text raised to white60 for contrast.
- Image editor: title is white (was dark on the dark background in light theme).
- Sweep now covers voice_room and image_editor. media_gallery now covered (clean). Still uncovered: video_screen (plugin), album_preview (needs files), bottom sheets and dialogs.

## Day 2, stage 1
- Sweep gained an LTR mode (`AUDIT_LTR=1`): no overflow in LTR at 1x or 1.6x text. A few screens (voice call, chat with live data) throw plugin or backend errors under the fake setup; those are test-environment limits, not layout bugs.
- Note: UI strings are Arabic only, so LTR checks layout mirroring, not translated copy.
- Sweep covers profile edit and voice commands sheets: clean at 1x and 1.6x, dark and light. Remaining sheets are private widgets or inline.

## Day 2, stage 1 polish: hairlines
- Bug: `hairline.withValues(alpha: x)` replaced the hairline's own alpha instead of scaling it, so card dividers and borders were 40-60% solid (heavy grey lines). Added `Color.fade()` (scales alpha) and used it in 6 places (card dividers, cards, studio borders, auth fields, media bubbles). Settings and similar cards now look lighter and cleaner. 4 goldens regenerated (AI settings, business replies).
- Day 2 stage 1 round 2: home, profile error state, communities empty state reviewed after the hairline fix: no further layout issues.
- Day 2 stage 2 round 1: chat dm/group/channel (loading state), app bars, input bar, bottom nav reviewed at 390 wide: no issues found.
- Day 2 stage 3 round 1: notification code reviewed (per-tone channels, conversation grouping, Arabic fallbacks, max-priority call channel): no change needed; behavior on real devices unverified. Admin, shield admin and app studio screenshots re-reviewed: clean (white boxes in the screenshots are missing emoji glyphs in the test font, not an app bug).
- Day 2 round 2: chat studio, group info, contact reviewed: no new issues. Emoji font in the test harness not added (path is machine-specific and it would churn every golden); tofu squares in screenshots are a test-font limit.
- Day 2 round 3: grep pass for alpha misuse and dim text. Fixed: locked-status message text on the dark status viewer raised from white38 to white70. Nothing else found.

## Day 3, round 1
- Full sweep re-run (57 screens x dark/light x 1x/1.6x): no overflow or layout exceptions. Remaining failures in the sweep log are fake-backend and plugin noise (Postgrest 400, WebRTC and record plugins missing, a pending one-shot timer already guarded by mounted), not app bugs.

## Day 3, round 2
- Static scan of 27 GestureDetectors: all but one wrap text/labelled content or are drag/gesture surfaces. The call screen's local-video swap had no label for screen readers; added Semantics (button, Arabic label). No hardcoded black text on themed surfaces found.

## Phase 1: Arabic AI quality with admin control
- ai edge function: rewritten Arabic system prompts (chat, summary, translate): plain Arabic, no markdown in bubbles, no invented facts, names kept. Admin style instructions (max 800 chars) appended via withAdminStyle().
- Migration 051_ai_style.sql: ai_settings.system_extra, admin_set_ai_style RPC, admin_get_ai_settings returns it.
- AI settings screen: new 'أسلوب إجابات وصل AI' field. Not live until 051 is applied and the ai function is redeployed. Quality of real answers not measured.

## English sweep (Dec 4)
AUDIT_LANG=en renders the sweep in English/LTR. Finding: ~1,840 distinct Arabic literals in screens/widgets vs ~100 l10n catalog keys, so English mode is mostly Arabic with LTR layout. Only home, new chat, settings, call, media bubbles are translated.

## Goal 2 sweep expansion (Dec 4)
Private sheets (DeveloperQrSheet, BotDetailsSheet, AddMembersSheet, InviteSheet) made public (rename only) and added to the sweep. Bug: bot username rendered as 'name@' in RTL (bidi), fixed with an LRM prefix. Invite sheet action row wraps 'تجديد الرمز' at 1.6x text (acceptable). Not yet covered: video_screen (plugin), album_preview (files), dialogs.

## Round 4 (Dec 4): populated chat list in sweep
Sweep now serves fake REST data (FakeRest in test/support/fake_session.dart); chats list rendered with rows. Fix: ListTile trailing column in chats_screen got a max width and min size (assertion 'trailing consumes the entire tile width' in populated list).
