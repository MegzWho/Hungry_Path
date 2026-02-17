import 'package:flutter_map_tile_caching/flutter_map_tile_caching.dart';

class MapTileCacheService {
  MapTileCacheService._();

  static const String storeName = 'hungry_path_tiles';
  static const FMTCStore _store = FMTCStore(storeName);
  static final FMTCBackend _backend = FMTCObjectBoxBackend();
  static bool _initialized = false;
  static FMTCTileProvider? _provider;

  static bool get isReady => _initialized;

  static Future<void> init() async {
    if (_initialized) return;
    try {
      await _backend.initialise();
      final exists = await _store.manage.ready;
      if (!exists) {
        await _store.manage.create();
      }
      _provider = FMTCTileProvider(
        stores: const {storeName: BrowseStoreStrategy.readUpdateCreate},
      );
      _initialized = true;
    } on Exception {
      _initialized = false;
      _provider = null;
    }
  }

  static FMTCTileProvider? get tileProvider => _provider;

  static Future<({int length, double size})?> getStats() async {
    if (!_initialized) return null;
    try {
      final stats = await _store.stats.all;
      return (length: stats.length, size: stats.size);
    } on Exception {
      return null;
    }
  }

  static Future<void> clearCache() async {
    if (!_initialized) return;
    try {
      await _store.manage.reset();
    } on Exception {
      // Ignore cache reset failures.
    }
  }
}
