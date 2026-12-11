/// Daftar divisi pelayan Public Campus Ministry Jakarta.
const List<String> kDivisions = <String>[
  'BPH',
  'Internal',
  'Eksternal',
  'Pengmas',
  'Litbang',
  'Pelin',
  'Komdigi',
  'Merchandise',
];

/// Kategori kegiatan PCM yang dipakai pada form event & absensi.
const List<String> kEventCategories = <String>[
  'Offline Service',
  'Rapat',
  'PCM Care Group',
  'Vesper',
  'PCM Sports Day',
  'PCM Goes To School',
];

/// Status kehadiran yang valid.
const List<String> kStatusOptions = <String>['Hadir', 'Menyusul', 'Izin'];

/// Ambang batas kelayakan sertifikat (%).
const double kCertificateThreshold = 75;

/// Alias status dari data lama agar tetap kompatibel.
const Map<String, String> kLegacyStatusAliases = <String, String>{
  'Terlambat': 'Menyusul',
};

/// Menormalkan nilai status kehadiran dari API ke opsi yang berlaku saat ini.
String normalizeAttendanceStatus(String? raw) {
  final value = (raw ?? '').trim();
  if (value.isEmpty) return 'Hadir';
  return kLegacyStatusAliases[value] ?? value;
}

/// Satu catatan kehadiran pelayan pada sebuah kegiatan PCM.
class AttendanceModel {
  final int? id;
  final int? officerId;
  final String name;
  final String division;
  final String campus;
  final String whatsapp;
  final String eventName;
  final String status;
  final String notes;
  final String? photoPath;
  final String? createdAt;

  const AttendanceModel({
    this.id,
    this.officerId,
    required this.name,
    required this.division,
    required this.campus,
    required this.whatsapp,
    required this.eventName,
    required this.status,
    this.notes = '',
    this.photoPath,
    this.createdAt,
  });

  /// Membaca JSON API baru, tetap aman untuk response versi lama.
  factory AttendanceModel.fromJson(Map<String, dynamic> json) {
    return AttendanceModel(
      id: json['id'] as int?,
      officerId: json['officer_id'] as int?,
      name: (json['name'] ?? json['participant_name'] as String?) ?? '',
      division: (json['division'] as String?) ?? 'Internal',
      campus: (json['campus'] ?? json['university'] as String?) ?? '',
      whatsapp: (json['whatsapp'] ?? json['whatsapp_number'] as String?) ?? '',
      eventName: (json['event_name'] as String?) ?? '',
      status: normalizeAttendanceStatus(
        (json['status'] ?? json['attendance_status']) as String?,
      ),
      notes: (json['notes'] as String?) ?? '',
      photoPath: json['photo_path'] as String?,
      createdAt: json['created_at'] as String?,
    );
  }

  /// Payload untuk POST/PUT /attendances.
  Map<String, dynamic> toJson() => <String, dynamic>{
    'officer_id': officerId,
    'name': name,
    'division': division,
    'campus': campus,
    'whatsapp': whatsapp,
    'event_name': eventName,
    'status': status,
    'notes': notes,
    'photo_path': photoPath,
  };

  AttendanceModel copyWith({
    int? id,
    int? officerId,
    String? name,
    String? division,
    String? campus,
    String? whatsapp,
    String? eventName,
    String? status,
    String? notes,
    String? photoPath,
    String? createdAt,
    bool clearPhoto = false,
  }) {
    return AttendanceModel(
      id: id ?? this.id,
      officerId: officerId ?? this.officerId,
      name: name ?? this.name,
      division: division ?? this.division,
      campus: campus ?? this.campus,
      whatsapp: whatsapp ?? this.whatsapp,
      eventName: eventName ?? this.eventName,
      status: status ?? this.status,
      notes: notes ?? this.notes,
      photoPath: clearPhoto ? null : (photoPath ?? this.photoPath),
      createdAt: createdAt ?? this.createdAt,
    );
  }

  /// Inisial nama untuk avatar (maksimal 2 huruf).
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

  /// Timestamp yang sudah diformat ramah dibaca (tanpa paket tambahan).
  String get formattedCreatedAt {
    final raw = createdAt;
    if (raw == null || raw.isEmpty) return '-';
    final parsed = DateTime.tryParse(raw);
    if (parsed == null) return raw;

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

    final local = parsed.toLocal();
    final jam = local.hour.toString().padLeft(2, '0');
    final menit = local.minute.toString().padLeft(2, '0');
    return '${local.day} ${months[local.month - 1]} ${local.year} • $jam:$menit';
  }

  @override
  String toString() =>
      'AttendanceModel(id: $id, nama: $name, event: $eventName, status: $status)';
}
