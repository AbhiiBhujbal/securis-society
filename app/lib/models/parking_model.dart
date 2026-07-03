// ================================================================
//  PARKING SLOT MODEL
// ================================================================

class ParkingSlotModel {
  final int id;
  final String slotNumber;
  final String? slotType;
  final String? floor;
  final String? location;
  final int? assignedFlatId;
  final String? assignedFlatNumber;
  final String status;
  final String? towerName;
  final String? flatNumber;
  final String? createdAt;

  ParkingSlotModel({
    required this.id,
    required this.slotNumber,
    this.slotType,
    this.floor,
    this.location,
    this.assignedFlatId,
    this.assignedFlatNumber,
    required this.status,
    this.towerName,
    this.flatNumber,
    this.createdAt,
  });

  factory ParkingSlotModel.fromJson(Map<String, dynamic> json) {
    return ParkingSlotModel(
      id: json['id'] as int? ?? 0,
      slotNumber: json['slot_number']?.toString() ?? '',
      slotType: json['slot_type']?.toString(),
      floor: json['floor']?.toString(),
      location: json['location']?.toString(),
      assignedFlatId: json['assigned_flat_id'] as int?,
      assignedFlatNumber: json['assigned_flat_number']?.toString(),
      status: json['status']?.toString() ?? 'available',
      towerName: json['tower_name']?.toString(),
      flatNumber: json['flat_number']?.toString(),
      createdAt: json['created_at']?.toString(),
    );
  }
}

// ================================================================
//  PARKING BOOKING MODEL
// ================================================================

class ParkingBookingModel {
  final int id;
  final int slotId;
  final String? slotNumber;
  final String? vehicleNumber;
  final String bookingDate;
  final String? startTime;
  final String? endTime;
  final String? purpose;
  final String status;
  final String? createdAt;

  ParkingBookingModel({
    required this.id,
    required this.slotId,
    this.slotNumber,
    this.vehicleNumber,
    required this.bookingDate,
    this.startTime,
    this.endTime,
    this.purpose,
    required this.status,
    this.createdAt,
  });

  factory ParkingBookingModel.fromJson(Map<String, dynamic> json) {
    return ParkingBookingModel(
      id: json['id'] as int? ?? 0,
      slotId: json['slot_id'] as int? ?? 0,
      slotNumber: json['slot_number']?.toString(),
      vehicleNumber: json['vehicle_number']?.toString(),
      bookingDate: json['booking_date']?.toString() ?? '',
      startTime: json['start_time']?.toString(),
      endTime: json['end_time']?.toString(),
      purpose: json['purpose']?.toString(),
      status: json['status']?.toString() ?? 'booked',
      createdAt: json['created_at']?.toString(),
    );
  }
}

// ================================================================
//  PARKING VIOLATION MODEL
// ================================================================

class ParkingViolationModel {
  final int id;
  final int? slotId;
  final String? slotNumber;
  final String? vehicleNumber;
  final String? violationType;
  final String? description;
  final String? photo;
  final String status;
  final String? createdAt;

  ParkingViolationModel({
    required this.id,
    this.slotId,
    this.slotNumber,
    this.vehicleNumber,
    this.violationType,
    this.description,
    this.photo,
    required this.status,
    this.createdAt,
  });

  factory ParkingViolationModel.fromJson(Map<String, dynamic> json) {
    return ParkingViolationModel(
      id: json['id'] as int? ?? 0,
      slotId: json['slot_id'] as int?,
      slotNumber: json['slot_number']?.toString(),
      vehicleNumber: json['vehicle_number']?.toString(),
      violationType: json['violation_type']?.toString(),
      description: json['description']?.toString(),
      photo: json['photo']?.toString(),
      status: json['status']?.toString() ?? 'reported',
      createdAt: json['created_at']?.toString(),
    );
  }
}

// ================================================================
//  FLAT MODEL – No separate file needed
// ================================================================

class FlatModel {
  final int id;
  final String flatNumber;
  final String? towerName;
  final String? type;
  final String? status;

  FlatModel({
    required this.id,
    required this.flatNumber,
    this.towerName,
    this.type,
    this.status,
  });

  factory FlatModel.fromJson(Map<String, dynamic> json) {
    return FlatModel(
      id: json['id'] as int? ?? 0,
      flatNumber: json['flat_number']?.toString() ?? '',
      towerName: json['tower_name']?.toString(),
      type: json['type']?.toString(),
      status: json['status']?.toString(),
    );
  }

  String get displayName {
    if (towerName != null && towerName!.isNotEmpty) {
      return '$towerName - $flatNumber';
    }
    return flatNumber;
  }
}