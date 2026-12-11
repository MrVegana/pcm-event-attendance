import 'package:flutter/material.dart';

import '../models/attendance_model.dart';
import '../services/api_service.dart';
import '../widgets/attendance_card.dart';
import '../widgets/pcm_logo_badge.dart';
import '../widgets/status_badge.dart';

/// Layar utama aplikasi.
///
/// Berisi dua tab:
/// 1. **Daftar Hadir** - ringkasan statistik, pencarian, filter status &
///    kampus, lalu daftar kartu peserta.
/// 2. **Rekap Kampus** - pengelompokan jumlah peserta per universitas dan
///    per event menggunakan operasi koleksi `.where()` dan `.map()`.
class HomeScreen extends StatefulWidget {
  /// Opsional: dipakai untuk menyuntikkan service tiruan saat pengujian.
  final ApiService? apiService;

  const HomeScreen({super.key, this.apiService});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  // =========================================================================
  // STATE DASAR
  // =========================================================================
  late final ApiService _apiService = widget.apiService ?? ApiService();
  final TextEditingController _searchController = TextEditingController();

  List<AttendanceModel> _attendances = <AttendanceModel>[];
  bool _isLoading = true;
  String? _errorMessage;
  int _currentTabIndex = 0;

  // =========================================================================
  // STATE FILTER (ubah nilai default di sini untuk live modification)
  // =========================================================================
  String _selectedStatus = 'Semua';
  String _selectedUniversity = 'Semua';
  String _searchQuery = '';

  static const List<String> _statusFilters = <String>[
    'Semua',
    'Hadir',
    'Izin',
    'Terlambat',
  ];

