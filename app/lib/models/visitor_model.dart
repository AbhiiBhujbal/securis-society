class VisitorModel {
  final int? id;
  final int? societyId;
  final int? flatId;
  final String name;
  final String? phone;
  final String? purpose;
  final String? vehicleNumber;
  final String? visitorType;
  final bool preRegistered;
  final String? qrCode;
  final String? pinCode;
  final String? validFrom;
  final String? validUntil;
  final String status;
  final int? approvedBy;
  final String? checkedInAt;
  final String? checkedOutAt;
  final int? createdBy;
  final String? createdAt;
  final String? flatNumber;
  final String? towerName;

  VisitorModel({
    this.id,
    this.societyId,
    this.flatId,
    required this.name,
    this.phone,
    this.purpose,
    this.vehicleNumber,
    this.visitorType,
    this.preRegistered = false,
    this.qrCode,
    this.pinCode,
    this.validFrom,
    this.validUntil,
    this.status = 'expected',
    this.approvedBy,
    this.checkedInAt,
    this.checkedOutAt,
    this.createdBy,
    this.createdAt,
    this.flatNumber,
    this.towerName,
  });

  factory VisitorModel.fromJson(Map<String, dynamic> json) {
    return VisitorModel(
      id: json['id'],
      societyId: json['society_id'],
      flatId: json['flat_id'],
      name: json['name'] ?? '',
      phone: json['phone'],
      purpose: json['purpose'],
      vehicleNumber: json['vehicle_number'],
      visitorType: json['visitor_type'],
      preRegistered: json['pre_registered'] == true || json['pre_registered'] == 1,
      qrCode: json['qr_code'],
      pinCode: json['pin_code'],
      validFrom: json['valid_from'],
      validUntil: json['valid_until'],
      status: json['status'] ?? 'expected',
      approvedBy: json['approved_by'],
      checkedInAt: json['checked_in_at'],
      checkedOutAt: json['checked_out_at'],
      createdBy: json['created_by'],
      createdAt: json['created_at'],
      flatNumber: json['flat_number'],
      towerName: json['tower_name'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'society_id': societyId,
      'flat_id': flatId,
      'name': name,
      'phone': phone,
      'purpose': purpose,
      'vehicle_number': vehicleNumber,
      'visitor_type': visitorType,
      'pre_registered': preRegistered,
      'qr_code': qrCode,
      'pin_code': pinCode,
      'valid_from': validFrom,
      'valid_until': validUntil,
      'status': status,
      'approved_by': approvedBy,
      'checked_in_at': checkedInAt,
      'checked_out_at': checkedOutAt,
      'created_by': createdBy,
      'created_at': createdAt,
      'flat_number': flatNumber,
      'tower_name': towerName,
    };
  }

  String get statusDisplay {
    switch (status.toLowerCase()) {
      case 'expected':
        return 'Expected';
      case 'approved':
        return 'Approved';
      case 'rejected':
        return 'Rejected';
      case 'checked_in':
        return 'Checked In';
      case 'checked_out':
        return 'Checked Out';
      case 'expired':
        return 'Expired';
      case 'cancelled':
        return 'Cancelled';
      default:
        return status.replaceAll('_', ' ').split(' ').map((w) {
          if (w.isEmpty) return w;
          return '${w[0].toUpperCase()}${w.substring(1)}';
        }).join(' ');
    }
  }

  String get visitorTypeDisplay {
    if (visitorType == null || visitorType!.isEmpty) return 'Guest';
    return '${visitorType![0].toUpperCase()}${visitorType!.substring(1)}';
  }

  bool get isExpected => status == 'expected' || status == 'approved';
  bool get isActive => status == 'checked_in';
  bool get isCompleted => status == 'checked_out';
  bool get canApprove => status == 'expected';
  bool get canCheckin => status == 'approved' || status == 'expected';
  bool get canCheckout => status == 'checked_in';
}
