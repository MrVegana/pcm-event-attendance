import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/officer_model.dart';
import '../services/api_service.dart';
import '../services/session_service.dart';
import '../widgets/pcm_logo_badge.dart';
import '../widgets/state_views.dart';
import '../widgets/status_badge.dart';

enum _LoginRole { officer, admin }

/// Halaman login dengan pemilih peran Officer atau Admin BPH.
class LoginScreen extends StatefulWidget {
  /// Opsional: dipakai untuk menyuntikkan service tiruan saat pengujian.
  final ApiService? apiService;

  const LoginScreen({super.key, this.apiService});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  late final ApiService _apiService = widget.apiService ?? ApiService();

  final TextEditingController _searchController = TextEditingController();
  final TextEditingController _accessCodeController = TextEditingController();
  final TextEditingController _pinController = TextEditingController();

  _LoginRole _role = _LoginRole.officer;
  List<OfficerModel> _officers = <OfficerModel>[];
  OfficerModel? _selectedOfficer;
  String _searchQuery = '';
  bool _isLoadingOfficers = true;
  bool _isSubmitting = false;
  bool _obscureCode = true;
  bool _obscurePin = true;
  String? _officerError;

  static const String _tagline =
      'Follow Jesus. Embrace His Mission. Change the World.';

  @override
  void initState() {
    super.initState();
    _loadOfficers();
  }

  @override
  void dispose() {
    _searchController.dispose();
    _accessCodeController.dispose();
    _pinController.dispose();
    super.dispose();
  }

