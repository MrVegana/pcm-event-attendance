/// Kegiatan PCM Jakarta yang dijadwalkan oleh Admin BPH.
class EventModel {
  final int? id;
  final String title;
  final String category;
  final String eventDate;
  final String location;
  final String? description;

  const EventModel({
    this.id,
    required this.title,
    required this.category,
    required this.eventDate,
    required this.location,
    this.description,
  });

  factory EventModel.fromJson(Map<String, dynamic> json) => EventModel(
    id: json['id'] as int?,
    title: (json['title'] as String?) ?? '',
    category: (json['category'] as String?) ?? 'Offline Service',
    eventDate: (json['event_date'] as String?) ?? '',
    location: (json['location'] as String?) ?? '',
    description: json['description'] as String?,
  );

  /// Payload untuk POST/PUT /events.
  Map<String, dynamic> toJson() => <String, dynamic>{
    'title': title,
    'category': category,
    'event_date': eventDate,
    'location': location,
    'description': description,
  };

  /// Tanggal yang diformat ramah dibaca, contoh: "13 Des 2026".
  String get formattedDate {
    final parsed = DateTime.tryParse(eventDate);
    if (parsed == null) return eventDate.isEmpty ? '-' : eventDate;
    const months = <String>[
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'Mei',
      'Jun',
      'Jul',
      'Agu',
      'Sep',
      'Okt',
      'Nov',
      'Des',
    ];
    return '${parsed.day} ${months[parsed.month - 1]} ${parsed.year}';
  }

  @override
  String toString() => 'EventModel(id: $id, title: $title)';
}
