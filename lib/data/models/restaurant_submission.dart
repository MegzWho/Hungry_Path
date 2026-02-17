class RestaurantSubmission {

  const RestaurantSubmission({
    required this.id,
    required this.restaurantId,
    required this.submittedBy,
    required this.name,
    required this.address,
    required this.latitude,
    required this.longitude,
    required this.cuisine,
    required this.phone,
    required this.openTime,
    required this.closeTime,
    required this.openingHours,
    required this.services,
    required this.priceLevel,
    required this.submissionType,
    required this.submitterNotes,
    required this.status,
    required this.googlePlaceId,
    required this.createdAt,
    required this.aiRecommendation,
    required this.aiScore,
    required this.aiReason,
    required this.aiReviewedAt,
    required this.aiModel,
  });

  factory RestaurantSubmission.fromMap(Map<String, dynamic> map) => RestaurantSubmission(
      id: map['id'] as String? ?? '',
      restaurantId: (map['restaurant_id'] as num?)?.toInt(),
      submittedBy: map['submitted_by'] as String?,
      name: map['name'] as String?,
      address: map['address'] as String?,
      latitude: (map['latitude'] as num?)?.toDouble(),
      longitude: (map['longitude'] as num?)?.toDouble(),
      cuisine: map['cuisine'] as String?,
      phone: map['phone'] as String?,
      openTime: map['open_time'] as String?,
      closeTime: map['close_time'] as String?,
      openingHours: map['opening_hours'] as String?,
      services: (map['services'] as List<dynamic>? ?? [])
          .map((value) => value.toString())
          .toList(),
      priceLevel: (map['price_level'] as num?)?.toInt(),
      submissionType: map['submission_type'] as String? ?? 'new',
      submitterNotes: map['submitter_notes'] as String?,
      status: map['status'] as String? ?? 'pending',
      googlePlaceId: map['google_place_id'] as String?,
      createdAt: map['created_at'] != null
          ? DateTime.tryParse(map['created_at'].toString())
          : null,
      aiRecommendation: map['ai_recommendation'] as String?,
      aiScore: (map['ai_score'] as num?)?.toInt(),
      aiReason: map['ai_reason'] as String?,
      aiReviewedAt: map['ai_reviewed_at'] != null
          ? DateTime.tryParse(map['ai_reviewed_at'].toString())
          : null,
      aiModel: map['ai_model'] as String?,
    );
  final String id;
  final int? restaurantId;
  final String? submittedBy;
  final String? name;
  final String? address;
  final double? latitude;
  final double? longitude;
  final String? cuisine;
  final String? phone;
  final String? openTime;
  final String? closeTime;
  final String? openingHours;
  final List<String> services;
  final int? priceLevel;
  final String submissionType;
  final String? submitterNotes;
  final String status;
  final String? googlePlaceId;
  final DateTime? createdAt;
  final String? aiRecommendation;
  final int? aiScore;
  final String? aiReason;
  final DateTime? aiReviewedAt;
  final String? aiModel;
}
