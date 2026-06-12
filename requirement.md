# Cricket Scoring App — Product & Technical Requirements

## 1. Overview

A cricket scoring application that lets users:

- Select playing XI
- Record ball-by-ball cricket scoring
- Show live score
- Generate scorecards
- Track basic player and team statistics

The app must be designed so it can later support other sports, club management, event registrations, paid tournaments, and advanced analytics.

---

## 2. Core Design Principle

Do not build the app as a simple CRUD app only.

The scoring system should be based on **domain events**.

Instead of only storing total runs, wickets, and overs, store every scoring action as an event.

Example:

```text
DeliveryRecorded
WicketRecorded
ExtraRecorded
BatterChanged
BowlerChanged
InningsStarted
InningsEnded
MatchCompleted
DeliveryCorrected
```

The scorecard, live score, player stats, and match result should be calculated from these events.

This allows:

- Undo
- Edit history
- Offline scoring
- Recalculation of scorecards
- Better audit trail
- Easier future extension

---

## 3. Target Users

### 3.1 App User

A person who logs into the app.

Examples:

- Player
- Team admin
- Tournament organiser
- Scorer
- Viewer

### 3.2 Player

A player is a cricket participant.

Important: A player profile may exist without a linked login account.

For example, a team admin can create player profiles for teammates who have not joined the app yet.

### 3.3 Team Admin

Can create and manage a team.

### 3.4 Tournament Organiser

Can create tournaments, add teams, manage fixtures, and assign scorers.

### 3.5 Scorer

Can score assigned matches.

### 3.6 Viewer

Can view public tournaments, fixtures, scores, and scorecards.

---

## 4. MVP Functional Requirements

## 4.1 Authentication

Users should be able to:

- Sign up
- Log in
- Log out
- Reset password
- Update profile
- Use email authentication for MVP
- Add Google or Apple login later

### Required User Fields

```text
id
full_name
email
phone
avatar_url
created_at
updated_at
```

---

## 4.2 Player Profiles

Users should be able to create and manage player profiles.

A player profile may optionally link to a user account.

### Player Profile Fields

```text
id
user_id nullable
display_name
full_name
profile_photo_url
date_of_birth nullable
batting_style
bowling_style
primary_role
created_by
created_at
updated_at
```

### Player Roles

```text
batter
bowler
all_rounder
wicketkeeper
unknown
```

### Batting Style

```text
right_hand_bat
left_hand_bat
unknown
```

### Bowling Style

```text
right_arm_fast
right_arm_medium
right_arm_spin
left_arm_fast
left_arm_medium
left_arm_spin
wicketkeeper
unknown
```

---

## 4.3 Team Management

Users should be able to:

- Create a team
- Edit team details
- Add players to a team
- Remove players from a team
- Assign team roles
- View team squad
- View team matches
- View basic team stats

### Team Fields

```text
id
name
short_name
logo_url
location
home_ground
team_type
created_by
created_at
updated_at
```

### Team Member Fields

```text
id
team_id
player_profile_id
user_id nullable
role
status
joined_at
created_at
updated_at
```

### Team Member Roles

```text
owner
admin
captain
vice_captain
player
scorer
```

### Team Member Status

```text
active
inactive
invited
removed
```

---

## 4.4 Tournament Management

Users should be able to:

- Create a tournament
- Edit tournament details
- Add teams to tournament
- Remove teams from tournament
- Create fixtures
- View tournament table
- View tournament matches
- View tournament statistics

### Tournament Fields

```text
id
name
description
location
start_date
end_date
ball_type
format
overs_per_innings
visibility
status
created_by
created_at
updated_at
```

### Tournament Format

```text
friendly
round_robin
knockout
league
custom
```

### Ball Type

```text
leather
tennis
indoor
other
```

### Tournament Status

```text
draft
published
in_progress
completed
cancelled
```

### Visibility

```text
public
private
unlisted
```

---

## 4.5 Match Management

Users should be able to:

