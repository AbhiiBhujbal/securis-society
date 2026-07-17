class Guard {
  final int? id;
  final String name;
  final String email;
  final String phone;
  final String address;
  final String shiftId;
  final String status;
  final String guardId;
  final String societyId;
  final String createdAt;
  final String updatedAt;
  final String? photo;

  Guard({
    this.id,
    required this.name,
    required this.email,
    required this.phone,
    required this.address,
    required this.shiftId,
    required this.status,
    required this.guardId,
    required this.societyId,
    required this.createdAt,
    required this.updatedAt,
    this.photo,
  });
  factory Guard.fromJson(Map<String, dynamic> json) {
    return Guard(
      id: json['guard_id'] as int?,
      name: json['name']?.toString() ?? '',
      email: json['email']?.toString() ?? '',
      phone: json['phone']?.toString() ?? '',
      address: json['address']?.toString() ?? '',
      shiftId: json['shift_id']?.toString() ?? '',
      status: json['status']?.toString() ?? 'active',
      guardId: json['guard_id']?.toString() ?? '',
      societyId: json['society_id']?.toString() ?? '',
      createdAt: json['created_at']?.toString() ?? '',
      updatedAt: json['updated_at']?.toString() ?? '',
      photo: json['photo']?.toString(),
    );
  }
  // json for sendong api
  Map<String, dynamic> toJson() {
    return {
      'name': name,
      'email': email,
      'phone': phone,
      'address': address,
      'shift_id': shiftId.isEmpty ? null : int.tryParse(shiftId),
      'status': status,

      // speratly send photo
    };
  }
}