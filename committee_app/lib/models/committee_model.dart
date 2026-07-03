class CommitteeMemberModel {
  final int id;
  final int? societyId;
  final int? userId;
  final String? designation;
  final String? tenureStart;
  final String? tenureEnd;
  final bool isActive;
  final String? userName;
  final String? userPhone;
  final String? flatNumber;
  final String? towerName;

  CommitteeMemberModel({
    required this.id,
    this.societyId,
    this.userId,
    this.designation,
    this.tenureStart,
    this.tenureEnd,
    this.isActive = true,
    this.userName,
    this.userPhone,
    this.flatNumber,
    this.towerName,
  });

  factory CommitteeMemberModel.fromJson(Map<String, dynamic> json) {
    return CommitteeMemberModel(
      id: json['id'] ?? 0,
      societyId: json['society_id'],
      userId: json['user_id'],
      designation: json['designation'],
      tenureStart: json['tenure_start'],
      tenureEnd: json['tenure_end'],
      isActive: json['is_active'] == true || json['is_active'] == 1,
      userName: json['user_name'],
      userPhone: json['user_phone'],
      flatNumber: json['flat_number'],
      towerName: json['tower_name'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'society_id': societyId,
      'user_id': userId,
      'designation': designation,
      'tenure_start': tenureStart,
      'tenure_end': tenureEnd,
      'is_active': isActive,
      'user_name': userName,
      'user_phone': userPhone,
      'flat_number': flatNumber,
      'tower_name': towerName,
    };
  }
}

class SocietyDocumentModel {
  final int id;
  final int? societyId;
  final String title;
  final String? category;
  final String? filePath;
  final int? fileSize;
  final int? uploadedBy;
  final bool isPublic;
  final String? createdAt;

  SocietyDocumentModel({
    required this.id,
    this.societyId,
    required this.title,
    this.category,
    this.filePath,
    this.fileSize,
    this.uploadedBy,
    this.isPublic = true,
    this.createdAt,
  });

  factory SocietyDocumentModel.fromJson(Map<String, dynamic> json) {
    return SocietyDocumentModel(
      id: json['id'] ?? 0,
      societyId: json['society_id'],
      title: json['title'] ?? '',
      category: json['category'],
      filePath: json['file_path'],
      fileSize: json['file_size'],
      uploadedBy: json['uploaded_by'],
      isPublic: json['is_public'] == true || json['is_public'] == 1,
      createdAt: json['created_at'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'society_id': societyId,
      'title': title,
      'category': category,
      'file_path': filePath,
      'file_size': fileSize,
      'uploaded_by': uploadedBy,
      'is_public': isPublic,
      'created_at': createdAt,
    };
  }
}

class MeetingModel {
  final int id;
  final int? societyId;
  final String title;
  final String? description;
  final String? meetingType;
  final String? meetingDate;
  final String? venue;
  final String? agenda;
  final String? minutes;
  final String? minutesFile;
  final String? attendeesJson;
  final String status;
  final int? createdBy;

  MeetingModel({
    required this.id,
    this.societyId,
    required this.title,
    this.description,
    this.meetingType,
    this.meetingDate,
    this.venue,
    this.agenda,
    this.minutes,
    this.minutesFile,
    this.attendeesJson,
    this.status = 'scheduled',
    this.createdBy,
  });

  factory MeetingModel.fromJson(Map<String, dynamic> json) {
    return MeetingModel(
      id: json['id'] ?? 0,
      societyId: json['society_id'],
      title: json['title'] ?? '',
      description: json['description'],
      meetingType: json['meeting_type'],
      meetingDate: json['meeting_date'],
      venue: json['venue'],
      agenda: json['agenda'],
      minutes: json['minutes'],
      minutesFile: json['minutes_file'],
      attendeesJson: json['attendees_json'],
      status: json['status'] ?? 'scheduled',
      createdBy: json['created_by'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'society_id': societyId,
      'title': title,
      'description': description,
      'meeting_type': meetingType,
      'meeting_date': meetingDate,
      'venue': venue,
      'agenda': agenda,
      'minutes': minutes,
      'minutes_file': minutesFile,
      'attendees_json': attendeesJson,
      'status': status,
      'created_by': createdBy,
    };
  }
}

class AssetModel {
  final int id;
  final int? societyId;
  final String name;
  final String? category;
  final String? location;
  final String? serialNumber;
  final String? purchaseDate;
  final double? purchaseCost;
  final String? warrantyEnd;
  final int? vendorId;
  final String status;
  final String? lastServiceDate;
  final String? nextServiceDate;
  final String? notes;
  final String? vendorName;

  AssetModel({
    required this.id,
    this.societyId,
    required this.name,
    this.category,
    this.location,
    this.serialNumber,
    this.purchaseDate,
    this.purchaseCost,
    this.warrantyEnd,
    this.vendorId,
    this.status = 'active',
    this.lastServiceDate,
    this.nextServiceDate,
    this.notes,
    this.vendorName,
  });

  factory AssetModel.fromJson(Map<String, dynamic> json) {
    return AssetModel(
      id: json['id'] ?? 0,
      societyId: json['society_id'],
      name: json['name'] ?? '',
      category: json['category'],
      location: json['location'],
      serialNumber: json['serial_number'],
      purchaseDate: json['purchase_date'],
      purchaseCost: json['purchase_cost'] != null
          ? double.tryParse(json['purchase_cost'].toString())
          : null,
      warrantyEnd: json['warranty_end'],
      vendorId: json['vendor_id'],
      status: json['status'] ?? 'active',
      lastServiceDate: json['last_service_date'],
      nextServiceDate: json['next_service_date'],
      notes: json['notes'],
      vendorName: json['vendor_name'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'society_id': societyId,
      'name': name,
      'category': category,
      'location': location,
      'serial_number': serialNumber,
      'purchase_date': purchaseDate,
      'purchase_cost': purchaseCost,
      'warranty_end': warrantyEnd,
      'vendor_id': vendorId,
      'status': status,
      'last_service_date': lastServiceDate,
      'next_service_date': nextServiceDate,
      'notes': notes,
      'vendor_name': vendorName,
    };
  }
}

class AmcModel {
  final int id;
  final int? societyId;
  final int? assetId;
  final int? vendorId;
  final String title;
  final String? contractNumber;
  final String? startDate;
  final String? endDate;
  final double? amount;
  final String? frequency;
  final String? terms;
  final String? documentPath;
  final String status;
  final String? assetName;
  final String? vendorName;

  AmcModel({
    required this.id,
    this.societyId,
    this.assetId,
    this.vendorId,
    required this.title,
    this.contractNumber,
    this.startDate,
    this.endDate,
    this.amount,
    this.frequency,
    this.terms,
    this.documentPath,
    this.status = 'active',
    this.assetName,
    this.vendorName,
  });

  factory AmcModel.fromJson(Map<String, dynamic> json) {
    return AmcModel(
      id: json['id'] ?? 0,
      societyId: json['society_id'],
      assetId: json['asset_id'],
      vendorId: json['vendor_id'],
      title: json['title'] ?? '',
      contractNumber: json['contract_number'],
      startDate: json['start_date'],
      endDate: json['end_date'],
      amount: json['amount'] != null
          ? double.tryParse(json['amount'].toString())
          : null,
      frequency: json['frequency'],
      terms: json['terms'],
      documentPath: json['document_path'],
      status: json['status'] ?? 'active',
      assetName: json['asset_name'],
      vendorName: json['vendor_name'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'society_id': societyId,
      'asset_id': assetId,
      'vendor_id': vendorId,
      'title': title,
      'contract_number': contractNumber,
      'start_date': startDate,
      'end_date': endDate,
      'amount': amount,
      'frequency': frequency,
      'terms': terms,
      'document_path': documentPath,
      'status': status,
      'asset_name': assetName,
      'vendor_name': vendorName,
    };
  }
}