- Create a match
- Link match to tournament, optional
- Select two teams
- Select venue
- Select overs
- Select playing XI
- Record toss result
- Start match
- Pause match
- Complete match
- Abandon match
- View match result

### Match Fields

```text
id
tournament_id nullable
team_a_id
team_b_id
venue
scheduled_at
overs_per_innings
status
toss_winner_team_id nullable
toss_decision nullable
winner_team_id nullable
result_summary nullable
created_by
created_at
updated_at
```

### Match Status

```text
scheduled
toss_completed
in_progress
innings_break
paused
completed
abandoned
cancelled
```

### Toss Decision

```text
bat
bowl
```

---

## 4.6 Match Players

Before starting the match, the scorer or captain should select playing players.

### Match Player Fields

```text
id
match_id
team_id
player_profile_id
is_playing_xi
is_substitute
batting_position nullable
is_captain
is_wicketkeeper
created_at
updated_at
```

---

## 4.7 Innings

A match should have one or more innings.

MVP should support standard two-innings limited overs cricket:

- Team A bats
- Team B bats
- Team B chases target

### Innings Fields

```text
id
match_id
batting_team_id
bowling_team_id
innings_number
status
target_runs nullable
started_at nullable
ended_at nullable
created_at
updated_at
```

### Innings Status

```text
not_started
in_progress
completed
declared
abandoned
```

---

## 4.8 Ball-by-Ball Scoring

The scorer should be able to record:

- Dot ball
- Runs from bat: 1, 2, 3, 4, 5, 6
- Wide
- No-ball
- Bye
- Leg bye
- Penalty runs
- Wicket
- Batter change
- Bowler change
- Undo last delivery
- Edit previous delivery
- Add delivery note

### Delivery Fields

```text
id
client_event_id
match_id
innings_id
over_number
ball_number
legal_ball_number
striker_id
non_striker_id
bowler_id
runs_off_bat
extras
extra_type nullable
is_legal_delivery
wicket_type nullable
dismissed_player_id nullable
fielder_id nullable
notes nullable
created_by
created_at
updated_at
synced_at nullable
```

### Extra Types

```text
wide
no_ball
bye
leg_bye
penalty
```

### Wicket Types

```text
bowled
caught
lbw
run_out
stumped
hit_wicket
retired_hurt
retired_out
obstructing_field
handled_ball
timed_out
```

### Important Scoring Rules

- Wide does not count as a legal ball.
- No-ball does not count as a legal ball.
- Bye counts as a legal ball unless combined with no-ball.
- Leg bye counts as a legal ball unless combined with no-ball.
- Runs off bat should count toward batter.
- Extras should count toward team total.
- Wickets should update innings state.
- Strike should rotate on odd completed runs.
- Strike should rotate at end of over.
- Bowler should change at end of over.
- Innings should end when all wickets fall, overs finish, or target is reached.

---

## 4.9 Score Correction and Audit

The scorer should be able to undo or correct scoring events.

Do not delete original scoring data silently.

Use correction records.

### Score Correction Fields

```text
id
match_id
innings_id
delivery_id
correction_type
previous_payload
new_payload
reason nullable
created_by
created_at
```

### Correction Types

```text
undo
edit_delivery
delete_delivery
restore_delivery
```

---

## 4.10 Live Score

The app should display live score during scoring.

### Live Score Requirements

Show:

- Batting team
- Bowling team
- Current runs
- Current wickets
- Overs
- Run rate
- Target
- Required run rate
- Striker
- Non-striker
- Current bowler
- Last six balls
- Partnership
- Fall of wickets
- Extras summary

---

## 4.11 Scorecard

The app should generate a match scorecard.

### Batting Scorecard

Show:

```text
batter
runs
balls
fours
sixes
strike_rate
dismissal
```

### Bowling Scorecard

Show:

```text
bowler
overs
maidens
runs_conceded
wickets
economy
wides
no_balls
```

### Other Scorecard Sections

Show:

