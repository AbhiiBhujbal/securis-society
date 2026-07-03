import 'dart:convert';

class PetModel {
  final int id;
  final int? residentId;
  final String name;
  final String? species;
  final String? breed;
  final int? ageYears;
  final String? color;
  final String? photo;
  final String? vaccinationJson;
  final String? registrationNumber;
  final bool isNeutered;
  final String? notes;
  final String? createdAt;
  final String? ownerName;
  final String? flatNumber;
  final String? towerName;
  final bool isOwner;

  PetModel({
    required this.id,
    this.residentId,
    required this.name,
    this.species,
    this.breed,
    this.ageYears,
    this.color,
    this.photo,
    this.vaccinationJson,
    this.registrationNumber,
    this.isNeutered = false,
    this.notes,
    this.createdAt,
    this.ownerName,
    this.flatNumber,
    this.towerName,
    this.isOwner = false,
  });

  factory PetModel.fromJson(Map<String, dynamic> json) {
    return PetModel(
      id: json['id'] ?? 0,
      residentId: json['resident_id'],
      name: json['name'] ?? '',
      species: json['species'],
      breed: json['breed'],
      ageYears: json['age_years'],
      color: json['color'],
      photo: json['photo'],
      vaccinationJson: json['vaccination_json'],
      registrationNumber: json['registration_number'],
      isNeutered: json['is_neutered'] == true || json['is_neutered'] == 1,
      notes: json['notes'],
      createdAt: json['created_at'],
      ownerName: json['owner_name'],
      flatNumber: json['flat_number'],
      towerName: json['tower_name'],
      isOwner: json['is_owner'] == true || json['is_owner'] == 1,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'resident_id': residentId,
      'name': name,
      'species': species,
      'breed': breed,
      'age_years': ageYears,
      'color': color,
      'photo': photo,
      'vaccination_json': vaccinationJson,
      'registration_number': registrationNumber,
      'is_neutered': isNeutered,
      'notes': notes,
      'created_at': createdAt,
      'owner_name': ownerName,
      'flat_number': flatNumber,
      'tower_name': towerName,
    };
  }

  /// Alias for photo field — screens use photoUrl
  String? get photoUrl => photo;

  List<Map<String, dynamic>> get vaccinations {
    if (vaccinationJson == null || vaccinationJson!.isEmpty) return [];
    try {
      final decoded = jsonDecode(vaccinationJson!);
      if (decoded is List) {
        return decoded.map((e) => Map<String, dynamic>.from(e)).toList();
      }
      return [];
    } catch (_) {
      return [];
    }
  }
}