  @override
  void initState() {
    super.initState();
    _loadAttendances();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  // =========================================================================
  // DATA DERIVATIF (computed getters)
  // =========================================================================

  /// Daftar peserta setelah difilter status, kampus, dan kata kunci pencarian.
  List<AttendanceModel> get _filteredAttendances {
    final query = _searchQuery.trim().toLowerCase();

    return _attendances
        .where(
          (item) =>
              _selectedStatus == 'Semua' ||
              item.attendanceStatus == _selectedStatus,
        )
        .where(
          (item) =>
              _selectedUniversity == 'Semua' ||
              item.university == _selectedUniversity,
        )
        .where(
          (item) =>
              query.isEmpty ||
              item.participantName.toLowerCase().contains(query) ||
              item.university.toLowerCase().contains(query) ||
              item.eventName.toLowerCase().contains(query),
        )
        .toList();
  }

  int _countByStatus(String status) =>
      _attendances.where((item) => item.attendanceStatus == status).length;

  /// Daftar kampus unik yang muncul di data (untuk chip filter).
  List<String> get _universityOptions {
    final fromData =
        _attendances.map((item) => item.university).toSet().toList()..sort();
    return fromData;
  }

  /// Persentase kehadiran (Hadir / total), dibulatkan.
  int get _attendanceRate {
    if (_attendances.isEmpty) return 0;
    return ((_countByStatus('Hadir') / _attendances.length) * 100).round();
  }

  // =========================================================================
  // AKSI DATA
  // =========================================================================

  /// Mengambil seluruh data dari REST API.
  ///
  /// [showSpinner] di-set `false` saat dipakai oleh RefreshIndicator supaya
  /// indikator pull-to-refresh yang tampil, bukan spinner layar penuh.
  Future<void> _loadAttendances({bool showSpinner = true}) async {
    if (showSpinner) {
      setState(() {
        _isLoading = true;
        _errorMessage = null;
      });
    }

    try {
      final data = await _apiService.fetchAttendances();
      if (!mounted) return;
      setState(() {
        _attendances = data;
        _isLoading = false;
        _errorMessage = null;
      });
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _errorMessage = error.message;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _errorMessage = 'Terjadi kesalahan tak terduga: $error';
      });
    }
  }

  /// Buka form mode tambah, lalu refresh jika berhasil menyimpan.
  Future<void> _openAddForm() async {
    final saved = await Navigator.of(context)
        .pushNamed<AttendanceModel>('/form');
    if (saved == null || !mounted) return;
    await _loadAttendances(showSpinner: false);
    if (!mounted) return;
    _showSnackBar('Data kehadiran baru berhasil ditambahkan.', AppColors.hadir);
  }

  /// Buka form mode edit dengan data awal terisi.
  Future<void> _openEditForm(AttendanceModel attendance) async {
    final saved = await Navigator.of(context)
        .pushNamed<AttendanceModel>('/form', arguments: attendance);
    if (saved == null || !mounted) return;
    await _loadAttendances(showSpinner: false);
    if (!mounted) return;
    _showSnackBar('Perubahan data berhasil disimpan.', AppColors.hadir);
  }

  /// Buka layar detail peserta.
  Future<void> _openDetail(AttendanceModel attendance) async {
    final changed = await Navigator.of(context)
        .pushNamed<bool>('/detail', arguments: attendance);
    if (changed == true) {
      await _loadAttendances(showSpinner: false);
    }
  }

  void _showSnackBar(String message, Color color) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: color,
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  void _resetFilters() {
    setState(() {
      _selectedStatus = 'Semua';
      _selectedUniversity = 'Semua';
      _searchQuery = '';
      _searchController.clear();
    });
  }

  // =========================================================================
  // BUILD
  // =========================================================================
  @override
  Widget build(BuildContext context) {
    final isDaftarTab = _currentTabIndex == 0;

    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 64,
        leadingWidth: 62,
        leading: const Padding(
          padding: EdgeInsets.only(left: 14, top: 12, bottom: 12),
          child: PcmLogoBadge(size: 38),
        ),
        titleSpacing: 6,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            Text(
              isDaftarTab ? 'PCM Jakarta Attendance' : 'Rekap Kampus',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 16.5,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.1,
              ),
            ),
            const SizedBox(height: 1),
            Text(
              isDaftarTab
                  ? 'Public Campus Ministry Jakarta'
                  : 'Rekapitulasi per kampus & event',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.w500,
                color: Colors.white.withValues(alpha: 0.78),
              ),
            ),
          ],
        ),
        actions: <Widget>[
          IconButton(
            tooltip: 'Muat ulang data',
            onPressed: _isLoading ? null : () => _loadAttendances(),
            icon: const Icon(Icons.refresh),
          ),
        ],
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(26),
          child: _PcmTaglineBar(),
        ),
      ),
      body: SafeArea(
        child: isDaftarTab ? _buildDaftarHadirTab() : _buildRekapTab(),
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentTabIndex,
        onTap: (index) => setState(() => _currentTabIndex = index),
        type: BottomNavigationBarType.fixed,
        backgroundColor: AppColors.primary,
        selectedItemColor: Colors.white,
        unselectedItemColor: const Color(0xFF9FB4D1),
        selectedFontSize: 11.5,
        unselectedFontSize: 11.5,
        selectedLabelStyle: const TextStyle(fontWeight: FontWeight.w800),
        unselectedLabelStyle: const TextStyle(fontWeight: FontWeight.w600),
        elevation: 10,
        items: const <BottomNavigationBarItem>[
          BottomNavigationBarItem(
            icon: Icon(Icons.groups_outlined),
            activeIcon: Icon(Icons.groups),
            label: 'Daftar Hadir',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.insights_outlined),
            activeIcon: Icon(Icons.insights),
            label: 'Rekap Kampus',
          ),
        ],
      ),
      floatingActionButton: isDaftarTab
          ? FloatingActionButton.extended(
              onPressed: _openAddForm,
              icon: const Icon(Icons.person_add_alt_1),
              label: const Text(
                'Tambah',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
            )
          : null,
    );
  }

  // =========================================================================
  // TAB 1: DAFTAR HADIR
  // =========================================================================
  Widget _buildDaftarHadirTab() {
    // --- Kondisi 1: masih memuat data ---
    if (_isLoading) {
      return const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            CircularProgressIndicator(),
            SizedBox(height: 14),
            Text(
              'Memuat data kehadiran...',
              style: TextStyle(color: AppColors.muted, fontSize: 13),
            ),
          ],
        ),
      );
    }

    // --- Kondisi 2: server error / gagal terhubung ---
    if (_errorMessage != null) {
      return _buildErrorState(_errorMessage!);
    }

    // --- Kondisi 3: data kosong dari server ---
    if (_attendances.isEmpty) {
      return _buildEmptyState(
        title: 'Belum Ada Data Kehadiran',
        message:
            'Data peserta event PCM belum tersedia di server.\n'
            'Tekan tombol Tambah untuk mencatat peserta pertama.',
        icon: Icons.event_busy_outlined,
        showResetButton: false,
      );
    }

    final filtered = _filteredAttendances;

    // Item 0 = seluruh header (statistik, pencarian, filter).
    // Item 1..n = kartu peserta yang dirender lazy oleh ListView.builder.
    final itemCount = 1 + (filtered.isEmpty ? 1 : filtered.length);

    return RefreshIndicator(
      onRefresh: () => _loadAttendances(showSpinner: false),
      child: ListView.builder(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
        itemCount: itemCount,
        itemBuilder: (context, index) {
          // ---------- Header: statistik + pencarian + filter ----------
          if (index == 0) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                _buildStatistikSection(),
                const SizedBox(height: 18),
                _buildSearchField(),
                const SizedBox(height: 12),
                _buildStatusFilterRow(),
                const SizedBox(height: 10),
                _buildUniversityFilterRow(),
                const SizedBox(height: 16),
                _buildResultInfoBar(filtered.length),
                const SizedBox(height: 8),
              ],
            );
          }

          // ---------- Empty state ketika filter tidak menemukan hasil ----------
          if (filtered.isEmpty) {
            return _buildFilterEmptyState();
          }

          // ---------- Kartu peserta ----------
          final attendance = filtered[index - 1];
          return AttendanceCard(
            key: ValueKey<int?>(attendance.id),
            attendance: attendance,
            onTap: () => _openDetail(attendance),
            onEdit: () => _openEditForm(attendance),
            onDeleted: (deleted) {
              setState(() {
                _attendances = _attendances
                    .where((item) => item.id != deleted.id)
                    .toList();
              });
            },
          );
        },
      ),
    );
  }

  /// Baris info jumlah hasil filter + tombol Reset.
  Widget _buildResultInfoBar(int totalFiltered) {
    final hasActiveFilter =
        _selectedStatus != 'Semua' ||
        _selectedUniversity != 'Semua' ||
        _searchQuery.trim().isNotEmpty;

    return Row(
      children: <Widget>[
        Expanded(
          child: Text(
            'Menampilkan $totalFiltered dari ${_attendances.length} peserta',
            style: const TextStyle(
              fontSize: 12.5,
              color: AppColors.muted,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        if (hasActiveFilter)
          TextButton(
            onPressed: _resetFilters,
            style: TextButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              minimumSize: const Size(0, 32),
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            child: const Text('Reset', style: TextStyle(fontSize: 12.5)),
          ),
      ],
    );
  }

  /// Empat kotak statistik ringkas.
  Widget _buildStatistikSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: <Color>[AppColors.pcmNavy, AppColors.pcmBlueDeep],
              begin: Alignment.centerLeft,
              end: Alignment.centerRight,
            ),
            borderRadius: kCardRadius,
            border: Border.all(color: AppColors.pcmNavyDark, width: 1.2),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                children: <Widget>[
                  const Icon(Icons.insights, color: Colors.white, size: 18),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      'Ringkasan Kehadiran',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.92),
                        fontWeight: FontWeight.w700,
                        fontSize: 13,
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.pcmAmber,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      '$_attendanceRate% Hadir',
                      style: const TextStyle(
                        color: AppColors.pcmNavyDark,
                        fontWeight: FontWeight.w800,
                        fontSize: 11,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: <Widget>[
                  Expanded(
                    child: _StatTile(
                      label: 'Total',
                      value: '${_attendances.length}',
                      icon: Icons.groups_2_outlined,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _StatTile(
                      label: 'Hadir',
                      value: '${_countByStatus('Hadir')}',
                      icon: Icons.check_circle_outline,
                      color: const Color(0xFF7CE8A4),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _StatTile(
                      label: 'Terlambat',
                      value: '${_countByStatus('Terlambat')}',
                      icon: Icons.schedule,
                      color: const Color(0xFFFFC46B),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _StatTile(
                      label: 'Izin',
                      value: '${_countByStatus('Izin')}',
                      icon: Icons.info_outline,
                      color: const Color(0xFF9BC8FF),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  /// Kolom pencarian nama / kampus / event.
  Widget _buildSearchField() {
    return TextField(
      controller: _searchController,
      onChanged: (value) => setState(() => _searchQuery = value),
      textInputAction: TextInputAction.search,
      decoration: InputDecoration(
        hintText: 'Cari nama peserta, kampus, atau event...',
        hintStyle: const TextStyle(fontSize: 13, color: AppColors.muted),
        prefixIcon: const Icon(Icons.search, size: 20),
        suffixIcon: _searchQuery.isEmpty
            ? null
            : IconButton(
                tooltip: 'Bersihkan pencarian',
                icon: const Icon(Icons.close, size: 18),
                onPressed: () {
                  _searchController.clear();
                  setState(() => _searchQuery = '');
                },
              ),
        filled: true,
        fillColor: AppColors.cardSurface,
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 12,
          vertical: 14,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: kTegasBorder,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: kTegasBorder,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.primary, width: 1.6),
        ),
      ),
    );
  }

  /// Chip filter status kehadiran.
  Widget _buildStatusFilterRow() {
    return SizedBox(
      height: 38,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: _statusFilters.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final status = _statusFilters[index];
          final isSelected = _selectedStatus == status;
          final accent = status == 'Semua'
              ? AppColors.primary
              : StatusStyle.foreground(status);

          return ChoiceChip(
            label: Text(status),
            selected: isSelected,
            onSelected: (_) => setState(() => _selectedStatus = status),
            showCheckmark: false,
            labelStyle: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: isSelected ? Colors.white : AppColors.ink,
            ),
            selectedColor: accent,
            backgroundColor: AppColors.cardSurface,
            side: BorderSide(
              color: isSelected ? accent : AppColors.border,
              width: 1.2,
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(999),
            ),
          );
        },
      ),
    );
  }

  /// Chip filter asal kampus, dibangun dinamis dari data.
  Widget _buildUniversityFilterRow() {
    final options = <String>['Semua', ..._universityOptions];

    return SizedBox(
      height: 38,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: options.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final university = options[index];
          final isSelected = _selectedUniversity == university;

          return FilterChip(
            label: Text(university),
            selected: isSelected,
            showCheckmark: true,
            checkmarkColor: Colors.white,
            onSelected: (_) => setState(() => _selectedUniversity = university),
            labelStyle: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: isSelected ? Colors.white : AppColors.ink,
            ),
            selectedColor: AppColors.primary,
            backgroundColor: AppColors.cardSurface,
            side: const BorderSide(color: AppColors.border, width: 1.2),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(999),
            ),
          );
        },
      ),
    );
  }

  // =========================================================================
  // TAB 2: REKAP KAMPUS
  // =========================================================================
  Widget _buildRekapTab() {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_errorMessage != null) {
      return _buildErrorState(_errorMessage!);
    }

    if (_attendances.isEmpty) {
      return _buildEmptyState(
        title: 'Belum Ada Data untuk Direkap',
        message:
            'Tambahkan data kehadiran terlebih dahulu, '
            'rekap per kampus akan muncul otomatis di sini.',
        icon: Icons.bar_chart_outlined,
        showResetButton: false,
      );
    }

    // --- Rekap per universitas memakai .where() + .map() ---
    final universities =
        _attendances.map((item) => item.university).toSet().toList()..sort();

    final perUniversity =
        universities
            .map(
              (university) => _GroupRecap.fromList(
                name: university,
                items: _attendances
                    .where((item) => item.university == university)
                    .toList(),
              ),
            )
            .toList()
          ..sort((a, b) => b.total.compareTo(a.total));

    // --- Rekap per event memakai .where() + .map() ---
    final events = _attendances.map((item) => item.eventName).toSet().toList()
      ..sort();

    final perEvent =
        events
            .map(
              (event) => _GroupRecap.fromList(
                name: event,
                items: _attendances
                    .where((item) => item.eventName == event)
                    .toList(),
              ),
            )
            .toList()
          ..sort((a, b) => b.total.compareTo(a.total));

    return RefreshIndicator(
      onRefresh: () => _loadAttendances(showSpinner: false),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
        children: <Widget>[
          _buildRekapHeader(),
          const SizedBox(height: 18),
          _SectionTitle(
            icon: Icons.school_outlined,
            title: 'Peserta per Kampus',
            subtitle: '${perUniversity.length} universitas terlibat',
          ),
          const SizedBox(height: 10),
          ...perUniversity.map(
            (recap) => _GroupRecapCard(
              recap: recap,
              totalData: _attendances.length,
              accent: AppColors.primary,
              icon: Icons.account_balance_outlined,
            ),
          ),
          const SizedBox(height: 14),
          _SectionTitle(
            icon: Icons.event_available_outlined,
            title: 'Peserta per Event',
            subtitle: '${perEvent.length} kegiatan PCM',
          ),
          const SizedBox(height: 10),
          ...perEvent.map(
            (recap) => _GroupRecapCard(
              recap: recap,
              totalData: _attendances.length,
              accent: AppColors.accent,
              icon: Icons.celebration_outlined,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRekapHeader() {
    final universitasTerbanyak = _attendances
        .map((item) => item.university)
        .fold<Map<String, int>>(<String, int>{}, (map, university) {
          map[university] = (map[university] ?? 0) + 1;
          return map;
        });

    String topCampus = '-';
    int topCount = 0;
    universitasTerbanyak.forEach((key, value) {
      if (value > topCount) {
        topCount = value;
        topCampus = key;
      }
    });

    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: AppColors.cardSurface,
        borderRadius: kCardRadius,
        border: Border.all(color: AppColors.border, width: 1.2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            color: AppColors.primary,
            child: Row(
              children: <Widget>[
                Container(
                  padding: const EdgeInsets.all(7),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(9),
                  ),
                  child: const Icon(
                    Icons.analytics_outlined,
                    color: AppColors.pcmBlue,
                    size: 18,
                  ),
                ),
                const SizedBox(width: 9),
                const Expanded(
                  child: Text(
                    'Statistik Keseluruhan',
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                    ),
                  ),
                ),
                Text(
                  '${_attendances.length} peserta',
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w600,
                    color: Colors.white.withValues(alpha: 0.75),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              children: <Widget>[
                _RekapSummaryRow(
                  label: 'Total peserta tercatat',
                  value: '${_attendances.length} orang',
                ),
                const SizedBox(height: 8),
                _RekapSummaryRow(
                  label: 'Tingkat kehadiran',
                  value: '$_attendanceRate%',
                ),
                const SizedBox(height: 8),
                _RekapSummaryRow(
                  label: 'Kampus paling aktif',
                  value: topCount == 0 ? '-' : '$topCampus ($topCount)',
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // =========================================================================
  // STATE KOSONG & ERROR
  // =========================================================================
  Widget _buildErrorState(String message) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: const Color(0xFFFDECEA),
                shape: BoxShape.circle,
                border: Border.all(color: const Color(0xFFB3261E), width: 1.2),
              ),
              child: const Icon(
                Icons.cloud_off_outlined,
                size: 38,
                color: Color(0xFFB3261E),
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'Gagal Memuat Data',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w800,
                color: AppColors.ink,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 13,
                color: AppColors.muted,
                height: 1.5,
              ),
            ),
            const SizedBox(height: 18),
            FilledButton.icon(
              onPressed: () => _loadAttendances(),
              icon: const Icon(Icons.refresh),
              label: const Text('Coba Lagi'),
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(
                  horizontal: 22,
                  vertical: 13,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState({
    required String title,
    required String message,
    required IconData icon,
    required bool showResetButton,
  }) {
    return RefreshIndicator(
      onRefresh: () => _loadAttendances(showSpinner: false),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(24),
        children: <Widget>[
          const SizedBox(height: 60),
          Center(
            child: Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: AppColors.netralBg,
                shape: BoxShape.circle,
                border: Border.all(color: AppColors.border, width: 1.2),
              ),
              child: Icon(icon, size: 38, color: AppColors.muted),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w800,
              color: AppColors.ink,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 13,
              color: AppColors.muted,
              height: 1.5,
            ),
          ),
          if (showResetButton) ...<Widget>[
            const SizedBox(height: 16),
            Center(
              child: OutlinedButton.icon(
                onPressed: _resetFilters,
                icon: const Icon(Icons.filter_alt_off_outlined, size: 18),
                label: const Text('Reset Filter'),
              ),
            ),
          ],
        ],
      ),
    );
  }

  /// Empty state ketika filter/pencarian tidak menemukan hasil.
  Widget _buildFilterEmptyState() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 32),
      decoration: BoxDecoration(
        color: AppColors.cardSurface,
        borderRadius: kCardRadius,
        border: Border.all(color: AppColors.border, width: 1.2),
      ),
      child: Column(
        children: <Widget>[
          const Icon(Icons.search_off, size: 34, color: AppColors.muted),
          const SizedBox(height: 12),
          const Text(
            'Tidak Ada Peserta yang Cocok',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 14.5,
              fontWeight: FontWeight.w800,
              color: AppColors.ink,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Coba ubah kata kunci, status kehadiran, '
            'atau filter kampus.\nFilter aktif: $_selectedStatus'
            '${_selectedUniversity == 'Semua' ? '' : ' • $_selectedUniversity'}',
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 12.5,
              color: AppColors.muted,
              height: 1.5,
            ),
          ),
          const SizedBox(height: 14),
          OutlinedButton.icon(
            onPressed: _resetFilters,
            icon: const Icon(Icons.filter_alt_off_outlined, size: 18),
            label: const Text('Reset Filter'),
          ),
        ],
      ),
    );
  }
}

// ===========================================================================
// WIDGET PENDUKUNG (private, khusus layar ini)
// ===========================================================================

/// Strip tagline misi PCM di bawah AppBar.
///
/// Memakai [FittedBox] agar kalimat panjang tetap utuh tanpa overflow
/// di layar HP sempit maupun web.
class _PcmTaglineBar extends StatelessWidget {
  const _PcmTaglineBar();

  static const String _tagline =
      'Follow Jesus. Embrace His Mission. Change the World.';

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      height: 26,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: const BoxDecoration(
        color: AppColors.pcmNavyDark,
        border: Border(bottom: BorderSide(color: Color(0x334A90E2))),
      ),
      alignment: Alignment.center,
      child: const FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(
          _tagline,
          maxLines: 1,
          style: TextStyle(
            color: Color(0xFFBBD6F5),
            fontSize: 10.5,
            fontStyle: FontStyle.italic,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.2,
          ),
        ),
      ),
    );
  }
}

