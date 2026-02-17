import 'package:flutter/foundation.dart';

@immutable
class Review {
  const Review({
    required this.id,
    required this.restaurantId,
    required this.userId,
    required this.rating,
    required this.createdAt,
    this.comment,
    this.userName,
  });

  factory Review.fromMap(Map<String, dynamic> map) => Review(
        id: map['id'] as int,
        restaurantId: map['restaurant_id'] as int,
        userId: map['user_id'] as String,
        rating: (map['rating'] as num).toDouble(),
        comment: map['comment'] as String?,
        userName: map['user_name'] as String?,
        createdAt: DateTime.parse(map['created_at'] as String),
      );

  final int id;
  final int restaurantId;
  final String userId;
  final double rating;
  final String? comment;
  final String? userName;
  final DateTime createdAt;

  Map<String, dynamic> toMap() => {
        'id': id,
        'restaurant_id': restaurantId,
        'user_id': userId,
        'rating': rating,
        'comment': comment,
        'user_name': userName,
        'created_at': createdAt.toIso8601String(),
      };

  Map<String, dynamic> toMapForInsert() => {
        'restaurant_id': restaurantId,
        'user_id': userId,
        'rating': rating,
        'comment': comment,
        'user_name': userName,
      };

  Review copyWith({
    int? id,
    int? restaurantId,
    String? userId,
    double? rating,
    String? comment,
    String? userName,
    DateTime? createdAt,
  }) =>
      Review(
        id: id ?? this.id,
        restaurantId: restaurantId ?? this.restaurantId,
        userId: userId ?? this.userId,
        rating: rating ?? this.rating,
        comment: comment ?? this.comment,
        userName: userName ?? this.userName,
        createdAt: createdAt ?? this.createdAt,
      );

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is Review && other.id == id;
  }

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() =>
      'Review(id: $id, restaurantId: $restaurantId, rating: $rating)';
}
