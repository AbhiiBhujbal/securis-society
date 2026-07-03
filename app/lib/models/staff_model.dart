class StaffModel {
  final int id;
  final int? societyId;
  final String name;
  final String? phone;
  final String? photo;
  final String? staffType;
  final String? idProofType;
  final String? idProofNumber;
  final String? idProofImage;
  final String? address;
  final bool isVerified;
  final String status;
  final String? createdAt;
  final List<StaffAssignmentModel> assignments;

  StaffModel({
    required this.id,
    this.societyId,
    required this.name,
    this.phone,
    this.photo,
    this.staffType,
    this.idProofType,
    this.idProofNumber,
    this.idProofImage,
    this.address,
    this.isVerified = false,
    this.status = 'active',
    this.createdAt,
    this.assignments = const [],
  });

  factory StaffModel.fromJson(Map<String, dynamic> json) {
    List<StaffAssignmentModel> assignments = [];
    if (json['assignments'] != null && json['assignments'] is List) {
      assignments = (json['assignments'] as List)
          .map((e) =>
              StaffAssignmentModel.fromJson(Map<String, dynamic>.from(e)))
          .toList();
    }

    return StaffModel(
      id: json['id'] ?? 0,
      societyId: json['society_id'],
      name: json['name'] ?? '',
      phone: json['phone'],
      photo: json['photo'],
      staffType: json['staff_type'],
      idProofType: json['id_proof_type'],
      idProofNumber: json['id_proof_number'],
      idProofImage: json['id_proof_image'],
      address: json['address'],
      isVerified: json['is_verified'] == 1 || json['is_verified'] == true,
      status: json['status'] ?? 'active',
      createdAt: json['created_at'],
      assignments: assignments,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'society_id': societyId,
        'name': name,
        'phone': phone,
        'photo': photo,
        'staff_type': staffType,
        'id_proof_type': idProofType,
        'id_proof_number': idProofNumber,
        'id_proof_image': idProofImage,
        'address': address,
        'is_verified': isVerified,
        'status': status,
      };
}

class StaffAssignmentModel {
  final int id;
  final int? staffId;
  final int? flatId;
  final String? scheduleJson;
  final String? startDate;
  final String? endDate;
  final bool isActive;
  final String? flatNumber;
  final String? towerName;

  StaffAssignmentModel({
    required this.id,
    this.staffId,
    this.flatId,
    this.scheduleJson,
    this.startDate,
    this.endDate,
    this.isActive = true,
    this.flatNumber,
    this.towerName,
  });

  factory StaffAssignmentModel.fromJson(Map<String, dynamic> json) {
    return StaffAssignmentModel(
      id: json['id'] ?? 0,
      staffId: json['staff_id'],
      flatId: json['flat_id'],
      scheduleJson: json['schedule_json'],
      startDate: json['start_date'],
      endDate: json['end_date'],
      isActive: json['is_active'] == 1 || json['is_active'] == true,
      flatNumber: json['flat_number'],
      towerName: json['tower_name'],
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'staff_id': staffId,
        'flat_id': flatId,
        'schedule_json': scheduleJson,
        'start_date': startDate,
        'end_date': endDate,
        'is_active': isActive,
      };
}

class StaffAttendanceModel {
  final int id;
  final int? staffId;
  final int? flatId;
  final String? attendanceDate;
  final String? checkInTime;
  final String? checkOutTime;
  final String status;
  final String? markedBy;

  StaffAttendanceModel({
    required this.id,
    this.staffId,
    this.flatId,
    this.attendanceDate,
    this.checkInTime,
    this.checkOutTime,
    this.status = 'present',
    this.markedBy,
  });

  factory StaffAttendanceModel.fromJson(Map<String, dynamic> json) {
    return StaffAttendanceModel(
      id: json['id'] ?? 0,
      staffId: json['staff_id'],
      flatId: json['flat_id'],
      attendanceDate: json['attendance_date'],
      checkInTime: json['check_in_time'],
      checkOutTime: json['check_out_time'],
      status: json['status'] ?? 'present',
      markedBy: json['marked_by'],
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'staff_id': staffId,
        'flat_id': flatId,
        'attendance_date': attendanceDate,
        'check_in_time': checkInTime,
        'check_out_time': checkOutTime,
        'status': status,
        'marked_by': markedBy,
      };
}
