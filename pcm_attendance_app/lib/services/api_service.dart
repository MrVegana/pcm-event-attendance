import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/attendance_model.dart';
import '../models/auth_session.dart';
import '../models/event_model.dart';
import '../models/officer_model.dart';

/// Exception khusus agar pesan error dari API bisa ditampilkan rapi di UI.
class ApiException implements Exception {
  final String message;
  final int? statusCode;

  const ApiException(this.message, {this.statusCode});

  @override
  String toString() => message;
}

/// Service tunggal untuk seluruh komunikasi REST API ke backend FastAPI.
class ApiService {
  // =========================================================================
  // KONFIGURASI BASE URL  <-- UBAH DI SINI SAJA
  // =========================================================================
  // Desktop / Flutter Web / iOS Simulator : http://127.0.0.1:8000
  // Android Emulator (AVD)                : http://10.0.2.2:8000
  // HP fisik (satu WiFi dengan laptop)    : http://192.168.x.x:8000
  // =========================================================================
  static const String baseUrl = 'http://127.0.0.1:8000';
  // static const String baseUrl = 'http://10.0.2.2:8000';

  static const Duration _timeout = Duration(seconds: 15);

  /// HTTP client yang dipakai seluruh request.
  ///
  /// Bisa diganti saat pengujian (`MockClient`) tanpa mengubah kode produksi.
  final http.Client _client;

  ApiService({http.Client? client}) : _client = client ?? http.Client();

  static const Map<String, String> _jsonHeaders = <String, String>{
    'Content-Type': 'application/json; charset=utf-8',
    'Accept': 'application/json',
  };

  // =========================================================================
  // AUTH
  // =========================================================================
  Future<AuthSession> loginAdmin(String accessCode) async {
    final data = await _request(
      'POST',
      '/auth/login',
      body: <String, dynamic>{'role': 'admin', 'access_code': accessCode},
      fallbackError: 'Gagal masuk sebagai Admin BPH.',
    );
    return AuthSession.fromJson(data as Map<String, dynamic>);
  }

  Future<AuthSession> loginOfficer(OfficerModel officer, String pin) async {
    final data = await _request(
      'POST',
      '/auth/login',
      body: <String, dynamic>{
        'role': 'officer',
        'officer_id': officer.id,
        'name': officer.name,
        'pin': pin,
      },
      fallbackError: 'Gagal masuk sebagai Officer.',
    );
    return AuthSession.fromJson(data as Map<String, dynamic>);
  }

