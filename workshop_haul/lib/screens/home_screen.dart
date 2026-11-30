import 'package:flutter/material.dart';
import '../services/steam_service.dart';
import '../services/history_service.dart';
import '../utils/theme.dart';
import 'search_tab.dart';
import 'download_tab.dart';
import 'history_tab.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _currentIndex = 0;

  final SteamService _steamService = SteamService();
  final HistoryService _historyService = HistoryService();

  // 共享状态
  String _selectedAppId = '';
  String _selectedGameName = '';
  String _workshopId = '';

  late final List<Widget> _tabs;

  @override
  void initState() {
    super.initState();
    _tabs = [
      SearchTab(
        steamService: _steamService,
        onGameSelected: _onGameSelected,
      ),
      DownloadTab(
        steamService: _steamService,
        historyService: _historyService,
        appId: _selectedAppId,
        gameName: _selectedGameName,
        workshopId: _workshopId,
      ),
      HistoryTab(
        historyService: _historyService,
        onRedownload: _onRedownload,
      ),
    ];
  }

  void _onGameSelected(String appId, String gameName) {
    setState(() {
      _selectedAppId = appId;
      _selectedGameName = gameName;
      _currentIndex = 1; // 切换到下载 Tab
      _tabs[1] = DownloadTab(
        steamService: _steamService,
        historyService: _historyService,
        appId: appId,
        gameName: gameName,
        workshopId: _workshopId,
      );
    });
  }

  void _onRedownload(String appId, String workshopId) {
    setState(() {
      _selectedAppId = appId;
      _workshopId = workshopId;
      _currentIndex = 1;
      _tabs[1] = DownloadTab(
        steamService: _steamService,
        historyService: _historyService,
        appId: appId,
        gameName: _selectedGameName,
        workshopId: workshopId,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Image.asset('assets/icons/app_icon.png', width: 28, height: 28),
            const SizedBox(width: 10),
            const Text('WorkshopHaul'),
          ],
        ),
        flexibleSpace: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [AppTheme.accent, AppTheme.accentLight],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
        ),
      ),
      body: IndexedStack(
        index: _currentIndex,
        children: _tabs,
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        onTap: (index) => setState(() => _currentIndex = index),
        backgroundColor: AppTheme.bgSecondary,
        selectedItemColor: AppTheme.accentLight,
        unselectedItemColor: AppTheme.textSecondary,
        selectedFontSize: 13,
        unselectedFontSize: 13,
        type: BottomNavigationBarType.fixed,
        elevation: 8,
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.search),
            label: '搜游戏',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.download),
            label: '下载',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.history),
            label: '历史',
          ),
        ],
      ),
    );
  }
}
