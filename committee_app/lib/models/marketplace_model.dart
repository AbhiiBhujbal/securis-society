class ClassifiedModel {
  final int id;
  final int? societyId;
  final int? userId;
  final String? type;
  final String? category;
  final String title;
  final String? description;
  final double? price;
  final String? imagesJson;
  final String? contactPhone;
  final String status;
  final String? expiresAt;
  final String? createdAt;
  final String? userName;
  final String? userAvatar;

  ClassifiedModel({
    required this.id,
    this.societyId,
    this.userId,
    this.type,
    this.category,
    required this.title,
    this.description,
    this.price,
    this.imagesJson,
    this.contactPhone,
    this.status = 'active',
    this.expiresAt,
    this.createdAt,
    this.userName,
    this.userAvatar,
  });

  factory ClassifiedModel.fromJson(Map<String, dynamic> json) {
    return ClassifiedModel(
      id: json['id'] ?? 0,
      societyId: json['society_id'],
      userId: json['user_id'],
      type: json['type'],
      category: json['category'],
      title: json['title'] ?? '',
      description: json['description'],
      price: json['price'] != null
          ? double.tryParse(json['price'].toString())
          : null,
      imagesJson: json['images_json'],
      contactPhone: json['contact_phone'],
      status: json['status'] ?? 'active',
      expiresAt: json['expires_at'],
      createdAt: json['created_at'],
      userName: json['user_name'],
      userAvatar: json['user_avatar'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'society_id': societyId,
      'user_id': userId,
      'type': type,
      'category': category,
      'title': title,
      'description': description,
      'price': price,
      'images_json': imagesJson,
      'contact_phone': contactPhone,
      'status': status,
      'expires_at': expiresAt,
      'created_at': createdAt,
      'user_name': userName,
      'user_avatar': userAvatar,
    };
  }

  List<String> get imageUrls {
    if (imagesJson == null || imagesJson!.isEmpty) return [];
    try {
      if (imagesJson!.startsWith('[')) {
        return List<String>.from(
          imagesJson!
              .replaceAll('[', '')
              .replaceAll(']', '')
              .replaceAll('"', '')
              .split(',')
              .map((e) => e.trim())
              .where((e) => e.isNotEmpty),
        );
      }
      return [imagesJson!];
    } catch (_) {
      return [];
    }
  }
}

class ServiceProviderModel {
  final int id;
  final int? societyId;
  final String name;
  final String? serviceCategory;
  final String? phone;
  final String? description;
  final String? photo;
  final double avgRating;
  final int totalReviews;
  final bool isVerified;
  final int? addedBy;
  final String status;

  ServiceProviderModel({
    required this.id,
    this.societyId,
    required this.name,
    this.serviceCategory,
    this.phone,
    this.description,
    this.photo,
    this.avgRating = 0.0,
    this.totalReviews = 0,
    this.isVerified = false,
    this.addedBy,
    this.status = 'active',
  });

  factory ServiceProviderModel.fromJson(Map<String, dynamic> json) {
    return ServiceProviderModel(
      id: json['id'] ?? 0,
      societyId: json['society_id'],
      name: json['name'] ?? '',
      serviceCategory: json['service_category'],
      phone: json['phone'],
      description: json['description'],
      photo: json['photo'],
      avgRating:
          double.tryParse(json['avg_rating']?.toString() ?? '0') ?? 0.0,
      totalReviews: json['total_reviews'] ?? 0,
      isVerified: json['is_verified'] == true || json['is_verified'] == 1,
      addedBy: json['added_by'],
      status: json['status'] ?? 'active',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'society_id': societyId,
      'name': name,
      'service_category': serviceCategory,
      'phone': phone,
      'description': description,
      'photo': photo,
      'avg_rating': avgRating,
      'total_reviews': totalReviews,
      'is_verified': isVerified,
      'added_by': addedBy,
      'status': status,
    };
  }
}

class ServiceReviewModel {
  final int id;
  final int providerId;
  final int? userId;
  final double rating;
  final String? review;
  final String? createdAt;
  final String? userName;

  ServiceReviewModel({
    required this.id,
    required this.providerId,
    this.userId,
    this.rating = 0.0,
    this.review,
    this.createdAt,
    this.userName,
  });

  factory ServiceReviewModel.fromJson(Map<String, dynamic> json) {
    return ServiceReviewModel(
      id: json['id'] ?? 0,
      providerId: json['provider_id'] ?? 0,
      userId: json['user_id'],
      rating: double.tryParse(json['rating']?.toString() ?? '0') ?? 0.0,
      review: json['review'],
      createdAt: json['created_at'],
      userName: json['user_name'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'provider_id': providerId,
      'user_id': userId,
      'rating': rating,
      'review': review,
      'created_at': createdAt,
      'user_name': userName,
    };
  }
}

class CarpoolModel {
  final int id;
  final int? societyId;
  final int? userId;
  final String? type;
  final String? fromLocation;
  final String? toLocation;
  final String? departureTime;
  final String? daysJson;
  final int seatsAvailable;
  final String? vehicleType;
  final String? notes;
  final String status;
  final String? createdAt;
  final String? userName;

  CarpoolModel({
    required this.id,
    this.societyId,
    this.userId,
    this.type,
    this.fromLocation,
    this.toLocation,
    this.departureTime,
    this.daysJson,
    this.seatsAvailable = 0,
    this.vehicleType,
    this.notes,
    this.status = 'active',
    this.createdAt,
    this.userName,
  });

  factory CarpoolModel.fromJson(Map<String, dynamic> json) {
    return CarpoolModel(
      id: json['id'] ?? 0,
      societyId: json['society_id'],
      userId: json['user_id'],
      type: json['type'],
      fromLocation: json['from_location'],
      toLocation: json['to_location'],
      departureTime: json['departure_time'],
      daysJson: json['days_json'],
      seatsAvailable: json['seats_available'] ?? 0,
      vehicleType: json['vehicle_type'],
      notes: json['notes'],
      status: json['status'] ?? 'active',
      createdAt: json['created_at'],
      userName: json['user_name'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'society_id': societyId,
      'user_id': userId,
      'type': type,
      'from_location': fromLocation,
      'to_location': toLocation,
      'departure_time': departureTime,
      'days_json': daysJson,
      'seats_available': seatsAvailable,
      'vehicle_type': vehicleType,
      'notes': notes,
      'status': status,
      'created_at': createdAt,
      'user_name': userName,
    };
  }

  List<String> get days {
    if (daysJson == null || daysJson!.isEmpty) return [];
    try {
      if (daysJson!.startsWith('[')) {
        return List<String>.from(
          daysJson!
              .replaceAll('[', '')
              .replaceAll(']', '')
              .replaceAll('"', '')
              .split(',')
              .map((e) => e.trim())
              .where((e) => e.isNotEmpty),
        );
      }
      return [daysJson!];
    } catch (_) {
      return [];
    }
  }
}
