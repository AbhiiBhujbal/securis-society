class AccessGrantModel {
  final int id;
  final int accessPointId;
  final String? accessPointName;
  final String? accessPointType;
  final int userId;
  final String? userName;
  final String? userPhone;
  final String? flatNumber;
  final int grantedBy;
  final String? grantedByName;
  final String status;
  final String? validFrom;
  final String? validUntil;
  final String? grantedAt;
  final String? revokedAt;
  final String? notes;
  // Tuya fields (from my-grants endpoint)
  final String? tuyaDeviceId;
  final String? tuyaHomeId;

  AccessGrantModel({
    required this.id,
    required this.accessPointId,
    this.accessPointName,
    this.accessPointType,
    required this.userId,
    this.userName,
    this.userPhone,
    this.flatNumber,
    required this.grantedBy,
    this.grantedByName,
    required this.status,
    this.validFrom,
    this.validUntil,
    this.grantedAt,
    this.revokedAt,
    this.notes,
    this.tuyaDeviceId,
    this.tuyaHomeId,
  });

  factory AccessGrantModel.fromJson(Map<String, dynamic> json) {
    return AccessGrantModel(
      id: json['id'] is int ? json['id'] : int.tryParse(json['id'].toString()) ?? 0,
      accessPointId: json['access_point_id'] is int ? json['access_point_id'] : int.tryParse(json['access_point_id'].toString()) ?? 0,
      accessPointName: json['access_point_name']?.toString(),
      accessPointType: json['access_point_type']?.toString(),
      userId: json['user_id'] is int ? json['user_id'] : int.tryParse(json['user_id'].toString()) ?? 0,
      userName: json['user_name']?.toString(),
      userPhone: json['user_phone']?.toString(),
      flatNumber: json['flat_number']?.toString(),
      grantedBy: json['granted_by'] is int ? json['granted_by'] : int.tryParse(json['granted_by'].toString()) ?? 0,
      grantedByName: json['granted_by_name']?.toString(),
      status: json['status']?.toString() ?? 'active',
      validFrom: json['valid_from']?.toString(),
      validUntil: json['valid_until']?.toString(),
      grantedAt: json['granted_at']?.toString(),
      revokedAt: json['revoked_at']?.toString(),
      notes: json['notes']?.toString(),
      tuyaDeviceId: json['tuya_device_id']?.toString(),
      tuyaHomeId: json['tuya_home_id']?.toString(),
    );
  }

  bool get isActive => status == 'active';
}
