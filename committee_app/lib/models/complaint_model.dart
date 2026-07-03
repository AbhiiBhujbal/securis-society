class ComplaintModel {
  final int id;
  final String? categoryName;
  final String title;
  final String? description;
  final String? imagesJson;
  final String priority;
  final String status;
  final String? assignedToName;
  final String? resolutionNote;
  final int? slaHours;
  final String? createdAt;
  final String? resolvedAt;

  ComplaintModel({
    required this.id,
    this.categoryName,
    required this.title,
    this.description,
    this.imagesJson,
    required this.priority,
    required this.status,
    this.assignedToName,
    this.resolutionNote,
    this.slaHours,
    this.createdAt,
    this.resolvedAt,
  });

  factory ComplaintModel.fromJson(Map<String, dynamic> json) {
    return ComplaintModel(
      id: json['id'] ?? 0,
      categoryName: json['category_name'],
      title: json['title'] ?? '',
      description: json['description'],
      imagesJson: json['images_json'],
      priority: json['priority'] ?? 'medium',
      status: json['status'] ?? 'pending',
      assignedToName: json['assigned_to_name'],
      resolutionNote: json['resolution_note'],
      slaHours: json['sla_hours'],
      createdAt: json['created_at'],
      resolvedAt: json['resolved_at'],
    );
  }

  List<String> get imageUrls {
    if (imagesJson == null || imagesJson!.isEmpty) return [];
    try {
      if (imagesJson!.startsWith('[')) {
        return List<String>.from(
          (imagesJson! as String)
              .replaceAll('[', '')
              .replaceAll(']', '')
              .replaceAll('"', '')
              .split(',')
              .map((e) => e.trim())
              .where((e) => e.isNotEmpty),
        );
      }
      return [imagesJson!];
    } catch (_) {
      return [];
    }
  }
}

class ComplaintCategoryModel {
  final int id;
  final String name;

  ComplaintCategoryModel({required this.id, required this.name});

  factory ComplaintCategoryModel.fromJson(Map<String, dynamic> json) {
    return ComplaintCategoryModel(
      id: json['id'] ?? 0,
      name: json['name'] ?? '',
    );
  }
}
