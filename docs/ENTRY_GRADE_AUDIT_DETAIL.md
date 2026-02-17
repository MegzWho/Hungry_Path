# Entry Grade Audit - Detailed

## Scope and method
- Scope: per-file audit for lib/, supabase/, and test/.
- Method: file name and structure inspection only. No runtime execution, linting, or coverage analysis.
- Entry definition: files that represent behavior or configuration; generated or local state files are graded accordingly.

## lib/
### Entry points
| Entry | Grade | Notes |
| --- | --- | --- |
| lib/app.dart | B | Root widget and theme/router setup. |
| lib/main.dart | B | App entry point and startup wiring. |

### core
| Entry | Grade | Notes |
| --- | --- | --- |
| lib/core/accessibility/accessibility_utils.dart | B | Accessibility helper. |
| lib/core/analytics/analytics_service.dart | B | Analytics and performance tracking. |
| lib/core/analytics/device_benchmark.dart | B | Analytics and performance tracking. |
| lib/core/analytics/metrics_storage.dart | B | Analytics and performance tracking. |
| lib/core/analytics/performance_event.dart | B | Analytics and performance tracking. |
| lib/core/analytics/performance_tracker.dart | B | Analytics and performance tracking. |
| lib/core/animations/app_animations.dart | B | Animation definitions. |
| lib/core/config/app_env.dart | B | Environment configuration. |
| lib/core/constants/app_colors.dart | B | App constants and theme. |
| lib/core/constants/app_spacing.dart | B | App constants and theme. |
| lib/core/constants/app_strings.dart | B | App constants and theme. |
| lib/core/constants/app_theme.dart | B | App constants and theme. |
| lib/core/constants/app_typography.dart | B | App constants and theme. |
| lib/core/constants/geo_bounds.dart | B | App constants and theme. |
| lib/core/error/app_errors.dart | B | Error types and handling. |
| lib/core/error/error_handler.dart | B | Error types and handling. |
| lib/core/error/result.dart | B | Error types and handling. |
| lib/core/extensions/context_extensions.dart | B | Context extensions. |
| lib/core/utils/cuisine_utils.dart | B | Utility helpers. |
| lib/core/utils/data_verification.dart | B | Utility helpers. |
| lib/core/utils/distance_utils.dart | B | Utility helpers. |
| lib/core/utils/time_utils.dart | B | Utility helpers. |

### data
| Entry | Grade | Notes |
| --- | --- | --- |
| lib/data/local/hive_service.dart | B | Local persistence or cache. |
| lib/data/local/restaurant_cache_repository.dart | B | Local persistence or cache. |
| lib/data/models/restaurant.dart | B | Data model. |
| lib/data/models/restaurant_filter.dart | B | Data model. |
| lib/data/models/restaurant_submission.dart | B | Data model. |
| lib/data/models/review.dart | B | Data model. |
| lib/data/models/user_profile.dart | B | Data model. |
| lib/data/repositories/restaurant_repository.dart | B | Repository abstraction. |
| lib/data/repositories/review_repository.dart | B | Repository abstraction. |

### domain
| Entry | Grade | Notes |
| --- | --- | --- |
| lib/domain/restaurant_recommendation_service.dart | B | Domain service or logic. |

### features/admin
| Entry | Grade | Notes |
| --- | --- | --- |
| lib/features/admin/admin_dashboard_screen.dart | B | Feature screen UI. |
| lib/features/admin/metrics_dashboard_screen.dart | B | Feature screen UI. |

### features/auth
| Entry | Grade | Notes |
| --- | --- | --- |
| lib/features/auth/login_screen.dart | B | Feature screen UI. |
| lib/features/auth/signup_screen.dart | B | Feature screen UI. |
| lib/features/auth/widgets/otp_code_fields.dart | B | Feature widget. |

### features/evaluation
| Entry | Grade | Notes |
| --- | --- | --- |
| lib/features/evaluation/quality_survey_screen.dart | B | Feature screen UI. |

### features/favorites
| Entry | Grade | Notes |
| --- | --- | --- |
| lib/features/favorites/favorites_screen.dart | B | Feature screen UI. |

### features/home
| Entry | Grade | Notes |
| --- | --- | --- |
| lib/features/home/main_menu_screen.dart | B | Feature screen UI. |