/// Kotak statistik kecil di dalam header biru.
class _StatTile extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color color;

  const _StatTile({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 9),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.white.withValues(alpha: 0.22)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Icon(icon, size: 15, color: color),
          const SizedBox(height: 5),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.w800,
                height: 1,
              ),
            ),
          ),
          const SizedBox(height: 2),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              label,
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.8),
                fontSize: 10.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Judul seksi di tab rekap.
class _SectionTitle extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;

  const _SectionTitle({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        Icon(icon, size: 18, color: AppColors.primary),
        const SizedBox(width: 6),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                title,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  color: AppColors.ink,
                ),
              ),
              Text(
                subtitle,
                style: const TextStyle(fontSize: 11.5, color: AppColors.muted),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Baris label-nilai di kartu statistik keseluruhan.
class _RekapSummaryRow extends StatelessWidget {
  final String label;
  final String value;

  const _RekapSummaryRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Expanded(
          child: Text(
            label,
            style: const TextStyle(fontSize: 12.5, color: AppColors.muted),
          ),
        ),
        const SizedBox(width: 8),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.right,
            style: const TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w800,
              color: AppColors.ink,
            ),
          ),
        ),
      ],
    );
  }
}

/// Ringkasan satu grup (kampus atau event).
class _GroupRecap {
  final String name;
  final int total;
  final int hadir;
  final int terlambat;
  final int izin;

