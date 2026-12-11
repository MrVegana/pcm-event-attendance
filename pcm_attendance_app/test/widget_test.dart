// Widget test untuk memverifikasi UI, filter, dan alur CRUD utama.
//
// Jalankan: flutter test test/widget_test.dart
//
// Seluruh request HTTP ditangani MockClient, jadi test berjalan tanpa
// memerlukan backend FastAPI menyala.

import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:pcm_attendance_app/models/attendance_model.dart';
import 'package:pcm_attendance_app/screens/attendance_detail_screen.dart';
import 'package:pcm_attendance_app/screens/attendance_form_screen.dart';
import 'package:pcm_attendance_app/screens/home_screen.dart';
import 'package:pcm_attendance_app/services/api_service.dart';

/// Data contoh yang meniru response GET /attendances (urutan terbaru dulu).
const String _jsonList = '''
[
  {
    "id": 4,
    "participant_name": "Ruth Angelica Tanaya",
    "university": "Binus",
    "whatsapp_number": "082112345678",
    "event_name": "Pelatihan Kepemimpinan",
    "attendance_status": "Izin",
    "notes": "Izin karena jadwal ujian akhir semester di kampus.",
    "photo_path": null,
    "created_at": "2026-12-09T10:05:00"
  },
  {
    "id": 3,
    "participant_name": "Daniel Pratama Wijaya",
    "university": "UPH",
    "whatsapp_number": "085712345678",
    "event_name": "Mission Trip",
    "attendance_status": "Hadir",
    "notes": null,
    "photo_path": null,
    "created_at": "2026-12-09T10:04:00"
  },
  {
    "id": 2,
    "participant_name": "Maria Christina Hutapea",
    "university": "UMN",
    "whatsapp_number": "081298765432",
    "event_name": "PCM Day",
    "attendance_status": "Terlambat",
    "notes": "Terjebak macet di Tol Janger.",
    "photo_path": "/data/user/0/files/foto_maria.jpg",
    "created_at": "2026-12-09T10:03:00"
  },
  {
    "id": 1,
    "participant_name": "Yohanes Sitorus",
    "university": "Matana University",
    "whatsapp_number": "081234567890",
    "event_name": "Studi Alkitab inVerse",
    "attendance_status": "Hadir",
    "notes": "Datang lebih awal dan membantu tim logistik.",
    "photo_path": null,
    "created_at": "2026-12-09T10:02:00"
  }
]
''';

/// MockClient yang mensimulasikan backend FastAPI.
http.Client _mockClient({
  int listStatus = 200,
  String listBody = _jsonList,
  bool throwOnGet = false,
}) {
  return MockClient((request) async {
    final path = request.url.path;

    if (request.method == 'GET' && path == '/attendances') {
      if (throwOnGet) {
        throw http.ClientException('Connection refused', request.url);
      }
      return http.Response.bytes(
        utf8.encode(listBody),
        listStatus,
        headers: <String, String>{'content-type': 'application/json'},
      );
    }

    if (request.method == 'POST' && path == '/attendances') {
      final payload = jsonDecode(request.body) as Map<String, dynamic>;
      final created = <String, dynamic>{
        ...payload,
        'id': 99,
        'created_at': '2026-12-09T11:00:00',
      };
      return http.Response.bytes(
        utf8.encode(jsonEncode(created)),
        201,
        headers: <String, String>{'content-type': 'application/json'},
      );
    }

    if (request.method == 'PUT' && path.startsWith('/attendances/')) {
      final id = int.parse(path.split('/').last);
      final payload = jsonDecode(request.body) as Map<String, dynamic>;
      return http.Response.bytes(
        utf8.encode(
          jsonEncode(<String, dynamic>{
            ...payload,
            'id': id,
            'created_at': '2026-12-09T10:03:00',
          }),
        ),
        200,
        headers: <String, String>{'content-type': 'application/json'},
      );
    }

    if (request.method == 'DELETE' && path.startsWith('/attendances/')) {
      final id = int.parse(path.split('/').last);
      return http.Response.bytes(
        utf8.encode(
          jsonEncode(<String, dynamic>{
            'message': 'Data kehadiran id $id berhasil dihapus.',
            'id': id,
          }),
        ),
        200,
        headers: <String, String>{'content-type': 'application/json'},
      );
    }

    return http.Response('{"detail":"Not Found"}', 404);
  });
}

Widget _wrap(Widget child) => MaterialApp(home: child);

/// Set ukuran jendela test (mensimulasikan HP kecil, HP normal, tablet).
Future<void> _setSize(WidgetTester tester, Size size) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

