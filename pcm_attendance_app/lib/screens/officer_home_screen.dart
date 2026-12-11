import 'package:flutter/material.dart';

import '../models/officer_model.dart';
import '../services/api_service.dart';
import '../services/session_service.dart';
import '../widgets/change_pin_dialog.dart';
import '../widgets/pcm_logo_badge.dart';
import '../widgets/status_badge.dart';
import 'officer/officer_directory_tab.dart';
import 'officer/officer_events_tab.dart';
import 'officer/officer_recap_tab.dart';

/// Portal utama Officer dengan tiga tab khusus pelayan.
class OfficerHomeScreen extends StatefulWidget {
  final OfficerModel? officer;
  final ApiService? apiService;

  const OfficerHomeScreen({super.key, this.officer, this.apiService});

  @override
  State<OfficerHomeScreen> createState() => _OfficerHomeScreenState();
}

class _OfficerHomeScreenState extends State<OfficerHomeScreen> {
  late final ApiService _apiService = widget.apiService ?? ApiService();
  late final OfficerModel? _officer =
      widget.officer ?? SessionService.current?.officer;
  int _currentIndex = 0;

  void _logout() {
    SessionService.logout();
    Navigator.of(context).pushNamedAndRemoveUntil('/', (route) => false);
  }

  Future<void> _changePin() async {
    final officer = _officer;
    if (officer == null || officer.id == null) return;

    final changed = await showChangePinDialog(
      context: context,
      officer: officer,
      apiService: _apiService,
    );
    if (changed == true && mounted) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text('PIN Officer berhasil diperbarui.'),
            backgroundColor: AppColors.hadir,
            behavior: SnackBarBehavior.floating,
          ),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final officer = _officer;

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
            const Text(
              'Portal Officer',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 16.5, fontWeight: FontWeight.w800),
            ),
            Text(
              officer?.name ?? 'PCM Jakarta Attendance',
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
            tooltip: 'Ganti PIN',
            onPressed: officer == null ? null : _changePin,
            icon: const Icon(Icons.lock_reset),
          ),
          IconButton(
            tooltip: 'Keluar',
            onPressed: _logout,
            icon: const Icon(Icons.logout),
          ),
        ],
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(26),
          child: _OfficerTaglineBar(),
        ),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 800),
            child: SizedBox.expand(
              child: officer == null
                  ? _buildMissingSession()
                  : IndexedStack(
                      index: _currentIndex,
                      children: <Widget>[
                        OfficerEventsTab(
                          officer: officer,
                          apiService: _apiService,
                        ),
                        OfficerRecapTab(
                          officer: officer,
                          apiService: _apiService,
                        ),
                        OfficerDirectoryTab(
                          apiService: _apiService,
                          currentOfficer: officer,
                        ),
                      ],
                    ),
            ),
          ),
        ),
      ),
      bottomNavigationBar: officer == null
          ? null
          : BottomNavigationBar(
              currentIndex: _currentIndex,
              onTap: (index) => setState(() => _currentIndex = index),
              type: BottomNavigationBarType.fixed,
              backgroundColor: AppColors.primary,
              selectedItemColor: Colors.white,
              unselectedItemColor: const Color(0xFF9FB4D1),
              selectedFontSize: 11,
              unselectedFontSize: 11,
              selectedLabelStyle: const TextStyle(fontWeight: FontWeight.w800),
              unselectedLabelStyle: const TextStyle(
                fontWeight: FontWeight.w600,
              ),
              elevation: 10,
              items: const <BottomNavigationBarItem>[
                BottomNavigationBarItem(
                  icon: Icon(Icons.event_available_outlined),
                  activeIcon: Icon(Icons.event_available),
                  label: 'Event & Absensi',
                ),
                BottomNavigationBarItem(
                  icon: Icon(Icons.insights_outlined),
                  activeIcon: Icon(Icons.insights),
                  label: 'Rekap Saya',
                ),
                BottomNavigationBarItem(
                  icon: Icon(Icons.groups_outlined),
                  activeIcon: Icon(Icons.groups),
                  label: 'Daftar Pelayan',
                ),
              ],
            ),
    );
  }

  Widget _buildMissingSession() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            const Icon(
              Icons.lock_person_outlined,
              size: 42,
              color: AppColors.muted,
            ),
            const SizedBox(height: 12),
            const Text(
              'Sesi Officer Tidak Ditemukan',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: AppColors.ink,
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'Silakan kembali ke halaman login dan pilih nama pelayan.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12.5, color: AppColors.muted),
            ),
            const SizedBox(height: 14),
            FilledButton.icon(
              onPressed: _logout,
              icon: const Icon(Icons.login, size: 18),
              label: const Text('Ke Halaman Login'),
            ),
          ],
        ),
      ),
    );
  }
}

class _OfficerTaglineBar extends StatelessWidget {
  const _OfficerTaglineBar();

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 26,
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: const BoxDecoration(
        color: AppColors.pcmNavyDark,
        border: Border(bottom: BorderSide(color: Color(0x334A90E2))),
      ),
      alignment: Alignment.center,
      child: const FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(
          'Follow Jesus. Embrace His Mission. Change the World.',
          maxLines: 1,
          style: TextStyle(
            fontSize: 10.5,
            fontStyle: FontStyle.italic,
            fontWeight: FontWeight.w600,
            color: Color(0xFFBBD6F5),
            letterSpacing: 0.2,
          ),
        ),
      ),
    );
  }
}
