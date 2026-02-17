import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hungry_path/features/restaurants/controllers/restaurant_list_controller.dart';
import 'package:hungry_path/features/restaurants/models/restaurant_list_state.dart';

/// Provider for RestaurantListController.
///
/// The controller is auto-disposed when the screen is removed.
/// Use [restaurantListControllerProvider.notifier] to access methods,
/// or [restaurantListControllerProvider] to watch state.
///
/// Note: The taste preferences callback must be set by the screen after
/// obtaining the controller, as it requires BuildContext.
final restaurantListControllerProvider = StateNotifierProvider.autoDispose<
    RestaurantListController, RestaurantListState>((ref) => RestaurantListController(
    ref: ref,
  ),);
