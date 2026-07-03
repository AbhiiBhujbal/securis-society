class DigitalKeyModel {
  final int id;
  final int? accessPointId;
  final String accessPointName;
  final String? issuedTo;
  final String? issuedBy;
  final String keyType;
  final String qrCode;
  final String? pinCode;
  final String? label;
  final String? validFrom;
  final String? validUntil;
  final bool isActive;
  final int usedCount;
  final int maxUses;
  final String? createdAt;

  DigitalKeyModel({
    required this.id,
    this.accessPointId,
    required this.accessPointName,
    this.issuedTo,
    this.issuedBy,
    required this.keyType,
    required this.qrCode,
    this.pinCode,
    this.label,
    this.validFrom,
    this.validUntil,
    this.isActive = true,
    this.usedCount = 0,
    this.maxUses = 0,
    this.createdAt,
  });

  factory DigitalKeyModel.fromJson(Map<String, dynamic> json) {
    return DigitalKeyModel(
      id: json['id'] ?? 0,
      accessPointId: json['access_point_id'],
      accessPointName: json['access_point_name'] ?? '',
      issuedTo: json['issued_to'],
      issuedBy: json['issued_by'],
      keyType: json['key_type'] ?? 'temporary',
      qrCode: json['qr_code'] ?? '',
      pinCode: json['pin_code'],
      label: json['label'],
      validFrom: json['valid_from'],
      validUntil: json['valid_until'],
      isActive: json['is_active'] == true || json['is_active'] == 1,
      usedCount: json['used_count'] ?? 0,
      maxUses: json['max_uses'] ?? 0,
      createdAt: json['created_at'],
    );
  }

  bool get isExpired {
    if (validUntil == null || validUntil!.isEmpty) return false;
    try {
      final expiry = DateTime.parse(validUntil!);
      return DateTime.now().isAfter(expiry);
    } catch (_) {
      return false;
    }
  }

  bool get isValid => isActive && !isExpired;

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'access_point_id': accessPointId,
      'access_point_name': accessPointName,
      'issued_to': issuedTo,
      'issued_by': issuedBy,
      'key_type': keyType,
      'qr_code': qrCode,
      'pin_code': pinCode,
      'label': label,
      'valid_from': validFrom,
      'valid_until': validUntil,
      'is_active': isActive,
      'used_count': usedCount,
      'max_uses': maxUses,
      'created_at': createdAt,
    };
  }
}
