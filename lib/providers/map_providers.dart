import 'package:flutter_riverpod/flutter_riverpod.dart';

class MapFocusState {
  const MapFocusState({
    this.latitude,
    this.longitude,
    this.name,
  });

  final double? latitude;
  final double? longitude;
  final String? name;

  bool get hasFocus => latitude != null && longitude != null;
}

final mapFocusProvider = StateProvider<MapFocusState>((ref) => const MapFocusState());
