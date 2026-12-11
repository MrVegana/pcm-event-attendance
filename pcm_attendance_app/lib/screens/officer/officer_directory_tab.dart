import 'package:flutter/material.dart';

import '../../models/attendance_model.dart';
import '../../models/officer_model.dart';
import '../../services/api_service.dart';
import '../../widgets/pill_badge.dart';
import '../../widgets/state_views.dart';
import '../../widgets/status_badge.dart';

/// Tab direktori pelayan untuk Portal Officer.
///
/// Hanya menampilkan identitas dasar rekan pelayan, tanpa data kehadiran,
/// persentase, maupun bukti foto.
class OfficerDirectoryTab extends StatefulWidget {
  final ApiService apiService;
  final OfficerModel? currentOfficer;

  const OfficerDirectoryTab({
    super.key,
    required this.apiService,
    this.currentOfficer,
  });

  @override
  State<OfficerDirectoryTab> createState() => _OfficerDirectoryTabState();
}

class _OfficerDirectoryTabState extends State<OfficerDirectoryTab> {
  final TextEditingController _searchController = TextEditingController();

  List<OfficerModel> _officers = <OfficerModel>[];
  bool _isLoading = true;
  String? _errorMessage;
  String _selectedDivision = 'Semua';
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _loadOfficers();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadOfficers() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    try {
      final data = await widget.apiService.fetchOfficers();
      if (!mounted) return;
      setState(() {
        _officers = data;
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

  List<OfficerModel> get _filteredOfficers {
    final query = _searchQuery.trim().toLowerCase();
    return _officers.where((officer) {
      final matchesName =
          query.isEmpty || officer.name.toLowerCase().contains(query);
      final matchesDivision =
          _selectedDivision == 'Semua' || officer.division == _selectedDivision;
      return matchesName && matchesDivision;
    }).toList();
  }

  bool _isCurrentOfficer(OfficerModel officer) {
    final current = widget.currentOfficer;
    if (current == null) return false;
    if (current.id != null && officer.id != null) {
      return current.id == officer.id;
    }
    return current.name == officer.name;
  }

  void _resetFilters() {
    setState(() {
      _searchQuery = '';
      _selectedDivision = 'Semua';
      _searchController.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const LoadingState(message: 'Memuat direktori pelayan...');
    }
    if (_errorMessage != null) {
      return ErrorState(message: _errorMessage!, onRetry: _loadOfficers);
    }
    if (_officers.isEmpty) {
      return EmptyState(
        icon: Icons.group_off_outlined,
        title: 'Direktori Kosong',
        message: 'Belum ada pelayan terdaftar di server.',
        action: OutlinedButton.icon(
          onPressed: _loadOfficers,
          icon: const Icon(Icons.refresh, size: 18),
          label: const Text('Muat Ulang'),
        ),
      );
    }

    final filtered = _filteredOfficers;

    return RefreshIndicator(
      onRefresh: _loadOfficers,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
        children: <Widget>[
          _buildHeader(),
          const SizedBox(height: 10),
          _buildSearchField(),
          const SizedBox(height: 8),
          _buildDivisionFilters(),
          const SizedBox(height: 12),
          if (filtered.isEmpty)
            _buildFilterEmpty()
          else
            ...filtered.map(_buildOfficerCard),
        ],
      ),
    );
  }

  Widget _buildHeader() {
    return Row(
      children: <Widget>[
        const Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                'Direktori Pelayan',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  color: AppColors.ink,
                ),
              ),
              SizedBox(height: 2),
              Text(
                'Nama dan divisi rekan pelayan PCM Jakarta.',
                style: TextStyle(fontSize: 12, color: AppColors.muted),
              ),
            ],
          ),
        ),
        PillBadge(
          label: '${_officers.length} pelayan',
          icon: Icons.groups_outlined,
          background: AppColors.izinBg,
          foreground: AppColors.izin,
        ),
      ],
    );
  }

  Widget _buildSearchField() {
    return TextField(
      controller: _searchController,
      onChanged: (value) => setState(() => _searchQuery = value),
      textInputAction: TextInputAction.search,
      decoration: InputDecoration(
        hintText: 'Cari nama rekan pelayan...',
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

  Widget _buildDivisionFilters() {
    final options = <String>['Semua', ...kDivisions];
    return SizedBox(
      height: 38,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: options.length,
        separatorBuilder: (context, index) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final division = options[index];
          final isSelected = _selectedDivision == division;
          return FilterChip(
            label: Text(division),
            selected: isSelected,
            showCheckmark: true,
            checkmarkColor: Colors.white,
            onSelected: (_) => setState(() => _selectedDivision = division),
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

  Widget _buildFilterEmpty() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 28),
      decoration: BoxDecoration(
        color: AppColors.cardSurface,
        borderRadius: kCardRadius,
        border: Border.all(color: AppColors.border, width: 1.2),
      ),
      child: Column(
        children: <Widget>[
          const Icon(
            Icons.person_search_outlined,
            size: 32,
            color: AppColors.muted,
          ),
          const SizedBox(height: 10),
          const Text(
            'Pelayan Tidak Ditemukan',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w800,
              color: AppColors.ink,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Coba ubah nama atau filter divisi.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 12.5, color: AppColors.muted),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: _resetFilters,
            icon: const Icon(Icons.filter_alt_off_outlined, size: 18),
            label: const Text('Reset Filter'),
          ),
        ],
      ),
    );
  }

  Widget _buildOfficerCard(OfficerModel officer) {
    final isCurrent = _isCurrentOfficer(officer);

    return Card(
      margin: const EdgeInsets.only(bottom: 9),
      shape: RoundedRectangleBorder(
        borderRadius: kCardRadius,
        side: isCurrent
            ? const BorderSide(color: AppColors.pcmBlue, width: 1.6)
            : kTegasBorder,
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 11),
        child: Row(
          children: <Widget>[
            Container(
              width: 40,
              height: 40,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: <Color>[AppColors.pcmBlue, AppColors.pcmBlueDeep],
                ),
                borderRadius: BorderRadius.circular(11),
                border: Border.all(color: AppColors.pcmBlueDeep),
              ),
              child: Text(
                officer.initials,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 13.5,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            const SizedBox(width: 11),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    officer.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w800,
                      color: AppColors.ink,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    officer.campus,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 11,
                      color: AppColors.muted,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                if (isCurrent) ...<Widget>[
                  const PillBadge(
                    label: 'Anda',
                    background: AppColors.hadirBg,
                    foreground: AppColors.hadir,
                  ),
                  const SizedBox(width: 6),
                ],
                PillBadge(
                  label: officer.division,
                  background: AppColors.izinBg,
                  foreground: AppColors.izin,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