```text
extras
fall_of_wickets
partnerships
toss
result
venue
date
```

---

## 4.12 Statistics

MVP should calculate basic statistics.

### Player Batting Stats

```text
matches
innings
runs
balls
highest_score
average
strike_rate
fours
sixes
fifties
hundreds
ducks
```

### Player Bowling Stats

```text
matches
innings
overs
maidens
runs_conceded
wickets
best_bowling
average
economy
strike_rate
three_wicket_hauls
five_wicket_hauls
```

### Player Fielding Stats

```text
catches
run_outs
stumpings
```

### Team Stats

```text
matches
wins
losses
ties
no_results
runs_for
runs_against
wickets_taken
wickets_lost
```

### Tournament Table

```text
team_id
played
won
lost
tied
no_result
points
net_run_rate
```

---

## 5. Non-Functional Requirements

## 5.1 Offline Support

The scorer should be able to score a match even with poor internet.

MVP should support:

- Local scoring events saved on device
- Sync queue
- Retry failed sync
- Prevent duplicate delivery events with `client_event_id`
- Show sync status to scorer

Recommended local database:

```text
Drift
Isar
SQLite
```

Preferred for MVP: **Drift** if strong relational local queries are needed.

> Implementation note: the project currently uses the **`sqlite3`** package
> directly (no code generation) for the append-only event log + sync outbox.
> See section 21 for the rationale.

---

## 5.2 Realtime

Public viewers should see score updates live.

Use Supabase Realtime for:

- Match score changes
- Delivery events
- Match status changes

Recommended approach:

- Store delivery events in PostgreSQL.
- Publish derived live score updates through a `match_live_scores` table or view.
- Subscribe Flutter app to match-specific changes.

---

## 5.3 Security

Use Supabase Row Level Security.

Rules required:

- Users can update their own profile.
- Team owners/admins can update their own teams.
- Team admins can add/remove team members.
- Tournament organisers can manage their tournaments.
- Scorers can only score assigned matches.
- Public users can only view public tournaments and matches.
- Private player contact details should not be publicly readable.

---

## 5.4 Performance

The app should:

- Record a delivery instantly on the device.
- Update local live score immediately.
- Sync to Supabase in the background.
- Avoid recalculating full scorecard from scratch on every screen render.
- Use derived read models for live score and scorecard.

---

## 5.5 Reliability

The app should:

- Not lose scoring events.
- Prevent duplicate event sync.
- Support undo.
- Support match recovery after app crash.
- Keep audit history for score corrections.
- Make match completion idempotent.

---

## 6. Suggested Supabase Tables

```sql
profiles
player_profiles
teams
team_members
tournaments
tournament_teams
matches
match_players
innings
deliveries
score_corrections
match_live_scores
player_match_stats
team_match_stats
player_career_stats
tournament_standings
audit_logs
```

---

## 7. Suggested Supabase Storage Buckets

```text
avatars
team-logos
tournament-assets
match-media
```

---

## 8. Suggested Edge Functions

### `finalise-match`

Purpose:

- Validate match state
- Determine winner
- Calculate final result summary
- Update team stats
- Update player stats
- Update tournament standings

### `recalculate-scorecard`

Purpose:

- Rebuild scorecard from delivery events
- Useful after corrections

### `sync-scoring-events`

Purpose:

- Accept batched scoring events from device
- Deduplicate using `client_event_id`
- Validate scorer permission
- Save events transactionally

### `generate-fixtures`

Purpose:

- Generate round robin or knockout fixtures for tournament

---

## 9. Flutter App Structure

Recommended feature-first structure:

```text
lib/
  app/
    app.dart
    router.dart
    theme.dart

  core/
    errors/
    network/
    storage/
    auth/
    permissions/
    utils/

  features/
    auth/
    profiles/
    teams/
    tournaments/
    matches/
    scoring/
    scorecard/
    statistics/
    settings/

  domain/
    cricket/
      entities/
      value_objects/
      events/
      rules/
      services/
      scoring_engine.dart
      score_calculator.dart
      scorecard_builder.dart

  infrastructure/
    supabase/
    local_db/
    repositories/
    sync/
```

