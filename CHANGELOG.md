# Changelog

All notable changes to the Golfer application will be documented in this file.

## [1.0.3+4] - 2026-12-25

### Added
- **Sprint 10: Laser Rangefinder Target Pin Magnifier View**:
  - Domain optical engine (`PinMagnifierUseCase`) providing `1x` / `2x` / `4x` digital crosshair zoom scaling, geographic coordinate offset round-tripping, 16-point compass bearing calculation, raw vs slope/wind-adjusted "plays-like" yardage, tournament legal slope toggle, pin seeker acquisition state machine (`scanning`, `acquiring`, `locked`), confidence percentage, and bag-aware club recommendation.
  - Interactive `MagnifierViewport` custom painter displaying zoomed green contours, approach apron, greenside bunkers, front/center/back pin markers, optical lens framing, and switchable reticles (`Crosshair`, `Pin Seeker`, `Brackets`) with pan/drag and double-tap lock gestures.
  - `PinTelemetryPanel`, `PinControlsBar` (zoom `SegmentedButton`, reticle chips, zoom-scaled micro-nudge D-pad, slope & haptic lock toggles), and offline-first SQLite `pin_sighting_logs` history (`PinHistoryModal`).
  - Non-blocking `HapticFeedback` double-pulse vibration confirmation on pin lock with injectable callback for deterministic unit tests.
  - Integrated into `ServiceLocator`, `RangefinderView` (portrait overlay launch badge and landscape side panel button), `ScorecardView`, and `SettingsView` with full Dark/Light mode parity and 800x360dp landscape safety.
  - Added automated unit and widget tests (`test/unit/pin_magnifier_test.dart`, `test/widget/pin_magnifier_view_test.dart`).

## [1.0.2+3] - 2026-12-10

### Added
- **Sprint 9: Stableford Quota Tournament Flight Engine**:
  - Domain scoring engine (`StablefordQuotaUseCase`) computing per-player 18-hole point targets using the `36 - Handicap Index` or `36 - Course Handicap` formula.
  - Configurable scoring scales: Standard Stableford (Bogey 1, Par 2, Birdie 3, Eagle 4, Albatross 5) and Chicago Bonus (Birdie 4, Eagle 8, Albatross 12).
  - Real-time mid-round +/- quota pace indicator comparing cumulative points earned against expected pace thru any cut-off hole (`1..18`), overall quota deficit, points remaining needed, and pairwise zero-sum settlement purse.
  - Interactive `QuotaCockpitCard`, `QuotaLeaderboardCard`, `QuotaHoleMatrix` with inline per-hole stroke adjustments, `QuotaRulesModal`, and offline-first SQLite `stableford_quota_logs` snapshot history (`QuotaHistoryModal`).
  - Integrated into `ServiceLocator`, `ScorecardView`, and `SettingsView` with full Dark/Light theme parity and 800x360dp landscape safety.
  - Added automated unit and widget tests (`test/unit/stableford_quota_test.dart`, `test/widget/stableford_quota_view_test.dart`).
- **Database Stability**:
  - Added single-flight database open mutex in `DatabaseHelper` to prevent concurrent `openDatabase` initialization contention.

## [1.0.1+2] - 2026-11-18

### Added
- **Sprint 8: Wind Vector Compass HUD & True Crosswind Resolver**:
  - Vector decomposition engine calculating headwind, tailwind, and crosswind knots from atmospheric wind bearing and hole heading.
  - Interactive vector compass rose HUD with cardinal dial ticks, hole line arrow, wind source vector, and center velocity badge.
  - Aerodynamic yardage delta and true "play-as" distance calculations with club adjustment recommendations (+1, +2, -1 clubs).
  - Crosswind lateral drift estimation and caddie aim offset recommendations (e.g. "Aim 6.5y Right of Pin into crosswind").
  - Atmospheric wind presets for quick calibration (Links Coastal Gale, Inland Right Cross, Downwind Assist, Dawn Patrol Calm, Quartering Water Hazard).
  - Offline-first SQLite persistence for logging shot vector calculations and viewing history.
  - Multi-unit conversion support (Knots, MPH, M/S, KM/H).
  - Responsive 360dp landscape safety and zero-color-hardcoding theme integration.
  - Full automated unit and widget test suite covering aerodynamic math, controller state, and landscape viewport rendering.
- **CI/CD & GitHub Actions Release Pipeline**:
  - Automated release workflow in `.github/workflows/release.yml` for building release APKs on tag push and attaching them to GitHub Releases.

## [1.0.0+1] - 2026-11-18

### Initial Production Release
- Multi-player golf flight management (up to 4 players).
- Digital scorecard with live gross/net scoring and hole stepper navigation.
- GPS Rangefinder with satellite map visualization and touch crosshair.
- AI Caddie strategy engine with shot recommendations and hazard analysis.
- Social clubhouse feed and bag calibrator.
- Sprints 1 through 7: Nassau Side-Bet Calculator, Green Reading Simulator, Swing Tempo Trainer, USGA Handicap Differential, Skins Pot Splitter, Wolf Game Mode, and Club Gapping Matrix.
