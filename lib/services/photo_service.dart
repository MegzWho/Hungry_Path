import 'package:hungry_path/core/utils/cuisine_utils.dart';

/// Service for managing restaurant photos.
///
/// Provides cuisine-appropriate placeholder images when real photos
/// are not available. In production, integrate with Supabase Storage
/// for user-uploaded photos.
class PhotoService {
  /// Default restaurant photos by cuisine type.
  /// These are high-quality, royalty-free images that represent each cuisine.
  static const Map<String, List<String>> _cuisinePhotos = {
    'Filipino': [
      'https://images.unsplash.com/photo-1567620905732-2d1ec7ab7445?w=800', // Adobo
      'https://images.unsplash.com/photo-1504674900247-0877df9cc836?w=800', // Filipino food spread
      'https://images.unsplash.com/photo-1555939594-58d7cb561ad1?w=800', // Grilled food
    ],
    'Japanese': [
      'https://images.unsplash.com/photo-1579871494447-9811cf80d66c?w=800', // Sushi
      'https://images.unsplash.com/photo-1617196034796-73dfa7b1fd56?w=800', // Ramen
      'https://images.unsplash.com/photo-1580822184713-fc5400e7fe10?w=800', // Japanese food
    ],
    'Chinese': [
      'https://images.unsplash.com/photo-1585032226651-759b368d7246?w=800', // Dim sum
      'https://images.unsplash.com/photo-1563245372-f21724e3856d?w=800', // Noodles
      'https://images.unsplash.com/photo-1525755662778-989d0524087e?w=800', // Chinese dishes
    ],
    'Korean': [
      'https://images.unsplash.com/photo-1498654896293-37aacf113fd9?w=800', // Korean BBQ
      'https://images.unsplash.com/photo-1590301157890-4810ed352733?w=800', // Bibimbap
      'https://images.unsplash.com/photo-1583224964978-2257b960c3e3?w=800', // Korean food
    ],
    'Fast Food': [
      'https://images.unsplash.com/photo-1568901346375-23c9450c58cd?w=800', // Burger
      'https://images.unsplash.com/photo-1513104890138-7c749659a591?w=800', // Pizza
      'https://images.unsplash.com/photo-1562967914-608f82629710?w=800', // Fries
    ],
    'Cafe': [
      'https://images.unsplash.com/photo-1495474472287-4d71bcdd2085?w=800', // Coffee
      'https://images.unsplash.com/photo-1509042239860-f550ce710b93?w=800', // Latte
      'https://images.unsplash.com/photo-1554118811-1e0d58224f24?w=800', // Cafe interior
    ],
    'Bakery': [
      'https://images.unsplash.com/photo-1509440159596-0249088772ff?w=800', // Bread
      'https://images.unsplash.com/photo-1486427944299-d1955d23e34d?w=800', // Pastries
      'https://images.unsplash.com/photo-1558961363-fa8fdf82db35?w=800', // Croissants
    ],
    'Seafood': [
      'https://images.unsplash.com/photo-1565680018434-b513d5e5fd47?w=800', // Seafood platter
      'https://images.unsplash.com/photo-1559737558-2f5a35f4523b?w=800', // Grilled fish
      'https://images.unsplash.com/photo-1551218808-94e220e084d2?w=800', // Shrimp
    ],
    'default': [
      'https://images.unsplash.com/photo-1517248135467-4c7edcad34c4?w=800', // Restaurant interior
      'https://images.unsplash.com/photo-1552566626-52f8b828add9?w=800', // Dining table
      'https://images.unsplash.com/photo-1466978913421-dad2ebd01d17?w=800', // Food spread
    ],
  };

  /// Gets photos for a restaurant based on its cuisine type.
  ///
  /// Returns cuisine-appropriate placeholder images. In a production app,
  /// this would first check Supabase Storage for user-uploaded photos.
  List<String> getPhotosForRestaurant(int restaurantId, {String? cuisine}) {
    if (cuisine == null || cuisine.isEmpty) {
      return _cuisinePhotos['default']!;
    }

    // Canonicalize the cuisine name
    final canonicalCuisine = CuisineUtils.canonicalize(cuisine);

    // Find matching cuisine photos
    for (final entry in _cuisinePhotos.entries) {
      if (canonicalCuisine.toLowerCase().contains(entry.key.toLowerCase()) ||
          entry.key.toLowerCase().contains(canonicalCuisine.toLowerCase())) {
        return entry.value;
      }
    }

    return _cuisinePhotos['default']!;
  }

  /// Gets a single thumbnail for the restaurant.
  String getThumbnailForRestaurant(int restaurantId, {String? cuisine}) {
    final photos = getPhotosForRestaurant(restaurantId, cuisine: cuisine);
    return photos.isNotEmpty ? photos.first : '';
  }

  /// Checks if photos are available for a restaurant.
  bool hasPhotos(int restaurantId, {String? cuisine}) => getPhotosForRestaurant(restaurantId, cuisine: cuisine).isNotEmpty;

  /// Returns the Supabase Storage URL for a restaurant's uploaded photo.
  ///
  /// Use this when integrating with Supabase Storage for real photos.
  /// Example bucket structure: restaurant-photos/{restaurant_id}/{photo_index}.jpg
  static String getStoragePhotoUrl(String bucketUrl, int restaurantId, int photoIndex) => '$bucketUrl/restaurant-photos/$restaurantId/$photoIndex.jpg';
}