---

## 10. Flutter State Management

Recommended: **Riverpod**

Reasons:

- Works well with Flutter
- Good testability
- Easy dependency injection
- Clean separation between UI and application logic
- Suitable for feature modules

Alternative: Bloc is also acceptable, especially if the team prefers explicit event/state patterns.

---

## 11. Domain Layer Requirements

The cricket scoring engine must be pure Dart.

It should not depend on:

- Flutter widgets
- Supabase SDK
- Local database packages
- UI state management

The scoring engine should accept current match state plus scoring event and return updated match state.

Example:

```dart
final updatedState = scoringEngine.apply(
  currentState,
  DeliveryRecorded(...),
);
```

This makes the scoring logic:

- Testable
- Reusable
- Easier to port
- Safer to maintain
- Extendable for other sports later

---

## 12. MVP Screens

## 12.1 Auth Screens

- Login
- Register
- Forgot password

## 12.2 Home

- My teams
- My tournaments
- Upcoming matches
- Recent matches

## 12.3 Team Screens

- Team list
- Create team
- Team detail
- Team squad
- Add player
- Edit player role

## 12.4 Player Screens

- Player profile
- Player stats
- Match history

## 12.5 Tournament Screens

- Tournament list
- Create tournament
- Tournament detail
- Add teams
- Fixtures
- Points table

## 12.6 Match Screens

- Create match
- Match setup
- Select playing XI
- Toss setup
- Live scoring
- Live score
- Scorecard
- Match result

## 12.7 Scoring Screen

The scoring screen should be optimised for fast input.

Required controls:

- 0, 1, 2, 3, 4, 6
- Wide
- No-ball
- Bye
- Leg bye
- Wicket
- Undo
- Change batter
- Change bowler
- End innings
- Match notes

---

## 13. MVP User Flows

## 13.1 Create Team Flow

```text
Login
Create Team
Add team name
Add logo optional
Add players
Assign captain/admin
Save team
```

## 13.2 Create Tournament Flow

```text
Login
Create Tournament
Add tournament details
Select format
Set overs
Add teams
Generate or manually create fixtures
Publish tournament
```

## 13.3 Score Match Flow

```text
Open match
Select playing XI
Record toss
Select opening batters
Select opening bowler
Start innings
Record deliveries
End innings
Start chase
Record deliveries
Complete match
Generate result
Update stats
```

---

## 14. Permissions Matrix

| Action | Owner | Team Admin | Tournament Organiser | Scorer | Player | Viewer |
|---|---:|---:|---:|---:|---:|---:|
| Create team | Yes | Yes | Yes | No | Yes | No |
| Edit team | Yes | Yes | No | No | No | No |
| Add team member | Yes | Yes | No | No | No | No |
| Create tournament | Yes | No | Yes | No | No | No |
| Add team to tournament | Yes | No | Yes | No | No | No |
| Create match | Yes | No | Yes | No | No | No |
| Select playing XI | Yes | Yes | Yes | Yes | No | No |
| Score match | Yes | No | Yes | Yes | No | No |
| View public score | Yes | Yes | Yes | Yes | Yes | Yes |
| Correct score | Yes | No | Yes | Yes | No | No |

---

## 15. Suggested Implementation Phases

## Phase 1: Foundation

- Set up Flutter project
- Set up Supabase project
- Configure authentication
- Create initial database schema
- Add RLS policies
- Create app routing
- Create base theme
- Create repository structure

## Phase 2: Teams and Players

- User profile
- Player profile
- Create team
- Add team members
- Team detail page
- Team squad page

## Phase 3: Tournaments and Matches

- Create tournament
- Add teams to tournament
- Create match
- Select playing XI
- Toss setup

## Phase 4: Scoring Engine

- Build pure Dart scoring engine
- Add delivery event model
- Add innings state model
- Add score calculation
- Add unit tests
- Add scoring screen

