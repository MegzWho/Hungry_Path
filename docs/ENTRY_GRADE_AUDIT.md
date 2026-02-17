# Entry Grade Audit

## Scope and method
- Scope: static review of tracked files and folders.
- Method: file name and structure inspection only. No runtime execution, linting, or coverage analysis.
- Entry definition: functional folders and source or config files that represent behavior. Binary assets and generated artifacts are graded in aggregate.

## Grading rubric
- A: clear purpose, documented or tested, and low ambiguity.
- B: implemented and organized, but limited direct tests or docs.
- C: present but sparse, placeholder, or heavily dependent on external setup.
- D: generated or environment specific; not intended for direct review.

## Root and tooling entries
| Entry | Grade | Notes |
| --- | --- | --- |
| .github/workflows/flutter.yml | B | CI workflow present; not reviewed in execution. |
| .gitignore | B | Standard ignores; no audit of completeness. |
| .metadata | D | Flutter generated metadata. |
| analysis_options.yaml | B | Lint configuration present. |
| pubspec.yaml | B | Dependency manifest present. |
| pubspec.lock | D | Generated lockfile. |
| README.md | B | Project overview and setup documented. |
| Documentations/ | A | Detailed testing guide for thesis evaluation. |
| docs/ | B | Documentation hub; expanded in this update. |
| assets/ | C | Placeholders only (.gitkeep). |
| scripts/ | C | Single script; purpose is narrow. |
| schema.sql | C | Snapshot reference; no migration linkage noted. |
| lib/ | B | Main application source tree. |
| test/ | B | Unit and widget tests present, limited coverage. |
| supabase/ | B | Migrations and edge function present; see notes below. |
| android/ | C | Platform scaffolding and manifests. |
| ios/ | C | Platform scaffolding and assets. |
| macos/ | C | Platform scaffolding and assets. |
| linux/ | C | Platform scaffolding and runner. |
| windows/ | C | Platform scaffolding and runner. |
| web/ | C | Web bootstrap files and icons. |

## App entry points and wiring
| Entry | Grade | Notes |
| --- | --- | --- |
| lib/main.dart | B | Startup wiring and service init; needs runtime validation. |
| lib/app.dart | B | Root widget and theme setup; no direct tests. |
| lib/router/app_router.dart | B | Centralized routing configuration. |
| lib/providers/providers.dart | B | Provider aggregation and wiring. |

## Core layer (lib/core)
| Entry | Grade | Notes |
| --- | --- | --- |
| lib/core/accessibility/ | B | Accessibility helpers defined. |
| lib/core/analytics/ | B | Metrics and performance tracking utilities. |
| lib/core/animations/ | B | Shared animations. |
| lib/core/config/ | B | Environment loading; depends on external config. |
| lib/core/constants/ | B | Theme, strings, spacing, and bounds. |
| lib/core/error/ | B | Error types and result helpers. |
| lib/core/extensions/ | B | Context extensions. |
| lib/core/utils/ | B | Domain helpers for cuisine, distance, time. |

## Data and domain layers
| Entry | Grade | Notes |
| --- | --- | --- |
| lib/data/local/ | B | Local cache and Hive initialization. |
| lib/data/models/ | B | Data models for restaurants, reviews, and profiles. |
| lib/data/repositories/ | B | Repository abstractions. |
| lib/domain/restaurant_recommendation_service.dart | B | Domain logic entry point. |

## Services (lib/services)
| Entry | Grade | Notes |
| --- | --- | --- |
| lib/services/connectivity_service.dart | B | Connectivity checks. |
| lib/services/consent_service.dart | B | Consent management. |
| lib/services/favorites_service.dart | B | Favorites orchestration. |
| lib/services/location_service.dart | B | Location access and permissions. |
| lib/services/map_tile_cache_service.dart | B | Map tile caching; depends on storage. |
| lib/services/navigation_service.dart | B | External navigation integration. |
| lib/services/onboarding_service.dart | B | Onboarding state persistence. |
| lib/services/photo_service.dart | B | Photo handling. |
| lib/services/places_service.dart | B | Places API integration; external dependency. |
| lib/services/session_service.dart | B | Session management. |
| lib/services/share_service.dart | B | Share intents. |
| lib/services/supabase_service.dart | B | Supabase client setup; external dependency. |
| lib/services/user_preference_service.dart | B | User preference persistence. |

## Feature areas (lib/features)
| Entry | Grade | Notes |
| --- | --- | --- |
| lib/features/admin/ | B | Admin and metrics dashboards. |
| lib/features/auth/ | B | Login, signup, and OTP flow. |
| lib/features/evaluation/ | B | Quality survey screen. |
| lib/features/favorites/ | B | Favorites list and UI. |
| lib/features/home/ | B | Main menu screen. |
| lib/features/map/ | B | Map screen. |
| lib/features/onboarding/ | B | Onboarding flow and widgets. |
| lib/features/preferences/ | B | Preferences screen. |
| lib/features/privacy/ | B | Privacy policy screen. |
| lib/features/restaurants/ | B | Restaurant list, detail, and submission flow. |
| lib/features/reviews/ | B | Reviews list and inputs. |
| lib/features/splash/ | B | Splash screen. |

## Shared widgets (lib/widgets/common)
| Entry | Grade | Notes |
| --- | --- | --- |
| lib/widgets/common/ | B | Shared UI components; partial widget test coverage. |

## Tests (test/)
| Entry | Grade | Notes |
| --- | --- | --- |
| test/unit/ | B | Utility and model tests present. |
| test/widget/ | B | Widget tests for select components. |
| test/widget_test.dart | B | Baseline widget test. |

## Backend (supabase/)
| Entry | Grade | Notes |
| --- | --- | --- |
| supabase/migrations/ | B | Migration history is present. |
| supabase/functions/ai-review-submission/ | B | Edge function code present. |
| supabase/.temp/ | D | Local CLI state and environment data. |

## Audit notes and follow ups
- Detailed per-file grading for lib/, supabase/, and test/ is in docs/ENTRY_GRADE_AUDIT_DETAIL.md.
- supabase/.temp contains CLI state and may include environment specific data; consider excluding it from version control if it should stay local.
- Several service and feature areas depend on external configuration (Maps keys, Supabase) and need runtime validation.
- Test coverage exists but is limited to a subset of features and widgets.