  Future<void> _loadOfficers() async {
    setState(() {
      _isLoadingOfficers = true;
      _officerError = null;
    });
    try {
      final officers = await _apiService.fetchOfficers();
      if (!mounted) return;
      setState(() {
        _officers = officers;
        _isLoadingOfficers = false;
        if (_selectedOfficer != null &&
            !officers.any((officer) => officer.id == _selectedOfficer!.id)) {
          _selectedOfficer = null;
        }
      });
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _isLoadingOfficers = false;
        _officerError = error.message;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _isLoadingOfficers = false;
        _officerError = 'Gagal memuat daftar pelayan: $error';
      });
    }
  }

  List<OfficerModel> get _filteredOfficers {
    final query = _searchQuery.trim().toLowerCase();
    if (query.isEmpty) return _officers;
    return _officers
        .where(
          (officer) =>
              officer.name.toLowerCase().contains(query) ||
              officer.division.toLowerCase().contains(query) ||
              officer.campus.toLowerCase().contains(query),
        )
        .toList();
  }

  Future<void> _loginOfficer() async {
    final officer = _selectedOfficer;
    if (officer == null) {
      _showSnackBar('Pilih nama pelayan terlebih dahulu.', isError: true);
      return;
    }
    final pin = _pinController.text.trim();
    if (pin.isEmpty) {
      _showSnackBar('Masukkan PIN Officer terlebih dahulu.', isError: true);
      return;
    }
    await _runLogin(() => _apiService.loginOfficer(officer, pin), '/officer');
  }

  Future<void> _loginAdmin() async {
    final code = _accessCodeController.text.trim();
    if (code.isEmpty) {
      _showSnackBar('Kode akses BPH wajib diisi.', isError: true);
      return;
    }
    await _runLogin(() => _apiService.loginAdmin(code), '/admin');
  }

  Future<void> _runLogin(
    Future<dynamic> Function() request,
    String routeName,
  ) async {
    setState(() => _isSubmitting = true);
    try {
      final session = await request();
      if (!mounted) return;
      SessionService.save(session);
      Navigator.of(context)
          .pushNamedAndRemoveUntil(routeName, (route) => false);
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() => _isSubmitting = false);
      _showSnackBar(error.message, isError: true);
    } catch (error) {
      if (!mounted) return;
      setState(() => _isSubmitting = false);
      _showSnackBar('Login gagal: $error', isError: true);
    }
  }

  void _showSnackBar(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: isError ? AppColors.danger : AppColors.hadir,
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 460),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  const Center(child: PcmLogoBadge(size: 82)),
                  const SizedBox(height: 14),
                  const Text(
                    'PCM Jakarta Attendance',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 23,
                      fontWeight: FontWeight.w800,
                      color: AppColors.pcmNavy,
                      height: 1.2,
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Public Campus Ministry Jakarta',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: AppColors.muted,
                    ),
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    _tagline,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 12,
                      fontStyle: FontStyle.italic,
                      fontWeight: FontWeight.w600,
                      color: AppColors.pcmBlueDeep,
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 22),
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppColors.cardSurface,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: AppColors.border, width: 1.2),
                      boxShadow: <BoxShadow>[
                        BoxShadow(
                          color: AppColors.pcmNavy.withValues(alpha: 0.08),
                          blurRadius: 24,
                          offset: const Offset(0, 10),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        _buildRoleSelector(),
                        const SizedBox(height: 16),
                        if (_role == _LoginRole.officer)
                          _buildOfficerLogin()
                        else
                          _buildAdminLogin(),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildRoleSelector() {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: <Widget>[
          Expanded(
            child: _RoleTab(
              key: const Key('role-officer'),
              label: 'Masuk sebagai Officer',
              icon: Icons.badge_outlined,
              selected: _role == _LoginRole.officer,
              onTap: () => setState(() => _role = _LoginRole.officer),
            ),
          ),
          const SizedBox(width: 4),
          Expanded(
            child: _RoleTab(
              key: const Key('role-admin'),
              label: 'Masuk sebagai Admin BPH',
              icon: Icons.admin_panel_settings_outlined,
              selected: _role == _LoginRole.admin,
              onTap: () => setState(() => _role = _LoginRole.admin),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildOfficerLogin() {
    final filtered = _filteredOfficers;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        TextField(
          controller: _searchController,
          onChanged: (value) => setState(() => _searchQuery = value),
          textInputAction: TextInputAction.search,
          decoration: InputDecoration(
            hintText: 'Cari nama, divisi, atau kampus...',
            hintStyle: const TextStyle(fontSize: 12.5, color: AppColors.muted),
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
              vertical: 13,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(11),
              borderSide: kTegasBorder,
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(11),
              borderSide: kTegasBorder,
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(11),
              borderSide: const BorderSide(
                color: AppColors.primary,
                width: 1.6,
              ),
            ),
          ),
        ),
        const SizedBox(height: 10),
        Container(
          height: 230,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.border),
          ),
          clipBehavior: Clip.antiAlias,
          child: Material(
            color: AppColors.cardSurface,
            child: _buildOfficerList(filtered),
          ),
        ),
        if (_selectedOfficer != null) ...<Widget>[
          const SizedBox(height: 12),
          _buildPinField(),
        ],
        const SizedBox(height: 12),
        FilledButton.icon(
          key: const Key('login-officer-button'),
          onPressed: _isSubmitting || _selectedOfficer == null
              ? null
              : _loginOfficer,
          icon: _isSubmitting
              ? const SizedBox(
                  width: 17,
                  height: 17,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
              : const Icon(Icons.login, size: 19),
          label: const Text('Masuk Portal Officer'),
          style: FilledButton.styleFrom(
            padding: const EdgeInsets.symmetric(vertical: 14),
          ),
        ),
      ],
    );
  }

  Widget _buildPinField() {
    return TextField(
      key: const Key('officer-pin-field'),
      controller: _pinController,
      obscureText: _obscurePin,
      keyboardType: TextInputType.number,
      textInputAction: TextInputAction.done,
      onSubmitted: (_) => _isSubmitting ? null : _loginOfficer(),
      inputFormatters: <TextInputFormatter>[
        FilteringTextInputFormatter.digitsOnly,
        LengthLimitingTextInputFormatter(12),
      ],
      decoration: InputDecoration(
        labelText: 'PIN Officer',
        hintText: 'Masukkan PIN (default: 4 digit terakhir WA)',
        hintStyle: const TextStyle(fontSize: 12.5, color: AppColors.muted),
        labelStyle: const TextStyle(fontSize: 13, color: AppColors.ink),
        floatingLabelBehavior: FloatingLabelBehavior.always,
        prefixIcon: const Icon(Icons.password_outlined, size: 20),
        suffixIcon: IconButton(
          tooltip: _obscurePin ? 'Tampilkan PIN' : 'Sembunyikan PIN',
          icon: Icon(
            _obscurePin
                ? Icons.visibility_outlined
                : Icons.visibility_off_outlined,
            size: 20,
          ),
          onPressed: () => setState(() => _obscurePin = !_obscurePin),
        ),
        filled: true,
        fillColor: AppColors.cardSurface,
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 12,
          vertical: 14,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(11),
          borderSide: kTegasBorder,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(11),
          borderSide: kTegasBorder,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(11),
          borderSide: const BorderSide(color: AppColors.primary, width: 1.6),
        ),
      ),
    );
  }

  Widget _buildOfficerList(List<OfficerModel> filtered) {
    if (_isLoadingOfficers) {
      return const LoadingState(message: 'Memuat daftar pelayan...');
    }
    if (_officerError != null) {
      return ErrorState(message: _officerError!, onRetry: _loadOfficers);
    }
    if (filtered.isEmpty) {
      return EmptyState(
        icon: Icons.person_search_outlined,
        title: 'Pelayan Tidak Ditemukan',
        message: _officers.isEmpty
            ? 'Belum ada pelayan terdaftar di server.'
            : 'Coba kata kunci lain atau hubungi Admin BPH.',
      );
    }

    return ListView.separated(
      padding: EdgeInsets.zero,
      itemCount: filtered.length,
      separatorBuilder: (context, index) => const Divider(height: 1),
      itemBuilder: (context, index) {
        final officer = filtered[index];
        final isSelected = _selectedOfficer?.id == officer.id;
        return ListTile(
          dense: true,
          selected: isSelected,
          selectedTileColor: AppColors.izinBg,
          leading: CircleAvatar(
            radius: 17,
            backgroundColor: AppColors.pcmBlue,
            child: Text(
              officer.initials,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 11.5,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          title: Text(
            officer.name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: AppColors.ink,
            ),
          ),
          subtitle: Text(
            '${officer.division} • ${officer.campus}',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 11, color: AppColors.muted),
          ),
          trailing: Icon(
            isSelected ? Icons.check_circle : Icons.radio_button_unchecked,
            size: 19,
            color: isSelected ? AppColors.primary : AppColors.muted,
          ),
          onTap: () => setState(() {
            _selectedOfficer = officer;
            _pinController.clear();
            _obscurePin = true;
          }),
        );
      },
    );
  }

  Widget _buildAdminLogin() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        TextField(
          key: const Key('admin-code-field'),
          controller: _accessCodeController,
          obscureText: _obscureCode,
          textInputAction: TextInputAction.done,
          onSubmitted: (_) => _isSubmitting ? null : _loginAdmin(),
          decoration: InputDecoration(
            labelText: 'Kode Akses BPH',
            hintText: 'Masukkan kode akses Admin BPH',
            hintStyle: const TextStyle(fontSize: 12.5, color: AppColors.muted),
            labelStyle: const TextStyle(fontSize: 13, color: AppColors.ink),
            prefixIcon: const Icon(Icons.lock_outline, size: 20),
            suffixIcon: IconButton(
              tooltip: _obscureCode ? 'Tampilkan kode' : 'Sembunyikan kode',
              icon: Icon(
                _obscureCode
                    ? Icons.visibility_outlined
                    : Icons.visibility_off_outlined,
                size: 20,
              ),
              onPressed: () => setState(() => _obscureCode = !_obscureCode),
            ),
            filled: true,
            fillColor: AppColors.cardSurface,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(11),
              borderSide: kTegasBorder,
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(11),
              borderSide: kTegasBorder,
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(11),
              borderSide: const BorderSide(
                color: AppColors.primary,
                width: 1.6,
              ),
            ),
          ),
        ),
        const SizedBox(height: 14),
        FilledButton.icon(
          key: const Key('login-admin-button'),
          onPressed: _isSubmitting ? null : _loginAdmin,
          icon: _isSubmitting
              ? const SizedBox(
                  width: 17,
                  height: 17,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
              : const Icon(Icons.admin_panel_settings_outlined, size: 19),
          label: const Text('Masuk Portal Admin'),
          style: FilledButton.styleFrom(
            padding: const EdgeInsets.symmetric(vertical: 14),
          ),
        ),
      ],
    );
  }
}

class _RoleTab extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  const _RoleTab({
    super.key,
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(9),
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
          decoration: BoxDecoration(
            color: selected ? AppColors.primary : Colors.transparent,
            borderRadius: BorderRadius.circular(9),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Icon(
                icon,
                size: 19,
                color: selected ? Colors.white : AppColors.pcmNavy,
              ),
              const SizedBox(height: 4),
              Text(
                label,
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w700,
                  height: 1.25,
                  color: selected ? Colors.white : AppColors.pcmNavy,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