## Phase 5: Supabase Sync

- Save deliveries to local DB
- Sync deliveries to Supabase
- Add `client_event_id`
- Add realtime score updates
- Add conflict handling basics

## Phase 6: Scorecard and Stats

- Generate scorecard
- Calculate player match stats
- Calculate team match stats
- Update tournament standings
- Display basic leaderboards

## Phase 7: Polish and Release

- Improve UI/UX
- Add validation
- Add loading/error states
- Add basic analytics
- Add crash reporting
- Prepare test data
- Prepare app store builds

---

## 16. Acceptance Criteria

## 16.1 Team Management

- User can create a team.
- User can add players to a team.
- User can assign team roles.
- User can view a team squad.

## 16.2 Tournament Management

- User can create a tournament.
- User can add teams to a tournament.
- User can create tournament matches.
- User can view fixtures.

## 16.3 Match Setup

- User can select two teams.
- User can select playing XI.
- User can record toss.
- User can start match.

## 16.4 Scoring

- Scorer can record legal deliveries.
- Scorer can record wides and no-balls.
- Scorer can record byes and leg byes.
- Scorer can record wickets.
- Scorer can undo last delivery.
- App correctly calculates score, wickets, and overs.
- App correctly handles strike rotation.
- App correctly handles innings completion.
- App correctly determines match result.

## 16.5 Scorecard

- App displays batting scorecard.
- App displays bowling scorecard.
- App displays extras.
- App displays fall of wickets.
- App displays match result.

## 16.6 Realtime

- Public viewer can see live score updates.
- Score updates appear without manual refresh.

## 16.7 Offline

- Scorer can record deliveries without internet.
- Events sync when internet returns.
- Duplicate events are not created after retry.

---

## 17. Testing Requirements

## Unit Tests

Required for:

- Scoring engine
- Strike rotation
- Over completion
- Extras
- Wickets
- Innings end
- Match result
- Net run rate
- Scorecard generation

## Integration Tests

Required for:

- Team creation
- Player creation
- Match creation
- Scoring event sync
- Scorecard generation

## Manual QA

Required scenarios:

- T20 match completed normally
- Chase completed before full overs
- All out
- Wide and no-ball handling
- Run out
- Undo delivery
- Offline scoring and sync
- Score correction after match

---

## 18. Future Extensions

The architecture should support future modules:

- Multi-sport scoring
- Club membership
- Paid tournament registration
- Sponsorship banners
- Player availability
- Team chat
- Match highlights
- Video uploads
- Advanced analytics
- Umpire management
- Ground booking
- Awards
- Rankings
- Web admin dashboard

---

## 19. Technical Decisions

## Chosen MVP Stack

```text
Flutter + Dart
Supabase Auth
Supabase PostgreSQL
Supabase Realtime
Supabase Storage
Supabase Edge Functions
Local DB for offline scoring
```

## Recommended State Management

```text
Riverpod
```

## Recommended Local DB

```text
Drift
```

## Recommended Architecture Style

```text
Feature-first Flutter structure
Domain-driven design
Event-based scoring
Repository pattern
Offline-first scoring workflow
Supabase-backed sync
```

---

## 20. Notes for Implementation Agent

The highest-risk part of the app is not authentication or CRUD screens. The highest-risk part is the cricket scoring engine.

Build the scoring engine first with strong unit tests.

The app should treat delivery events as the source of truth.

Avoid putting scoring rules directly inside Flutter widgets.

Avoid tightly coupling the domain layer to Supabase.

Keep these boundaries clear:

```text
UI layer
Application layer
Domain layer
Infrastructure layer
```

The MVP can be simple visually, but the scoring logic must be correct, testable, and reliable.

---

## 21. Implementation Status

This section tracks how the spec maps onto the current codebase. It is updated as
work progresses; it is not part of the original product spec.

### Done

