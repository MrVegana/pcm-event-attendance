/// Nama-nama event PCM Jakarta yang tersedia di dropdown form.
///
/// Ubah list ini untuk menambah/mengurangi pilihan kegiatan (live modification).
const List<String> kEventOptions = <String>[
  'Offline Service',
  'PCM Care Group',
  'Vesper',
  'PCM Sports Day',
  'PCM Goes To School',
  'Rapat',
];

/// Status kehadiran yang valid.
const List<String> kStatusOptions = <String>['Hadir', 'Menyusul', 'Izin'];

/// Alias status dari versi aplikasi/server sebelumnya.
///
/// Dipakai agar data lama tetap tampil dan bisa diedit tanpa error dropdown.
const Map<String, String> kLegacyStatusAliases = <String, String>{
  'Terlambat': 'Menyusul',
};

/// Menormalkan nilai status kehadiran dari API ke opsi yang berlaku saat ini.
String normalizeAttendanceStatus(String? raw) {
  final value = (raw ?? '').trim();
  if (value.isEmpty) return 'Hadir';
  return kLegacyStatusAliases[value] ?? value;
}

/// Contoh kampus untuk saran cepat pengisian asal universitas.
const List<String> kUniversitySuggestions = <String>[
  'Matana University',
  'UMN',
  'UPH',
  'Binus',
  'Untar',
];

/// Model data tunggal untuk kehadiran peserta event PCM.
///
/// Class ini menjadi "kontrak" antara aplikasi Flutter dan REST API backend.
/// Setiap field wajib nullable-aware agar aman terhadap response JSON yang
/// kolom opsionalnya bernilai `null`.
class AttendanceModel {
  final int? id;
  final String participantName;
  final String university;
  final String whatsappNumber;
  final String eventName;
  final String attendanceStatus;
  final String? notes;
  final String? photoPath;
  final String? createdAt;

  const AttendanceModel({
    this.id,
    required this.participantName,
    required this.university,
    required this.whatsappNumber,
    required this.eventName,
    required this.attendanceStatus,
    this.notes,
    this.photoPath,
    this.createdAt,
  });

  /// Mengubah JSON dari backend menjadi objek Dart.
  ///
  /// Nilai `null` ditangani secara eksplisit supaya tidak ada
  /// `type 'Null' is not a subtype of type 'String'` saat runtime.
  factory AttendanceModel.fromJson(Map<String, dynamic> json) =>
      AttendanceModel(
        id: json['id'] as int?,
        participantName: (json['participant_name'] as String?) ?? '',
        university: (json['university'] as String?) ?? '',
        whatsappNumber: (json['whatsapp_number'] as String?) ?? '',
        eventName: (json['event_name'] as String?) ?? '',
        attendanceStatus: normalizeAttendanceStatus(
          json['attendance_status'] as String?,
        ),
        notes: json['notes'] as String?,
        photoPath: json['photo_path'] as String?,
        createdAt: json['created_at'] as String?,
      );

  /// Mengubah objek Dart menjadi JSON untuk dikirim ke backend.
  ///
  /// `id` dan `created_at` tidak dikirim karena dibuat otomatis oleh server.
  Map<String, dynamic> toJson() => {
    'participant_name': participantName,
    'university': university,
    'whatsapp_number': whatsappNumber,
    'event_name': eventName,
    'attendance_status': attendanceStatus,
    'notes': notes,
    'photo_path': photoPath,
  };

  /// Salinan objek dengan sebagian field diganti (immutable friendly).
  AttendanceModel copyWith({
    int? id,
    String? participantName,
    String? university,
    String? whatsappNumber,
    String? eventName,
    String? attendanceStatus,
    String? notes,
    String? photoPath,
    String? createdAt,
  }) => AttendanceModel(
    id: id ?? this.id,
    participantName: participantName ?? this.participantName,
    university: university ?? this.university,
    whatsappNumber: whatsappNumber ?? this.whatsappNumber,
    eventName: eventName ?? this.eventName,
    attendanceStatus: attendanceStatus ?? this.attendanceStatus,
    notes: notes ?? this.notes,
    photoPath: photoPath ?? this.photoPath,
    createdAt: createdAt ?? this.createdAt,
  );

  /// Inisial nama untuk avatar (maksimal 2 huruf).
  String get initials {
    final parts = participantName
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
      'AttendanceModel(id: $id, nama: $participantName, kampus: $university)';
}
