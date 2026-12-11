/// Data seorang pelayan PCM Jakarta yang terdaftar di direktori organisasi.
class OfficerModel {
  final int? id;
  final String name;
  final String division;
  final String campus;
  final String whatsapp;

  const OfficerModel({
    this.id,
    required this.name,
    required this.division,
    required this.campus,
    required this.whatsapp,
  });

  factory OfficerModel.fromJson(Map<String, dynamic> json) => OfficerModel(
    id: json['id'] as int?,
    name: (json['name'] as String?) ?? '',
    division: (json['division'] as String?) ?? 'Internal',
    campus: (json['campus'] as String?) ?? '',
    whatsapp: (json['whatsapp'] as String?) ?? '',
  );

  /// Payload untuk POST /officers.
  Map<String, dynamic> toJson() => <String, dynamic>{
    'name': name,
    'division': division,
    'campus': campus,
    'whatsapp': whatsapp,
  };

  String get initials {
    final parts = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((part) => part.isNotEmpty)
        .toList();
    if (parts.isEmpty) return '?';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  @override
  String toString() => 'OfficerModel(id: $id, nama: $name, divisi: $division)';
}