  // =========================================================================
  // OFFICERS
  // =========================================================================
  Future<List<OfficerModel>> fetchOfficers() async {
    final data = await _request(
      'GET',
      '/officers',
      fallbackError: 'Gagal memuat daftar pelayan.',
    );
    return (data as List<dynamic>)
        .map((item) => OfficerModel.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  Future<OfficerModel> createOfficer(OfficerModel officer) async {
    final data = await _request(
      'POST',
      '/officers',
      body: officer.toJson(),
      fallbackError: 'Gagal menambah pelayan.',
    );
    return OfficerModel.fromJson(data as Map<String, dynamic>);
  }

  Future<void> deleteOfficer(int id) async {
    await _request(
      'DELETE',
      '/officers/$id',
      fallbackError: 'Gagal menghapus pelayan.',
    );
  }

  /// Ganti PIN oleh officer atau reset PIN oleh Admin BPH.
  ///
  /// Mengembalikan PIN terbaru dari server.
  Future<String> updateOfficerPin({
    required int officerId,
    String? oldPin,
    String? newPin,
    bool resetByAdmin = false,
  }) async {
    final data = await _request(
      'PUT',
      '/officers/$officerId/pin',
      body: <String, dynamic>{
        'old_pin': oldPin,
        'new_pin': newPin,
        'reset_by_admin': resetByAdmin,
      },
      fallbackError: resetByAdmin
          ? 'Gagal mereset PIN pelayan.'
          : 'Gagal mengganti PIN.',
    );
    final map = data as Map<String, dynamic>;
    return (map['pin'] as String?) ?? '';
  }

  // =========================================================================
  // EVENTS
  // =========================================================================
  Future<List<EventModel>> fetchEvents() async {
    final data = await _request(
      'GET',
      '/events',
      fallbackError: 'Gagal memuat daftar kegiatan.',
    );
    return (data as List<dynamic>)
        .map((item) => EventModel.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  Future<EventModel> createEvent(EventModel event) async {
    final data = await _request(
      'POST',
      '/events',
      body: event.toJson(),
      fallbackError: 'Gagal menambah kegiatan.',
    );
    return EventModel.fromJson(data as Map<String, dynamic>);
  }

  Future<EventModel> updateEvent(int id, EventModel event) async {
    final data = await _request(
      'PUT',
      '/events/$id',
      body: event.toJson(),
      fallbackError: 'Gagal memperbarui kegiatan.',
    );
    return EventModel.fromJson(data as Map<String, dynamic>);
  }

  Future<void> deleteEvent(int id) async {
    await _request(
      'DELETE',
      '/events/$id',
      fallbackError: 'Gagal menghapus kegiatan.',
    );
  }

  // =========================================================================
  // ATTENDANCES
  // =========================================================================
  Future<List<AttendanceModel>> fetchAttendances({String? officerName}) async {
    final query = <String, String>{};
    if (officerName != null && officerName.trim().isNotEmpty) {
      query['officer_name'] = officerName.trim();
    }

    final data = await _request(
      'GET',
      '/attendances',
      query: query.isEmpty ? null : query,
      fallbackError: 'Gagal memuat catatan kehadiran.',
    );
    return (data as List<dynamic>)
        .map((item) => AttendanceModel.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  Future<AttendanceModel> createAttendance(AttendanceModel attendance) async {
    final data = await _request(
      'POST',
      '/attendances',
      body: attendance.toJson(),
      fallbackError: 'Gagal menyimpan catatan kehadiran.',
    );
    return AttendanceModel.fromJson(data as Map<String, dynamic>);
  }

  Future<AttendanceModel> updateAttendance(
    int id,
    AttendanceModel attendance,
  ) async {
    final data = await _request(
      'PUT',
      '/attendances/$id',
      body: attendance.toJson(),
      fallbackError: 'Gagal memperbarui catatan kehadiran.',
    );
    return AttendanceModel.fromJson(data as Map<String, dynamic>);
  }

  Future<void> deleteAttendance(int id) async {
    await _request(
      'DELETE',
      '/attendances/$id',
      fallbackError: 'Gagal menghapus catatan kehadiran.',
    );
  }

  // =========================================================================
  // HTTP HELPER
  // =========================================================================
  Future<dynamic> _request(
    String method,
    String path, {
    Map<String, dynamic>? body,
    Map<String, String>? query,
    required String fallbackError,
  }) async {
    var uri = Uri.parse('$baseUrl$path');
    if (query != null && query.isNotEmpty) {
      uri = uri.replace(queryParameters: query);
    }

    try {
      http.Response response;
      switch (method) {
        case 'GET':
          response = await _client
              .get(uri, headers: _jsonHeaders)
              .timeout(_timeout);
          break;
        case 'POST':
          response = await _client
              .post(uri, headers: _jsonHeaders, body: jsonEncode(body ?? {}))
              .timeout(_timeout);
          break;
        case 'PUT':
          response = await _client
              .put(uri, headers: _jsonHeaders, body: jsonEncode(body ?? {}))
              .timeout(_timeout);
          break;
        case 'DELETE':
          response = await _client
              .delete(uri, headers: _jsonHeaders)
              .timeout(_timeout);
          break;
        default:
          throw ArgumentError('Metode HTTP tidak didukung: $method');
      }

      final rawBody = response.bodyBytes.isEmpty
          ? ''
          : utf8.decode(response.bodyBytes);
      dynamic decoded;
      if (rawBody.isNotEmpty) {
        try {
          decoded = jsonDecode(rawBody);
        } catch (_) {
          decoded = rawBody;
        }
      }

      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw ApiException(
          _extractError(decoded, fallbackError),
          statusCode: response.statusCode,
        );
      }

      return decoded;
    } on ApiException {
      rethrow;
    } on TimeoutException {
      throw const ApiException(
        'Server tidak merespons. Pastikan backend berjalan.',
      );
    } catch (error) {
      throw ApiException(_friendlyError(error));
    }
  }

  /// Ambil `detail` dari body error FastAPI, fallback ke pesan default.
  String _extractError(dynamic decoded, String fallback) {
    if (decoded is Map<String, dynamic>) {
      final detail = decoded['detail'];
      if (detail is String && detail.isNotEmpty) return detail;
      if (detail is List && detail.isNotEmpty) {
        return detail.map((item) => '$item').join('\n');
      }
    }
    return fallback;
  }

  /// Terjemahkan error koneksi menjadi pesan yang bisa dipahami pengguna.
  String _friendlyError(Object error) {
    final raw = error.toString();
    if (raw.contains('Connection refused') ||
        raw.contains('Failed host lookup') ||
        raw.contains('Connection closed') ||
        raw.contains('ClientException')) {
      return 'Tidak dapat terhubung ke server ($baseUrl).\n'
          'Pastikan backend FastAPI sudah dijalankan.';
    }
    return 'Terjadi kesalahan: $raw';
  }
}
