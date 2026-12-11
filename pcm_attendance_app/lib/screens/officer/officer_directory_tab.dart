import 'package:flutter/material.dart';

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

  const OfficerDirectoryTab({super.key, required this.apiService});

  @override
  State<OfficerDirectoryTab> createState() => _OfficerDirectoryTabState();
}

class _OfficerDirectoryTabState extends State<OfficerDirectoryTab> {
  List<OfficerModel> _officers = <OfficerModel>[];
  bool _isLoading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _loadOfficers();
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

    return RefreshIndicator(
      onRefresh: _loadOfficers,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
        children: <Widget>[
          Row(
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
          ),
          const SizedBox(height: 12),
          ..._officers.map(
            (officer) => Card(
              margin: const EdgeInsets.only(bottom: 9),
              shape: RoundedRectangleBorder(
                borderRadius: kCardRadius,
                side: kTegasBorder,
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 13,
                  vertical: 11,
                ),
                child: Row(
                  children: <Widget>[
                    Container(
                      width: 40,
                      height: 40,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: <Color>[
                            AppColors.pcmBlue,
                            AppColors.pcmBlueDeep,
                          ],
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
                    PillBadge(
                      label: officer.division,
                      background: AppColors.izinBg,
                      foreground: AppColors.izin,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