  const _GroupRecap({
    required this.name,
    required this.total,
    required this.hadir,
    required this.terlambat,
    required this.izin,
  });

  /// Membangun ringkasan dari list data memakai `.where()`.
  factory _GroupRecap.fromList({
    required String name,
    required List<AttendanceModel> items,
  }) => _GroupRecap(
    name: name,
    total: items.length,
    hadir: items.where((item) => item.attendanceStatus == 'Hadir').length,
    terlambat: items
        .where((item) => item.attendanceStatus == 'Terlambat')
        .length,
    izin: items.where((item) => item.attendanceStatus == 'Izin').length,
  );
}

/// Kartu rekap satu kampus / satu event dengan progress bar.
class _GroupRecapCard extends StatelessWidget {
  final _GroupRecap recap;
  final int totalData;
  final Color accent;
  final IconData icon;

  const _GroupRecapCard({
    required this.recap,
    required this.totalData,
    required this.accent,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    final ratio = totalData == 0 ? 0.0 : recap.total / totalData;
    final percentage = (ratio * 100).round();

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      shape: RoundedRectangleBorder(
        borderRadius: kCardRadius,
        side: kTegasBorder,
      ),
      child: Padding(
        padding: const EdgeInsets.all(13),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Container(
                  padding: const EdgeInsets.all(7),
                  decoration: BoxDecoration(
                    color: accent.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(9),
                  ),
                  child: Icon(icon, size: 16, color: accent),
                ),
                const SizedBox(width: 9),
                Expanded(
                  child: Text(
                    recap.name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w800,
                      color: AppColors.ink,
                      height: 1.25,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: <Widget>[
                    Text(
                      '${recap.total} peserta',
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w800,
                        color: AppColors.ink,
                      ),
                    ),
                    Text(
                      '$percentage% dari total',
                      style: const TextStyle(
                        fontSize: 10.5,
                        color: AppColors.muted,
                      ),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: LinearProgressIndicator(
                value: ratio.clamp(0.0, 1.0),
                minHeight: 7,
                backgroundColor: AppColors.netralBg,
                valueColor: AlwaysStoppedAnimation<Color>(accent),
              ),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: <Widget>[
                StatusBadge(status: 'Hadir', compact: true),
                Text(
                  '${recap.hadir}',
                  style: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.hadir,
                  ),
                ),
                const SizedBox(width: 2),
                StatusBadge(status: 'Terlambat', compact: true),
                Text(
                  '${recap.terlambat}',
                  style: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.terlambat,
                  ),
                ),
                const SizedBox(width: 2),
                StatusBadge(status: 'Izin', compact: true),
                Text(
                  '${recap.izin}',
                  style: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.izin,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
