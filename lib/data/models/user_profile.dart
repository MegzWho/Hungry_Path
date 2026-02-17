class UserProfile {

  const UserProfile({
    required this.id,
    required this.displayName,
    required this.role,
    required this.favoriteCuisines,
    required this.recentCuisines,
    required this.preferredDistanceMeters,
    required this.prefOpenNow,
    required this.prefHiddenOnly,
  });
  final String id;
  final String displayName;
  final String role;
  final List<String> favoriteCuisines;
  final List<String> recentCuisines;
  final int? preferredDistanceMeters;
  final bool prefOpenNow;
  final bool prefHiddenOnly;

  bool get isAdmin => role == 'admin' || role == 'editor';
}
