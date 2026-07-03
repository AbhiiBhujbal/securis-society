class VisitorModel {
  final int id;
  final String name;
  final String? phone;
  final String? purpose;
  final String? vehicleNumber;
  final String visitorType;
  final String? photo;
  final bool preRegistered;
  final String? qrCode;
  final String? pinCode;
  final String? validFrom;
  final String? validUntil;
  final String status;
  final String? checkedInAt;
  final String? checkedOutAt;
  final String? createdAt;
  final String? flatNumber;
  final String? towerName;

  VisitorModel({
    required this.id,
    required this.name,
    this.phone,
    this.purpose,
    this.vehicleNumber,
    required this.visitorType,
    this.photo,
    this.preRegistered = false,
    this.qrCode,
    this.pinCode,
    this.validFrom,
    this.validUntil,
    required this.status,
    this.checkedInAt,
    this.checkedOutAt,
    this.createdAt,
    this.flatNumber,
    this.towerName,
  });

  factory VisitorModel.fromJson(Map<String, dynamic> json) {
    return VisitorModel(
      id: json['id'] is int ? json['id'] : int.tryParse(json['id'].toString()) ?? 0,
      name: json['name']?.toString() ?? '',
      phone: json['phone']?.toString(),
      purpose: json['purpose']?.toString(),
      vehicleNumber: json['vehicle_number']?.toString(),
      visitorType: json['visitor_type']?.toString() ?? 'guest',
      photo: json['photo']?.toString(),
      preRegistered: json['pre_registered'] == 1 || json['pre_registered'] == true,
      qrCode: json['qr_code']?.toString(),
      pinCode: json['pin_code']?.toString(),
      validFrom: json['valid_from']?.toString(),
      validUntil: json['valid_until']?.toString(),
      status: json['status']?.toString() ?? 'expected',
      checkedInAt: json['checked_in_at']?.toString(),
      checkedOutAt: json['checked_out_at']?.toString(),
      createdAt: json['created_at']?.toString(),
      flatNumber: json['flat_number']?.toString(),
      towerName: json['tower_name']?.toString(),
    );
  }

  // Display helpers
  String get visitorTypeDisplay {
    switch (visitorType) {
      case 'guest': return 'Guest';
      case 'delivery': return 'Delivery';
      case 'staff': return 'Staff';
      case 'vendor': return 'Vendor';
      case 'cab': return 'Cab';
      default: return visitorType[0].toUpperCase() + visitorType.substring(1);
    }
  }

  // Action permissions (used in detail screen)
  bool get canApprove => status == 'expected' || status == 'pending';
  bool get canCheckin => status == 'approved' || status == 'expected';
  bool get canCheckout => status == 'checked_in';
  bool get canReject => status == 'expected' || status == 'approved';
}