/// Layar tinggi supaya seluruh kartu peserta ikut ter-build oleh ListView.
const Size _tallPhone = Size(420, 1800);

/// Scroll sampai widget target terlihat, lalu kembalikan apakah ditemukan.
Future<bool> _scrollTo(WidgetTester tester, Finder target) async {
  final scrollable = find.byType(Scrollable).first;
  for (var attempt = 0; attempt < 8; attempt++) {
    if (target.evaluate().isNotEmpty) {
      await tester.ensureVisible(target.first);
      await tester.pumpAndSettle();
      return true;
    }
    await tester.drag(scrollable, const Offset(0, -300));
    await tester.pumpAndSettle();
  }
  return target.evaluate().isNotEmpty;
}

void main() {
  group('AttendanceModel (unit test)', () {
    test('fromJson membaca seluruh field dengan benar', () {
      final model = AttendanceModel.fromJson(<String, dynamic>{
        'id': 7,
        'participant_name': 'Yohanes Sitorus',
        'university': 'Matana University',
        'whatsapp_number': '081234567890',
        'event_name': 'Studi Alkitab inVerse',
        'attendance_status': 'Hadir',
        'notes': 'Datang lebih awal',
        'photo_path': '/storage/foto.jpg',
        'created_at': '2026-12-09T10:30:00',
      });

      expect(model.id, 7);
      expect(model.participantName, 'Yohanes Sitorus');
      expect(model.university, 'Matana University');
      expect(model.whatsappNumber, '081234567890');
      expect(model.eventName, 'Studi Alkitab inVerse');
      expect(model.attendanceStatus, 'Hadir');
      expect(model.notes, 'Datang lebih awal');
      expect(model.photoPath, '/storage/foto.jpg');
      expect(model.createdAt, '2026-12-09T10:30:00');
    });

    test('fromJson aman ketika notes dan photo_path null', () {
      final model = AttendanceModel.fromJson(<String, dynamic>{
        'id': 1,
        'participant_name': 'Ruth Angelica',
        'university': 'Binus',
        'whatsapp_number': '082112345678',
        'event_name': 'PCM Day',
        'attendance_status': 'Izin',
        'notes': null,
        'photo_path': null,
        'created_at': '2026-12-09T08:00:00',
      });

      expect(model.notes, isNull);
      expect(model.photoPath, isNull);
    });

    test('toJson hanya mengirim field yang dibutuhkan server', () {
      const model = AttendanceModel(
        participantName: 'Daniel Pratama',
        university: 'UPH',
        whatsappNumber: '085712345678',
        eventName: 'Mission Trip',
        attendanceStatus: 'Terlambat',
      );

      final json = model.toJson();

      expect(json['participant_name'], 'Daniel Pratama');
      expect(json['university'], 'UPH');
      expect(json['attendance_status'], 'Terlambat');
      expect(json.containsKey('id'), isFalse);
      expect(json.containsKey('created_at'), isFalse);
    });

    test('initials mengambil huruf awal nama depan dan belakang', () {
      const model = AttendanceModel(
        participantName: 'Maria Christina Hutapea',
        university: 'UMN',
        whatsappNumber: '081298765432',
        eventName: 'PCM Day',
        attendanceStatus: 'Hadir',
      );

      expect(model.initials, 'MH');
    });

    test('formattedCreatedAt mengembalikan "-" jika data kosong', () {
      const model = AttendanceModel(
        participantName: 'Test',
        university: 'Untar',
        whatsappNumber: '0800000000',
        eventName: 'Gathering PCM',
        attendanceStatus: 'Hadir',
      );

      expect(model.formattedCreatedAt, '-');
    });
  });

  group('ApiService (unit test)', () {
    test('fetchAttendances mengembalikan List<AttendanceModel>', () async {
      final service = ApiService(client: _mockClient());
      final data = await service.fetchAttendances();

      expect(data, hasLength(4));
      expect(data.first.participantName, 'Ruth Angelica Tanaya');
      expect(data.last.participantName, 'Yohanes Sitorus');
    });

    test('createAttendance mengirim POST dan mengembalikan model', () async {
      final service = ApiService(client: _mockClient());
      final created = await service.createAttendance(
        const AttendanceModel(
          participantName: 'Steven Wijaya',
          university: 'Untar',
          whatsappNumber: '081377788899',
          eventName: 'Gathering PCM',
          attendanceStatus: 'Hadir',
        ),
      );

      expect(created.id, 99);
      expect(created.participantName, 'Steven Wijaya');
    });

    test('deleteAttendance melempar ApiException saat status bukan 200', () {
      final service = ApiService(
        client: MockClient((request) async => http.Response('{}', 500)),
      );

      expect(
        () => service.deleteAttendance(1),
        throwsA(isA<ApiException>()),
      );
    });

    test('fetchAttendances melempar ApiException saat server mati', () {
      final service = ApiService(client: _mockClient(throwOnGet: true));

      expect(service.fetchAttendances(), throwsA(isA<ApiException>()));
    });
  });

  group('HomeScreen', () {
    testWidgets('menampilkan loading lalu daftar peserta', (tester) async {
      await _setSize(tester, _tallPhone);
      final service = ApiService(client: _mockClient());

      await tester.pumpWidget(_wrap(HomeScreen(apiService: service)));
      expect(find.byType(CircularProgressIndicator), findsOneWidget);

      await tester.pumpAndSettle();

      expect(find.text('Daftar Hadir'), findsWidgets);
      expect(find.text('Ringkasan Kehadiran'), findsOneWidget);
      expect(find.text('Total'), findsOneWidget);
      // Kartu peserta pertama (paling baru) harus sudah ter-render.
      expect(find.text('Ruth Angelica Tanaya'), findsOneWidget);
    });

    testWidgets('filter status Terlambat menyisakan satu peserta', (
      tester,
    ) async {
      await _setSize(tester, _tallPhone);
      await tester.pumpWidget(
        _wrap(HomeScreen(apiService: ApiService(client: _mockClient()))),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.widgetWithText(ChoiceChip, 'Terlambat'));
      await tester.pumpAndSettle();

      expect(find.text('Maria Christina Hutapea'), findsOneWidget);
      expect(find.text('Yohanes Sitorus'), findsNothing);
      expect(find.text('Menampilkan 1 dari 4 peserta'), findsOneWidget);
    });

    testWidgets('pencarian nama memfilter daftar peserta', (tester) async {
      await _setSize(tester, const Size(400, 900));
      await tester.pumpWidget(
        _wrap(HomeScreen(apiService: ApiService(client: _mockClient()))),
      );
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField), 'Binus');
      await tester.pumpAndSettle();

      expect(find.text('Ruth Angelica Tanaya'), findsOneWidget);
      expect(find.text('Daniel Pratama Wijaya'), findsNothing);
    });

    testWidgets('tab Rekap Kampus menampilkan pengelompokan per kampus', (
      tester,
    ) async {
      await _setSize(tester, const Size(400, 900));
      await tester.pumpWidget(
        _wrap(HomeScreen(apiService: ApiService(client: _mockClient()))),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Rekap Kampus'));
      await tester.pumpAndSettle();

      expect(find.text('Peserta per Kampus'), findsOneWidget);
      expect(find.text('4 universitas terlibat'), findsOneWidget);

      // "Peserta per Event" berada di bawah, perlu di-scroll dulu.
      expect(await _scrollTo(tester, find.text('Peserta per Event')), isTrue);
      expect(find.text('4 kegiatan PCM'), findsOneWidget);
    });

    testWidgets('menampilkan error state + tombol Coba Lagi saat server mati', (
      tester,
    ) async {
      await _setSize(tester, const Size(400, 900));
      await tester.pumpWidget(
        _wrap(
          HomeScreen(
            apiService: ApiService(client: _mockClient(throwOnGet: true)),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Gagal Memuat Data'), findsOneWidget);
      expect(find.text('Coba Lagi'), findsOneWidget);
    });

    testWidgets('menampilkan empty state saat data kosong', (tester) async {
      await _setSize(tester, const Size(400, 900));
      await tester.pumpWidget(
        _wrap(
          HomeScreen(
            apiService: ApiService(client: _mockClient(listBody: '[]')),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Belum Ada Data Kehadiran'), findsOneWidget);
    });

    testWidgets('tidak overflow di layar HP kecil (320x568)', (tester) async {
      await _setSize(tester, const Size(320, 568));
      await tester.pumpWidget(
        _wrap(HomeScreen(apiService: ApiService(client: _mockClient()))),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);

      await tester.tap(find.text('Rekap Kampus'));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
    });
  });

  group('AttendanceFormScreen', () {
    testWidgets('mode tambah menampilkan form kosong', (tester) async {
      await _setSize(tester, const Size(400, 900));
      await tester.pumpWidget(
        _wrap(
          AttendanceFormScreen(
            apiService: ApiService(client: _mockClient()),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Tambah Kehadiran'), findsOneWidget);
      expect(find.textContaining('POST'), findsOneWidget);
      expect(find.text('Simpan Kehadiran'), findsOneWidget);
    });

    testWidgets('mode edit mengisi nilai awal dari data', (tester) async {
      await _setSize(tester, const Size(400, 900));
      final data = AttendanceModel.fromJson(
        (jsonDecode(_jsonList) as List<dynamic>).last as Map<String, dynamic>,
      );

      await tester.pumpWidget(
        _wrap(
          AttendanceFormScreen(
            attendance: data,
            apiService: ApiService(client: _mockClient()),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Edit Data Kehadiran'), findsOneWidget);
      expect(find.text('Yohanes Sitorus'), findsOneWidget);
      expect(find.text('081234567890'), findsOneWidget);
      expect(find.text('Simpan Perubahan'), findsOneWidget);
    });

    testWidgets('validasi menolak form kosong', (tester) async {
      await _setSize(tester, const Size(400, 1100));
      await tester.pumpWidget(
        _wrap(
          AttendanceFormScreen(
            apiService: ApiService(client: _mockClient()),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Simpan Kehadiran'));
      await tester.pumpAndSettle();

      expect(find.text('Nama peserta wajib diisi.'), findsOneWidget);
      expect(find.text('Asal kampus wajib diisi.'), findsOneWidget);
      expect(find.text('Nomor WhatsApp wajib diisi.'), findsOneWidget);
    });
  });

  group('AttendanceDetailScreen', () {
    testWidgets('menampilkan detail lengkap peserta', (tester) async {
      await _setSize(tester, const Size(400, 900));
      final data = AttendanceModel.fromJson(
        (jsonDecode(_jsonList) as List<dynamic>)[2] as Map<String, dynamic>,
      );

      await tester.pumpWidget(
        _wrap(
          AttendanceDetailScreen(
            attendance: data,
            apiService: ApiService(client: _mockClient()),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Maria Christina Hutapea'), findsOneWidget);
      expect(find.text('PCM Day'), findsOneWidget);
      expect(find.text('Terlambat'), findsWidgets);

      // Tombol aksi ada di bagian bawah halaman, perlu di-scroll.
      final hapus = find.widgetWithText(OutlinedButton, 'Hapus Data');
      expect(await _scrollTo(tester, hapus), isTrue);
      expect(find.text('Edit Data'), findsOneWidget);
      expect(hapus, findsOneWidget);
    });

    testWidgets('tombol Hapus memunculkan AlertDialog konfirmasi', (
      tester,
    ) async {
      await _setSize(tester, const Size(400, 900));
      final data = AttendanceModel.fromJson(
        (jsonDecode(_jsonList) as List<dynamic>)[2] as Map<String, dynamic>,
      );

      await tester.pumpWidget(
        _wrap(
          AttendanceDetailScreen(
            attendance: data,
            apiService: ApiService(client: _mockClient()),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final hapus = find.widgetWithText(OutlinedButton, 'Hapus Data');
      expect(await _scrollTo(tester, hapus), isTrue);

      await tester.tap(hapus);
      await tester.pumpAndSettle();

      expect(find.text('Hapus Data Kehadiran?'), findsOneWidget);
      expect(find.text('Batal'), findsOneWidget);
    });

    testWidgets('konfirmasi hapus memanggil DELETE dan menampilkan SnackBar', (
      tester,
    ) async {
      await _setSize(tester, const Size(400, 900));
      final data = AttendanceModel.fromJson(
        (jsonDecode(_jsonList) as List<dynamic>)[2] as Map<String, dynamic>,
      );

      await tester.pumpWidget(
        _wrap(
          AttendanceDetailScreen(
            attendance: data,
            apiService: ApiService(client: _mockClient()),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final hapus = find.widgetWithText(OutlinedButton, 'Hapus Data');
      expect(await _scrollTo(tester, hapus), isTrue);
      await tester.tap(hapus);
      await tester.pumpAndSettle();

      // Tekan tombol "Hapus" di dalam AlertDialog.
      await tester.tap(find.widgetWithText(FilledButton, 'Hapus'));
      await tester.pump(); // tutup dialog
      await tester.pump(const Duration(milliseconds: 50)); // DELETE selesai
      await tester.pump(const Duration(milliseconds: 400)); // animasi SnackBar

      expect(
        find.text('Data Maria Christina Hutapea berhasil dihapus.'),
        findsOneWidget,
      );
    });
  });
}