### features/map
| Entry | Grade | Notes |
| --- | --- | --- |
| lib/features/map/map_screen.dart | B | Feature screen UI. |

### features/onboarding
| Entry | Grade | Notes |
| --- | --- | --- |
| lib/features/onboarding/onboarding_screen.dart | B | Feature screen UI. |
| lib/features/onboarding/widgets/onboarding_page_widget.dart | B | Feature widget. |
| lib/features/onboarding/widgets/page_indicator.dart | B | Feature widget. |

### features/preferences
| Entry | Grade | Notes |
| --- | --- | --- |
| lib/features/preferences/preferences_screen.dart | B | Feature screen UI. |

### features/privacy
| Entry | Grade | Notes |
| --- | --- | --- |
| lib/features/privacy/privacy_policy_screen.dart | B | Feature screen UI. |

### features/restaurants
| Entry | Grade | Notes |
| --- | --- | --- |
| lib/features/restaurants/controllers/restaurant_list_controller.dart | B | Feature controller. |
| lib/features/restaurants/models/restaurant_list_state.dart | B | Feature state model. |
| lib/features/restaurants/photo_viewer_screen.dart | B | Feature screen UI. |
| lib/features/restaurants/providers/restaurant_list_providers.dart | B | Feature providers. |
| lib/features/restaurants/restaurant_detail_screen.dart | B | Feature screen UI. |
| lib/features/restaurants/restaurant_list_screen.dart | B | Feature screen UI. |
| lib/features/restaurants/widgets/filter_bar.dart | B | Feature widget. |
| lib/features/restaurants/widgets/nearby_place_card.dart | B | Feature widget. |
| lib/features/restaurants/widgets/restaurant_card.dart | B | Feature widget. |
| lib/features/restaurants/widgets/restaurant_submission_sheet.dart | B | Feature widget. |

### features/reviews
| Entry | Grade | Notes |
| --- | --- | --- |
| lib/features/reviews/reviews_screen.dart | B | Feature screen UI. |
| lib/features/reviews/widgets/review_card.dart | B | Feature widget. |
| lib/features/reviews/widgets/review_form.dart | B | Feature widget. |
| lib/features/reviews/widgets/star_rating.dart | B | Feature widget. |
| lib/features/reviews/widgets/star_rating_input.dart | B | Feature widget. |

### features/splash
| Entry | Grade | Notes |
| --- | --- | --- |
| lib/features/splash/splash_screen.dart | B | Feature screen UI. |

### providers
| Entry | Grade | Notes |
| --- | --- | --- |
| lib/providers/admin_providers.dart | B | Riverpod providers. |
| lib/providers/auth_providers.dart | B | Riverpod providers. |
| lib/providers/favorites_providers.dart | B | Riverpod providers. |
| lib/providers/filter_providers.dart | B | Riverpod providers. |
| lib/providers/location_providers.dart | B | Riverpod providers. |
| lib/providers/map_providers.dart | B | Riverpod providers. |
| lib/providers/providers.dart | B | Riverpod providers. |
| lib/providers/restaurant_providers.dart | B | Riverpod providers. |
| lib/providers/review_providers.dart | B | Riverpod providers. |
| lib/providers/service_providers.dart | B | Riverpod providers. |

### router
| Entry | Grade | Notes |
| --- | --- | --- |
| lib/router/app_router.dart | B | Router configuration. |

### services
| Entry | Grade | Notes |
| --- | --- | --- |
| lib/services/connectivity_service.dart | B | Service integration or adapter. |
| lib/services/consent_service.dart | B | Service integration or adapter. |
| lib/services/favorites_service.dart | B | Service integration or adapter. |
| lib/services/location_service.dart | B | Service integration or adapter. |
| lib/services/map_tile_cache_service.dart | B | Service integration or adapter. |
| lib/services/navigation_service.dart | B | Service integration or adapter. |
| lib/services/onboarding_service.dart | B | Service integration or adapter. |
| lib/services/photo_service.dart | B | Service integration or adapter. |
| lib/services/places_service.dart | B | Service integration or adapter. |
| lib/services/session_service.dart | B | Service integration or adapter. |
| lib/services/share_service.dart | B | Service integration or adapter. |
| lib/services/supabase_service.dart | B | Service integration or adapter. |
| lib/services/user_preference_service.dart | B | Service integration or adapter. |

