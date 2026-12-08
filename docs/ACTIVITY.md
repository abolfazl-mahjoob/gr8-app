# P10 — Learner activity, communications and settings

## Design direction

Use the existing Persian RTL learner shell, shared brand tokens, Lucide
geometry and account navigation. The activity center uses a restrained
level/XP overview and achievement cards, a two-pane desktop inbox with a
single-pane compact detail, and a notification feed. Settings is reachable
from the current account, not a second account or navigation stack. The
activity entry stays out of compact bottom navigation. No invented user
rank, public leaderboard, reward rules, local grading or points awards.

## Authority and safety

The academy Main gamification and notification modules are scaffolds; no
approved native projection for these services or messaging is published.
The client defines application ports only. The optional ActivityAccess
adapter is absent by default. Each view binds to the current native
account/session/device and exact expiry. Validate bounded records and
unique identities, reject mismatched responses, clear data on invalidation,
identity replacement, identity-state changes, backgrounding and route disposal. No private backend
contract is copied. Real source must scope each query to the authenticated
learner and enforce teacher/course messaging rights, notification ownership,
revision conflicts and idempotent exact command IDs. An ambiguous write
retains the original command in memory; no automatic resend or invented
success. No plaintext message or token cache. Reopening requires a fresh
authorized read; cross-restart outbox is not included.

The recent window can expand up to 200 conversations, 300 notices and
200 messages per conversation, at most 2,000 messages in total, with bounded
IDs/content and retained row validation. The adapter exposes authorized
recipients for new conversations and ordered updates; revisions prevent
stale data replacing newer receipts, including during exact retries.
Full cursor history, rich attachments, real-time transport integration and
global unread totals require approved contracts.
Counts in the UI refer to loaded rows, not unseen server records.
Preferences are server-confirmed only. Security notices cannot be disabled.
OS push permission, token registration/rotation/revocation, delivery and
deep-link handling require reviewed native provider and backend adapters;
the account push preference alone does not grant OS permission. No fake
notifications or provider credentials. No arbitrary notification links.

Local theme settings work independently of the remote adapter and share
the existing app theme owner. System/light/dark are stored using the
existing native storage dependency, serialized and read back; failure
leaves the current-process preference working and visible as unconfirmed.
The setting is device-wide and contains no credentials or account data.
Persian is the only supported locale; do not advertise a nonfunctional
language switch. Security and device settings reuse P02 routes.

## Acceptance

Unit fixtures cover denied and swapped sessions, malformed records,
capability gating, bounded older-message expansion, exact retry, no local
XP change and revocation. Widget tests exercise responsive rewards, inbox,
notification read, theme owner and server-confirmed preference; capture
screenshots in affected CI. Native storage tests cover serialized theme
writes and key isolation. Actual Flutter CI and native build evidence are
required before development handoff. Real service integration, installed
push permission and delivery, persistence on real devices, owner visual
review and platform UX acceptance remain open. No server, schema, Docker,
Staging or production activation change.

## P10 correction — deployed source parity (2026-12-09)

Authority: https://gr8.academy/app. The live app was opened interactively and the challenges, achievements, reminders, rewards, league, friends and announcements screens were inspected. The deployed component chunk is `/_next/static/chunks/780-73c6b9a83934ba69.js` and stylesheet `/_next/static/css/dfaf72b36462534d.css`. Both were fetched from the live origin. The Academy repository Main `a7621f13701e0dbe8bcb332d8f9390e0a11b2db5` contains a placeholder /app page; the import document explicitly excludes the original learner web source. Eight relevant branches also lacked the full components. The deployed minified code and CSS, not an earlier prototype repository, are the verified design source. The original unminified TypeScript and deployment commit have not been established.

The native implementation reuses the P03 HUD and mission cards; challenges, achievement filters, the 28-day calendar, non-monetary frame shop, opt-in weekly league, friend goals, reminders and announcements share the authenticated activity route, source and snapshot. The companion follows the published SVG geometry with a native painter, and pastel heroes, medal tiles, gaps and rounded cards follow the deployed CSS. Layout adapts to native targets and larger text. No private web bundle, font or package dependency is copied. Cosmetic frame purchases and equipment, league membership, friend goals and reminder scheduling use exact revision-bound commands; no local awards or optimistic mutations. The optional projection is an application shape only, pending reviewed real SDK support. The server must authorize every transaction, publish only consented pseudonyms, validate time zones and eligibility, and keep rewards independent of entitlements. Real OS notification scheduling and global note destination remain separate acceptance gates. Branded visual comparison and real-device tests remain required.

Synthetic fixtures exercise every added game action, stale/invalid prices, insufficient balance, exact idempotent retry, no client XP changes, opt-in and withdrawal, schedule bounds, revocation and missing projection. Widget review covers each reference screen with desktop/mobile captures. No actual user values or demo ledger are registered in application composition. Profile-frame application outside the shop preview requires the account-profile projection; global note navigation and actual reminder delivery remain explicit gates. The local execution environment has no Dart/Flutter SDK and cannot resolve the SDK archive host, so CI must establish formatting, analysis and test evidence before development merge.
