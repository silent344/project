import 'special_date.dart';

class FamilyMember {
  final String id;
  final String name;
  final String relation;
  final String? profileImagePath;
  final List<SpecialDate> specialDates;
  final DateTime createdAt;

  DateTime? get primaryBirthday {
    final b = specialDates.where((d) => d.type == SpecialDateType.birthday).firstOrNull;
    return b?.date;
  }

  FamilyMember({
    required this.id,
    required this.name,
    required this.relation,
    this.profileImagePath,
    this.specialDates = const [],
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();

  FamilyMember copyWith({
    String? id,
    String? name,
    String? relation,
    String? profileImagePath,
    List<SpecialDate>? specialDates,
    DateTime? createdAt,
  }) {
    return FamilyMember(
      id: id ?? this.id,
      name: name ?? this.name,
      relation: relation ?? this.relation,
      profileImagePath: profileImagePath ?? this.profileImagePath,
      specialDates: specialDates ?? this.specialDates,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'relation': relation,
      'profileImagePath': profileImagePath,
      'specialDates': specialDates.map((d) => d.toJson()).toList(),
      'createdAt': createdAt.toIso8601String(),
    };
  }

  factory FamilyMember.fromJson(Map<String, dynamic> json) {
    List<SpecialDate> parsedSpecialDates = [];
    if (json['specialDates'] is List) {
      for (final item in (json['specialDates'] as List)) {
        if (item is Map<String, dynamic>) {
          parsedSpecialDates.add(SpecialDate.fromJson(item));
        } else if (item is Map) {
          parsedSpecialDates.add(SpecialDate.fromJson(Map<String, dynamic>.from(item)));
        }
      }
    }

    final rawCreatedAt = json['createdAt']?.toString();
    DateTime parsedCreatedAt = DateTime.now();
    if (rawCreatedAt != null) {
      parsedCreatedAt = DateTime.tryParse(rawCreatedAt) ?? DateTime.now();
    }

    return FamilyMember(
      id: json['id']?.toString() ?? DateTime.now().microsecondsSinceEpoch.toString(),
      name: json['name']?.toString() ?? 'Family Member',
      relation: json['relation']?.toString() ?? 'Other',
      profileImagePath: json['profileImagePath']?.toString(),
      specialDates: parsedSpecialDates,
      createdAt: parsedCreatedAt,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is FamilyMember &&
          runtimeType == other.runtimeType &&
          id == other.id;

  @override
  int get hashCode => id.hashCode;
}