### widgets/common
| Entry | Grade | Notes |
| --- | --- | --- |
| lib/widgets/common/app_button.dart | B | Shared UI component. |
| lib/widgets/common/app_card.dart | B | Shared UI component. |
| lib/widgets/common/app_text_field.dart | B | Shared UI component. |
| lib/widgets/common/auth_sheet.dart | B | Shared UI component. |
| lib/widgets/common/connectivity_banner.dart | B | Shared UI component. |
| lib/widgets/common/error_widgets.dart | B | Shared UI component. |
| lib/widgets/common/favorite_button.dart | B | Shared UI component. |
| lib/widgets/common/location_permission_dialog.dart | B | Shared UI component. |
| lib/widgets/common/photo_gallery.dart | B | Shared UI component. |
| lib/widgets/common/privacy_consent_dialog.dart | B | Shared UI component. |
| lib/widgets/common/restaurant_qr_code.dart | B | Shared UI component. |
| lib/widgets/common/shimmer_loading.dart | B | Shared UI component. |

## supabase/
### migrations
| Entry | Grade | Notes |
| --- | --- | --- |
| supabase/migrations/001_init.sql | B | SQL migration. |
| supabase/migrations/002_fix_policies_and_places.sql | B | SQL migration. |
| supabase/migrations/003_add_place_id_to_submissions.sql | B | SQL migration. |
| supabase/migrations/004_add_price_level.sql | B | SQL migration. |
| supabase/migrations/005_add_submission_metadata.sql | B | SQL migration. |
| supabase/migrations/006_add_ai_review_fields.sql | B | SQL migration. |
| supabase/migrations/007_ai_review_trigger.sql | B | SQL migration. |
| supabase/migrations/008_add_personalization_and_hours.sql | B | SQL migration. |
| supabase/migrations/009_add_needs_details_status.sql | B | SQL migration. |
| supabase/migrations/010_add_user_filter_preferences.sql | B | SQL migration. |
| supabase/migrations/011_add_postgis_and_bounds.sql | B | SQL migration. |
| supabase/migrations/012_add_moderation_and_rpcs.sql | B | SQL migration. |
| supabase/migrations/013_add_fetch_restaurants_nearby.sql | B | SQL migration. |
| supabase/migrations/014_add_reviews_table.sql | B | SQL migration. |

### functions
| Entry | Grade | Notes |
| --- | --- | --- |
| supabase/functions/ai-review-submission/config.toml | B | Edge function config. |
| supabase/functions/ai-review-submission/index.ts | B | Edge function code. |

### .temp
| Entry | Grade | Notes |
| --- | --- | --- |
| supabase/.temp/cli-latest | D | Local Supabase CLI state. |
| supabase/.temp/gotrue-version | D | Local Supabase CLI state. |
| supabase/.temp/pooler-url | D | Local Supabase CLI state. |
| supabase/.temp/postgres-version | D | Local Supabase CLI state. |
| supabase/.temp/project-ref | D | Local Supabase CLI state. |
| supabase/.temp/rest-version | D | Local Supabase CLI state. |
| supabase/.temp/storage-migration | D | Local Supabase CLI state. |
| supabase/.temp/storage-version | D | Local Supabase CLI state. |

## test/
### unit
| Entry | Grade | Notes |
| --- | --- | --- |
| test/unit/cuisine_utils_test.dart | B | Unit test. |
| test/unit/distance_utils_test.dart | B | Unit test. |
| test/unit/restaurant_filter_test.dart | B | Unit test. |
| test/unit/restaurant_test.dart | B | Unit test. |
| test/unit/time_utils_test.dart | B | Unit test. |

### widget
| Entry | Grade | Notes |
| --- | --- | --- |
| test/widget/app_button_test.dart | B | Widget test. |
| test/widget/app_card_test.dart | B | Widget test. |
| test/widget/app_text_field_test.dart | B | Widget test. |
| test/widget/login_screen_test.dart | B | Widget test. |
| test/widget/restaurant_card_test.dart | B | Widget test. |
| test/widget/splash_screen_test.dart | B | Widget test. |

### root
| Entry | Grade | Notes |
| --- | --- | --- |
| test/widget_test.dart | B | Baseline widget test. |


