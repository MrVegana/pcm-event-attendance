import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/attendance_model.dart';

/// Exception khusus agar pesan error dari API bisa ditampilkan rapi di UI.
class ApiException implements Exception {
  final String message;
  final int? statusCode;

  const ApiException(this.message, {this.statusCode});

  @override
  String toString() => message;
}

/// Service tunggal untuk seluruh komunikasi REST API ke backend FastAPI.
///
/// Semua method bersifat `async` dan mengembalikan `Future`, sehingga UI
/// bisa menampilkan indikator loading selama proses berjalan.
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

  static const String _attendancesPath = '/attendances';
  static const Duration _timeout = Duration(seconds: 12);

  /// HTTP client yang dipakai seluruh request.
  ///
  /// Bisa diganti saat pengujian (`MockClient`) tanpa mengubah kode produksi.
  final http.Client _client;

  ApiService({http.Client? client}) : _client = client ?? http.Client();

  /// Header standar untuk request ber-body JSON.
  static const Map<String, String> _jsonHeaders = <String, String>{
    'Content-Type': 'application/json; charset=utf-8',
    'Accept': 'application/json',
  };

  /// GET /attendances -> seluruh data kehadiran (terbaru lebih dulu).
  ///
  /// Response JSON list dikonversi memakai `.map()` menjadi
  /// `List<AttendanceModel>`.
  Future<List<AttendanceModel>> fetchAttendances() async {
    try {
      final response = await _client
          .get(Uri.parse('$baseUrl$_attendancesPath'))
          .timeout(_timeout);

      if (response.statusCode != 200) {
        throw ApiException(
          _extractError(response.body, 'Gagal memuat daftar kehadiran.'),
          statusCode: response.statusCode,
        );
      }

      final decoded = jsonDecode(_decodeUtf8(response)) as List<dynamic>;
      return decoded
          .map(
            (item) => AttendanceModel.fromJson(item as Map<String, dynamic>),
          )
          .toList();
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

  /// POST /attendances -> menambah data baru, mengembalikan data tersimpan.
  Future<AttendanceModel> createAttendance(AttendanceModel data) async {
    try {
      final response = await _client
          .post(
            Uri.parse('$baseUrl$_attendancesPath'),
            headers: _jsonHeaders,
            body: jsonEncode(data.toJson()),
          )
          .timeout(_timeout);

      if (response.statusCode != 201) {
        throw ApiException(
          _extractError(response.body, 'Gagal menambah data kehadiran.'),
          statusCode: response.statusCode,
        );
      }

      return AttendanceModel.fromJson(
        jsonDecode(_decodeUtf8(response)) as Map<String, dynamic>,
      );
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

  /// PUT /attendances/{id} -> memperbarui data, mengembalikan data terbaru.
  Future<AttendanceModel> updateAttendance(
    int id,
    AttendanceModel data,
  ) async {
    try {
      final response = await _client
          .put(
            Uri.parse('$baseUrl$_attendancesPath/$id'),
            headers: _jsonHeaders,
            body: jsonEncode(data.toJson()),
          )
          .timeout(_timeout);

      if (response.statusCode != 200) {
        throw ApiException(
          _extractError(response.body, 'Gagal memperbarui data kehadiran.'),
          statusCode: response.statusCode,
        );
      }

      return AttendanceModel.fromJson(
        jsonDecode(_decodeUtf8(response)) as Map<String, dynamic>,
      );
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

  /// DELETE /attendances/{id} -> menghapus satu baris data.
  Future<void> deleteAttendance(int id) async {
    try {
      final response = await _client
          .delete(Uri.parse('$baseUrl$_attendancesPath/$id'))
          .timeout(_timeout);

      if (response.statusCode != 200) {
        throw ApiException(
          _extractError(response.body, 'Gagal menghapus data kehadiran.'),
          statusCode: response.statusCode,
        );
      }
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

  /// Decode body sebagai UTF-8 agar karakter Indonesia tampil benar.
  String _decodeUtf8(http.Response response) =>
      utf8.decode(response.bodyBytes);

  /// Ambil `detail` dari body error FastAPI, fallback ke pesan default.
  String _extractError(String body, String fallback) {
    try {
      final decoded = jsonDecode(body);
      if (decoded is Map<String, dynamic>) {
        final detail = decoded['detail'];
        if (detail is String && detail.isNotEmpty) return detail;
        if (detail is List && detail.isNotEmpty) {
          return detail.map((item) => '$item').join('\n');
        }
      }
    } catch (_) {
      // Body bukan JSON: abaikan dan pakai fallback.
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
