class EmergencyAlertModel {
  final int id;
  final int? societyId;
  final int? userId;
  final int? flatId;
  final String? alertType;
  final String? message;
  final String? location;
  final double? latitude;
  final double? longitude;
  final String status;
  final int? respondedBy;
  final String? resolvedAt;
  final String? createdAt;
  final String? userName;
  final String? flatNumber;
  final String? towerName;

  EmergencyAlertModel({
    required this.id,
    this.societyId,
    this.userId,
    this.flatId,
    this.alertType,
    this.message,
    this.location,
    this.latitude,
    this.longitude,
    this.status = 'active',
    this.respondedBy,
    this.resolvedAt,
    this.createdAt,
    this.userName,
    this.flatNumber,
    this.towerName,
  });

  factory EmergencyAlertModel.fromJson(Map<String, dynamic> json) {
    return EmergencyAlertModel(
      id: json['id'] ?? 0,
      societyId: json['society_id'],
      userId: json['user_id'],
      flatId: json['flat_id'],
      alertType: json['alert_type'],
      message: json['message'],
      location: json['location'],
      latitude: json['latitude'] != null
          ? (json['latitude'] as num).toDouble()
          : null,
      longitude: json['longitude'] != null
          ? (json['longitude'] as num).toDouble()
          : null,
      status: json['status'] ?? 'active',
      respondedBy: json['responded_by'],
      resolvedAt: json['resolved_at'],
      createdAt: json['created_at'],
      userName: json['user_name'],
      flatNumber: json['flat_number'],
      towerName: json['tower_name'],
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'society_id': societyId,
        'user_id': userId,
        'flat_id': flatId,
        'alert_type': alertType,
        'message': message,
        'location': location,
        'latitude': latitude,
        'longitude': longitude,
        'status': status,
      };
}

class EmergencyContactModel {
  final int id;
  final int? societyId;
  final String name;
  final String phone;
  final String? type;
  final bool isActive;

  EmergencyContactModel({
    required this.id,
    this.societyId,
    required this.name,
    required this.phone,
    this.type,
    this.isActive = true,
  });

  factory EmergencyContactModel.fromJson(Map<String, dynamic> json) {
    return EmergencyContactModel(
      id: json['id'] ?? 0,
      societyId: json['society_id'],
      name: json['name'] ?? '',
      phone: json['phone'] ?? '',
      type: json['type'],
      isActive: json['is_active'] == 1 || json['is_active'] == true,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'society_id': societyId,
        'name': name,
        'phone': phone,
        'type': type,
        'is_active': isActive,
      };
}
