class PackageModel {
  final int id;
  final int? societyId;
  final int? flatId;
  final String? courierName;
  final String? trackingNumber;
  final String? description;
  final String? photo;
  final int? receivedByGuard;
  final int? collectedBy;
  final String status;
  final String? receivedAt;
  final String? collectedAt;
  final String? flatNumber;
  final String? towerName;
  final String? guardName;

  PackageModel({
    required this.id,
    this.societyId,
    this.flatId,
    this.courierName,
    this.trackingNumber,
    this.description,
    this.photo,
    this.receivedByGuard,
    this.collectedBy,
    this.status = 'received',
    this.receivedAt,
    this.collectedAt,
    this.flatNumber,
    this.towerName,
    this.guardName,
  });

  factory PackageModel.fromJson(Map<String, dynamic> json) {
    return PackageModel(
      id: json['id'] ?? 0,
      societyId: json['society_id'],
      flatId: json['flat_id'],
      courierName: json['courier_name'],
      trackingNumber: json['tracking_number'],
      description: json['description'],
      photo: json['photo'],
      receivedByGuard: json['received_by_guard'],
      collectedBy: json['collected_by'],
      status: json['status'] ?? 'received',
      receivedAt: json['received_at'],
      collectedAt: json['collected_at'],
      flatNumber: json['flat_number'],
      towerName: json['tower_name'],
      guardName: json['guard_name'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'society_id': societyId,
      'flat_id': flatId,
      'courier_name': courierName,
      'tracking_number': trackingNumber,
      'description': description,
      'photo': photo,
      'received_by_guard': receivedByGuard,
      'collected_by': collectedBy,
      'status': status,
      'received_at': receivedAt,
      'collected_at': collectedAt,
      'flat_number': flatNumber,
      'tower_name': towerName,
      'guard_name': guardName,
    };
  }
}
