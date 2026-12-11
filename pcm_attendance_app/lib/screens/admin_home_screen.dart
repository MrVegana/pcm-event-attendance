import 'package:flutter/material.dart';

import '../services/api_service.dart';
import '../services/session_service.dart';
import '../widgets/pcm_logo_badge.dart';
import '../widgets/status_badge.dart';
import 'admin/admin_events_tab.dart';
import 'admin/admin_monitoring_tab.dart';
import 'admin/admin_officers_tab.dart';

/// Portal utama Admin BPH dengan tiga tab.
class AdminHomeScreen extends StatefulWidget {
  final ApiService? apiService;

  const AdminHomeScreen({super.key, this.apiService});

  @override
  State<AdminHomeScreen> createState() => _AdminHomeScreenState();
}

class _AdminHomeScreenState extends State<AdminHomeScreen> {
  late final ApiService _apiService = widget.apiService ?? ApiService();
  int _currentIndex = 0;

  void _logout() {
    SessionService.logout();
    Navigator.of(context).pushNamedAndRemoveUntil('/', (route) => false);
  }

  @override
  Widget build(BuildContext context) {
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
              'Portal Admin BPH',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 16.5, fontWeight: FontWeight.w800),
            ),
            Text(
              'PCM Jakarta Attendance',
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
            tooltip: 'Keluar',
            onPressed: _logout,
            icon: const Icon(Icons.logout),
          ),
        ],
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(26),
          child: _AdminTaglineBar(),
        ),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 800),
            child: SizedBox.expand(
              child: IndexedStack(
                index: _currentIndex,
                children: <Widget>[
                  AdminMonitoringTab(apiService: _apiService),
                  AdminEventsTab(apiService: _apiService),
                  AdminOfficersTab(apiService: _apiService),
                ],
              ),
            ),
          ),
        ),
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        onTap: (index) => setState(() => _currentIndex = index),
        type: BottomNavigationBarType.fixed,
        backgroundColor: AppColors.primary,
        selectedItemColor: Colors.white,
        unselectedItemColor: const Color(0xFF9FB4D1),
        selectedFontSize: 11,
        unselectedFontSize: 11,
        selectedLabelStyle: const TextStyle(fontWeight: FontWeight.w800),
        unselectedLabelStyle: const TextStyle(fontWeight: FontWeight.w600),
        elevation: 10,
        items: const <BottomNavigationBarItem>[
          BottomNavigationBarItem(
            icon: Icon(Icons.monitor_heart_outlined),
            activeIcon: Icon(Icons.monitor_heart),
            label: 'Monitoring',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.event_note_outlined),
            activeIcon: Icon(Icons.event_note),
            label: 'Kelola Event',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.groups_outlined),
            activeIcon: Icon(Icons.groups),
            label: 'Anggota',
          ),
        ],
      ),
    );
  }
}

class _AdminTaglineBar extends StatelessWidget {
  const _AdminTaglineBar();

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
