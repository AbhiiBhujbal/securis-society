class ParkingSlotModel {
  final int id;
  final int? societyId;
  final String slotNumber;
  final String? slotType;
  final String? floor;
  final String? location;
  final int? assignedFlatId;
  final String status;
  final String? flatNumber;
  final String? towerName;
  final String? createdAt;

  ParkingSlotModel({
    required this.id,
    this.societyId,
    required this.slotNumber,
    this.slotType,
    this.floor,
    this.location,
    this.assignedFlatId,
    this.status = 'available',
    this.flatNumber,
    this.towerName,
    this.createdAt,
  });

  factory ParkingSlotModel.fromJson(Map<String, dynamic> json) {
    return ParkingSlotModel(
      id: json['id'] ?? 0,
      societyId: json['society_id'],
      slotNumber: json['slot_number'] ?? '',
      slotType: json['slot_type'],
      floor: json['floor'],
      location: json['location'],
      assignedFlatId: json['assigned_flat_id'],
      status: json['status'] ?? 'available',
      flatNumber: json['flat_number'],
      towerName: json['tower_name'],
      createdAt: json['created_at'],
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'society_id': societyId,
        'slot_number': slotNumber,
        'slot_type': slotType,
        'floor': floor,
        'location': location,
        'assigned_flat_id': assignedFlatId,
        'status': status,
      };
}

class ParkingBookingModel {
  final int id;
  final int? slotId;
  final int? bookedBy;
  final String? vehicleNumber;
  final String? bookingDate;
  final String? startTime;
  final String? endTime;
  final String? purpose;
  final String status;
  final String? slotNumber;
  final String? createdAt;

  ParkingBookingModel({
    required this.id,
    this.slotId,
    this.bookedBy,
    this.vehicleNumber,
    this.bookingDate,
    this.startTime,
    this.endTime,
    this.purpose,
    this.status = 'active',
    this.slotNumber,
    this.createdAt,
  });

  factory ParkingBookingModel.fromJson(Map<String, dynamic> json) {
    return ParkingBookingModel(
      id: json['id'] ?? 0,
      slotId: json['slot_id'],
      bookedBy: json['booked_by'],
      vehicleNumber: json['vehicle_number'],
      bookingDate: json['booking_date'],
      startTime: json['start_time'],
      endTime: json['end_time'],
      purpose: json['purpose'],
      status: json['status'] ?? 'active',
      slotNumber: json['slot_number'],
      createdAt: json['created_at'],
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'slot_id': slotId,
        'vehicle_number': vehicleNumber,
        'booking_date': bookingDate,
        'start_time': startTime,
        'end_time': endTime,
        'purpose': purpose,
      };
}

class ParkingViolationModel {
  final int id;
  final int? societyId;
  final int? slotId;
  final String? vehicleNumber;
  final String? violationType;
  final String? description;
  final String? photo;
  final int? reportedBy;
  final String status;
  final String? slotNumber;
  final String? createdAt;

  ParkingViolationModel({
    required this.id,
    this.societyId,
    this.slotId,
    this.vehicleNumber,
    this.violationType,
    this.description,
    this.photo,
    this.reportedBy,
    this.status = 'pending',
    this.slotNumber,
    this.createdAt,
  });

  factory ParkingViolationModel.fromJson(Map<String, dynamic> json) {
    return ParkingViolationModel(
      id: json['id'] ?? 0,
      societyId: json['society_id'],
      slotId: json['slot_id'],
      vehicleNumber: json['vehicle_number'],
      violationType: json['violation_type'],
      description: json['description'],
      photo: json['photo'],
      reportedBy: json['reported_by'],
      status: json['status'] ?? 'pending',
      slotNumber: json['slot_number'],
      createdAt: json['created_at'],
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'society_id': societyId,
        'slot_id': slotId,
        'vehicle_number': vehicleNumber,
        'violation_type': violationType,
        'description': description,
        'photo': photo,
      };
}
