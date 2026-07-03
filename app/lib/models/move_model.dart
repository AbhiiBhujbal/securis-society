class MoveRequestModel {
  final int id;
  final int? societyId;
  final int? flatId;
  final int? residentId;
  final String? type;
  final String? scheduledDate;
  final String? scheduledTime;
  final bool elevatorRequired;
  final String? movingCompany;
  final String? vehicleNumber;
  final double? damageDeposit;
  final String? depositStatus;
  final String? notes;
  final String status;
  final int? approvedBy;
  final String? createdAt;
  final String? flatNumber;
  final String? towerName;

  MoveRequestModel({
    required this.id,
    this.societyId,
    this.flatId,
    this.residentId,
    this.type,
    this.scheduledDate,
    this.scheduledTime,
    this.elevatorRequired = false,
    this.movingCompany,
    this.vehicleNumber,
    this.damageDeposit,
    this.depositStatus,
    this.notes,
    this.status = 'pending',
    this.approvedBy,
    this.createdAt,
    this.flatNumber,
    this.towerName,
  });

  factory MoveRequestModel.fromJson(Map<String, dynamic> json) {
    return MoveRequestModel(
      id: json['id'] ?? 0,
      societyId: json['society_id'],
      flatId: json['flat_id'],
      residentId: json['resident_id'],
      type: json['type'],
      scheduledDate: json['scheduled_date'],
      scheduledTime: json['scheduled_time'],
      elevatorRequired: json['elevator_required'] == true ||
          json['elevator_required'] == 1,
      movingCompany: json['moving_company'],
      vehicleNumber: json['vehicle_number'],
      damageDeposit: json['damage_deposit'] != null
          ? double.tryParse(json['damage_deposit'].toString())
          : null,
      depositStatus: json['deposit_status'],
      notes: json['notes'],
      status: json['status'] ?? 'pending',
      approvedBy: json['approved_by'],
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
      'resident_id': residentId,
      'type': type,
      'scheduled_date': scheduledDate,
      'scheduled_time': scheduledTime,
      'elevator_required': elevatorRequired,
      'moving_company': movingCompany,
      'vehicle_number': vehicleNumber,
      'damage_deposit': damageDeposit,
      'deposit_status': depositStatus,
      'notes': notes,
      'status': status,
      'approved_by': approvedBy,
      'created_at': createdAt,
      'flat_number': flatNumber,
      'tower_name': towerName,
    };
  }
}