**Phase 4 — Pure-Dart scoring engine** (`lib/domain/cricket/`)
- Value objects / enums for every domain enum in the spec (`value_objects/enums.dart`).
- Sealed scoring events (`events/scoring_event.dart`): `InningsStarted`,
  `DeliveryRecorded`, `BatterChanged`, `BowlerChanged`, `InningsEnded`,
  `MatchCompleted`.
- Stateless scoring laws (`rules/scoring_rules.dart`): legal-ball detection,
  runs charged to bowler, strike-rotation basis, bowler wicket credit, rates.
- Immutable read-model entities (`entities/`): `MatchState`, `InningsState`,
  `BatterInnings`, `BowlerInnings`, `FallOfWicket`, `Partnership`,
  `DeliveryRecord`.
- `scoring_engine.dart`: `apply(state, event) -> state` + `replay(...)`; handles
  strike rotation, end-of-over rotation, extras, wickets, maidens, auto
  innings-end, and match result (won by runs/wickets/tie).
- `score_calculator.dart` + `scorecard_builder.dart`: derived live-score and
  scorecard read-models (no recomputation from raw events on render).
- Unit tests: 45 passing (`test/domain/`).

**Phase 5 (partial) — Offline-first local DB + sync** (`lib/infrastructure/`)
- `local_db/local_database.dart`: raw `sqlite3` wrapper, WAL, migrations.
- `local_db/scoring_event_store.dart`: durable append-only event log; idempotent
  append via unique `client_event_id`; replay-based rebuild (crash recovery);
  sync outbox + state transitions.
- `sync/scoring_event_codec.dart`: JSON (de)serialisation of events (infra-only).
- `sync/remote_sync_api.dart`: backend interface + DTO + result/error types.
- `sync/sync_engine.dart`: batched push, server-ack-gated sync, retry with
  exponential backoff, in-flight recovery, `SyncStatus` stream.
- `sync/connectivity_monitor.dart`: online/offline stream to wake the engine.
- Unit tests: 16 passing (`test/infrastructure/`), incl. idempotent retry after
  a lost server ack.

### Deviation from spec

- **Local DB:** the spec recommends **Drift**. The project uses the lower-level
  **`sqlite3`** package directly because Drift's required `build_runner` code
  generator fails to compile its build script in the current environment (the
  AOT bootstrap step aborts). `sqlite3` needs no codegen, is lighter, and suits
  an append-only event log + outbox. Drift can be reintroduced later if richer
  relational local queries are needed.

### Not yet started

- Phase 1 app scaffolding: routing, theme, Riverpod DI, `app/` + `core/`.
- Phase 1/Supabase: PostgreSQL schema, RLS policies, storage buckets, edge
  functions, Supabase client wiring under `infrastructure/supabase/`.
- Phases 2–3: auth, profiles, teams, tournaments, matches, playing XI, toss UI.
- Phase 4 UI: scoring screen, live score screen.
- Phase 6: statistics + tournament standings (net run rate).
- Phase 7: polish, analytics, crash reporting, store builds.

---

## 22. Remaining Work — Task Checklist

Legend: `[x]` done · `[ ]` to do. Grouped by area; ordered roughly by the
recommended build sequence.

### 22.1 Domain — scoring engine (mostly done)

- [x] Value objects / enums
- [x] Sealed scoring events
- [x] Stateless scoring rules
- [x] Match / innings / batter / bowler / FoW / partnership entities
- [x] Scoring engine `apply` + `replay`
- [x] Score calculator (live score read-model)
- [x] Scorecard builder (scorecard read-model)
- [x] Unit tests for rotation, overs, extras, wickets, innings end, result, scorecard
- [ ] `DeliveryCorrected` / edit-delivery event + correction records (audit trail)
- [ ] Net run rate calculator (innings + tournament level)
- [ ] Player career/aggregate stats calculator (batting, bowling, fielding)
- [ ] Team stats + tournament standings (points, NRR) calculator
- [ ] Handle bye/leg-bye combined with no-ball (needs multi-extra model)
- [ ] Declarations / abandonment edge cases + super-over (future)

### 22.2 Infrastructure — offline DB + sync (partial)

- [x] SQLite wrapper + migrations
- [x] Append-only event store with `client_event_id` dedup
- [x] Event JSON codec
- [x] Sync outbox + state transitions + in-flight recovery
- [x] Sync engine (batched push, retry/backoff, status stream)
- [x] Connectivity monitor
- [x] Store + sync engine tests
- [ ] Match snapshot cache table (fast resume without full replay)
- [ ] Outbox for non-scoring mutations (teams, tournaments, matches)
- [ ] Repository interfaces shared by local + remote sources

### 22.3 Backend — Supabase

- [ ] PostgreSQL schema for all tables in section 6
- [ ] RLS policies per the section 5.3 rules + section 14 permissions matrix
- [ ] Storage buckets (avatars, team-logos, tournament-assets, match-media)
- [ ] Edge function: `sync-scoring-events` (batch + dedup + permission check)
- [ ] Edge function: `finalise-match`
- [ ] Edge function: `recalculate-scorecard`
- [ ] Edge function: `generate-fixtures`
- [ ] `match_live_scores` table/view for realtime
- [ ] Realtime subscriptions (score, deliveries, match status)
- [ ] Concrete `RemoteSyncApi` implementation calling `sync-scoring-events`
- [ ] Supabase client wiring under `infrastructure/supabase/`
- [ ] Seed / test data scripts

### 22.4 App foundation (Phase 1)

- [ ] `app/app.dart`, `app/router.dart`, `app/theme.dart`
- [ ] Riverpod setup + provider scope + DI for engine/store/sync
- [ ] `core/` modules: errors, network, storage, auth, permissions, utils
- [ ] Environment config / secrets handling
- [ ] App-wide error + loading/empty state widgets
- [ ] Replace default counter `main.dart` + remove default widget test

### 22.5 Auth (Phase 1)

- [ ] Email sign up / log in / log out
- [ ] Reset password
- [ ] Update profile
- [ ] Auth state + route guards
- [ ] Login / Register / Forgot-password screens
- [ ] Google / Apple login (later)

### 22.6 Profiles & teams (Phase 2)

- [ ] Player profiles CRUD (incl. unlinked profiles)
- [ ] Create / edit team
- [ ] Add / remove team members + assign roles + status
- [ ] Team list, detail, squad screens
- [ ] Player profile, stats, match-history screens

### 22.7 Tournaments & matches (Phase 3)

- [ ] Create / edit tournament + add/remove teams
- [ ] Fixtures (manual + generated) and points table
- [ ] Create match (optional tournament link), venue, overs
- [ ] Select playing XI (captain/keeper/batting order)
- [ ] Toss setup + start match
- [ ] Tournament list/detail, fixtures, points-table screens

### 22.8 Scoring & viewing UI (Phase 4)

- [ ] Fast-input scoring screen (0/1/2/3/4/6, wide, no-ball, bye, leg-bye, wicket)
- [ ] Undo / change batter / change bowler / end innings / match notes
- [ ] Wire scoring UI → event store → engine → live read-models
- [ ] Live score screen (all section 4.10 fields)
- [ ] Scorecard screen (batting, bowling, extras, FoW, partnerships, result)
- [ ] Match result screen
- [ ] Sync status indicator for the scorer

### 22.9 Statistics (Phase 6)

- [ ] Persist player_match_stats / team_match_stats on match finalisation
- [ ] Player career stats aggregation + leaderboards
- [ ] Tournament standings (points + net run rate)

### 22.10 Quality, testing & release (Phase 7)

- [ ] Integration tests: team/player/match creation, sync, scorecard generation
- [ ] Manual QA scenarios from section 17
- [ ] Validation, loading/error states across screens
- [ ] Analytics + crash reporting
- [ ] App icons, splash, store metadata, release builds (iOS/Android)
- [ ] CI: format + analyze + test on PRs
