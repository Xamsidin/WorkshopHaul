import 'dart:convert';
import 'dart:io' show Platform;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:cached_network_image/cached_network_image.dart';
import 'package:url_launcher/url_launcher.dart';

// 登录 WebView：桌面端独立原生窗口 / 移动端口内嵌 WebView
import 'package:desktop_webview_window/desktop_webview_window.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../services/account_service.dart';
import '../services/history_service.dart';
import '../utils/theme.dart';

class HistoryTab extends StatefulWidget {
  final AccountService accountService;
  final HistoryService historyService;
  final Function(String appId, String workshopId) onRedownload;

  const HistoryTab({
    super.key,
    required this.accountService,
    required this.historyService,
    required this.onRedownload,
  });

  @override
  State<HistoryTab> createState() => _HistoryTabState();
}

class _HistoryTabState extends State<HistoryTab> {
  bool _checkingUpdate = false;

  /// 弹出内嵌 WebView 登录 Steam（三端统一）
  Future<void> _showLogin() async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (ctx) => _SteamLoginPage(
          onSuccess: (username, cookie) async {
            await widget.accountService.saveLogin(
              username: username,
              cookie: cookie,
            );
            if (mounted) {
              Navigator.pop(ctx);
              setState(() {});
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text('✅ 欢迎 $username')),
              );
            }
          },
        ),
      ),
    );
  }

  Future<void> _checkUpdate() async {
    setState(() => _checkingUpdate = true);
    try {
      final resp = await http.get(
        Uri.parse(AccountService.checkUpdateUrl),
        headers: {'User-Agent': 'WorkshopHaul-${AccountService.version}'},
      ).timeout(const Duration(seconds: 10));
      if (resp.statusCode != 200) throw Exception('HTTP ${resp.statusCode}');
      final data = jsonDecode(resp.body);
      final latest = (data['tag_name'] ?? '').toString();
      final body = (data['body'] ?? '').toString();
      final url = (data['html_url'] ?? '').toString();
      if (!mounted) return;

      if (latest.isEmpty || latest == 'v${AccountService.version}') {
        showDialog(
          context: context,
          builder: (_) => AlertDialog(
            title: const Text('已是最新版本'),
            content: Text('当前版本 v${AccountService.version}'),
            actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('确定'))],
          ),
        );
      } else {
        showDialog(
          context: context,
          builder: (_) => AlertDialog(
            title: Text('有新版本 $latest'),
            content: SingleChildScrollView(child: Text(body.isEmpty ? '点下方链接查看更新内容' : body)),
            actions: [
              TextButton(onPressed: () => Navigator.pop(context), child: const Text('取消')),
              ElevatedButton.icon(
                onPressed: () { if (url.isNotEmpty) launchUrl(Uri.parse(url)); },
                icon: const Icon(Icons.open_in_new, size: 18),
                label: const Text('去下载'),
              ),
            ],
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('检查更新失败: $e')));
      }
    } finally {
      if (mounted) setState(() => _checkingUpdate = false);
    }
  }

  Future<void> _logout() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('确认退出'), content: const Text('确定要退出 Steam 登录吗？'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('取消')),
          TextButton(onPressed: () => Navigator.pop(c, true), child: const Text('退出'), style: TextButton.styleFrom(foregroundColor: AppTheme.error)),
        ],
      ),
    );
    if (confirm == true) {
      await widget.accountService.logout();
      if (mounted) {
        setState(() {});
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('已退出登录')));
      }
    }
  }

  Future<void> _showAbout() async {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Row(children: [
          Image.asset('assets/icons/app_icon.png', width: 32, height: 32),
          const SizedBox(width: 10),
          const Text('关于 WorkshopHaul'),
        ]),
        content: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            Center(child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
              decoration: BoxDecoration(color: AppTheme.accent.withOpacity(0.2), borderRadius: BorderRadius.circular(12)),
              child: Text('v${AccountService.version}',
                  style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppTheme.accentLight)),
            )),
            const SizedBox(height: 14),
            _aboutRow(Icons.system_update, '检查更新', () { Navigator.pop(ctx); _checkUpdate(); }),
            _aboutRow(Icons.code, 'GitHub 项目', () { launchUrl(Uri.parse(AccountService.repo)); }),
            _aboutRow(Icons.bug_report, '反馈问题', () { launchUrl(Uri.parse('${AccountService.repo}/issues')); }),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Colors.orange.withOpacity(0.08),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.orange.withOpacity(0.3)),
              ),
              child: const Text(
                '本应用完全由 AI 自动生成。',
                style: TextStyle(fontSize: 11, color: Colors.orange),
              ),
            ),
            const SizedBox(height: 8),
            const Text('MIT License', style: TextStyle(fontSize: 11, color: AppTheme.textMuted), textAlign: TextAlign.center),
          ]),
        ),
        actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('关闭'))],
      ),
    );
  }

  Widget _aboutRow(IconData icon, String label, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
        child: Row(children: [
          Icon(icon, size: 20, color: AppTheme.accentLight),
          const SizedBox(width: 12),
          Expanded(child: Text(label, style: const TextStyle(fontSize: 14))),
          const Icon(Icons.chevron_right, color: AppTheme.textMuted, size: 18),
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final acct = widget.accountService;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // ===== 登录卡片 =====
        if (acct.isLoggedIn)
          Card(
            color: AppTheme.bgSecondary,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(children: [
                CircleAvatar(radius: 28, backgroundColor: AppTheme.accent.withOpacity(0.2),
                    child: const Icon(Icons.person, size: 28, color: AppTheme.accentLight)),
                const SizedBox(width: 14),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const Text('已登录 Steam', style: TextStyle(fontSize: 12, color: AppTheme.textMuted)),
                  const SizedBox(height: 4),
                  Text(acct.loggedUser, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600)),
                ])),
                OutlinedButton.icon(onPressed: _logout, icon: const Icon(Icons.logout, size: 18),
                    label: const Text('退出'),
                    style: OutlinedButton.styleFrom(foregroundColor: AppTheme.error, side: const BorderSide(color: AppTheme.error))),
              ]),
            ),
          )
        else
          Card(
            color: AppTheme.bgSecondary,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Row(children: [
                  Icon(Icons.lock_open, color: AppTheme.accentLight), SizedBox(width: 8),
                  Text('Steam 登录', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                ]),
                const SizedBox(height: 6),
                const Text('登录后可下载需要账号的创意工坊物品', style: TextStyle(fontSize: 12, color: AppTheme.textMuted)),
                const SizedBox(height: 14),
                SizedBox(width: double.infinity, height: 46,
                  child: ElevatedButton.icon(onPressed: _showLogin,
                    icon: const Icon(Icons.login, size: 20),
                    label: const Text('登录 Steam', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
                    style: ElevatedButton.styleFrom(backgroundColor: AppTheme.accent, foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8))))),
              ]),
            ),
          ),

        const SizedBox(height: 12),

        // ===== 已下载内容 =====
        Card(
          color: AppTheme.bgSecondary,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          child: InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: () => Navigator.push(context, MaterialPageRoute(
              builder: (_) => _DownloadedItemsPage(historyService: widget.historyService, onRedownload: widget.onRedownload),
            )),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(children: [
                Container(width: 44, height: 44,
                  decoration: BoxDecoration(color: AppTheme.accent.withOpacity(0.2), borderRadius: BorderRadius.circular(10)),
                  child: const Icon(Icons.inventory_2, color: AppTheme.accentLight, size: 24)),
                const SizedBox(width: 14),
                const Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('已下载内容', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
                  SizedBox(height: 3),
                  Text('查看/管理下载历史', style: TextStyle(fontSize: 12, color: AppTheme.textMuted)),
                ])),
                const Icon(Icons.chevron_right, color: AppTheme.textMuted),
              ]),
            ),
          ),
        ),

        const SizedBox(height: 12),

        // ===== 关于 =====
        Card(
          color: AppTheme.bgSecondary,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          child: InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: _showAbout,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(children: [
                Container(width: 44, height: 44,
                  decoration: BoxDecoration(color: AppTheme.accent.withOpacity(0.2), borderRadius: BorderRadius.circular(10)),
                  child: const Icon(Icons.info_outline, color: AppTheme.accentLight, size: 24)),
                const SizedBox(width: 14),
                const Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('关于', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
                  SizedBox(height: 3),
                  Text('版本 v${AccountService.version}', style: TextStyle(fontSize: 12, color: AppTheme.textMuted)),
                ])),
                const Icon(Icons.chevron_right, color: AppTheme.textMuted),
              ]),
            ),
          ),
        ),
      ],
    );
  }
}

/// Steam 登录页 — 三端统一 WebView 登录。
/// 桌面端（Linux/Windows）用 desktop_webview_window：独立原生窗口进程，崩了不炸主 app。
/// 移动端（Android/iOS）用 webview_flutter：内嵌官方支持，稳定。
class _SteamLoginPage extends StatefulWidget {
  final Future<void> Function(String username, String cookie) onSuccess;
  const _SteamLoginPage({required this.onSuccess});

  @override
  State<_SteamLoginPage> createState() => _SteamLoginPageState();
}

class _SteamLoginPageState extends State<_SteamLoginPage> {
  static const _loginUrl = 'https://store.steampowered.com/login/?redir=%2F';

  // 桌面端独立原生窗口
  Webview? _desktopWindow;
  final bool _isDesktop = Platform.isLinux || Platform.isWindows || Platform.isMacOS;
  bool _desktopAvailable = false;
  bool _desktopChecked = false;

  // 移动端内嵌 WebView
  WebViewController? _mobileController;
  bool _mobileLoading = true;

  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    if (_isDesktop) {
      // 检查 desktop_webview_window 是否可用
      final avail = await WebviewWindow.isWebviewAvailable();
      if (mounted) {
        setState(() {
          _desktopAvailable = avail;
          _desktopChecked = true;
        });
      }
      if (avail) {
        // 桌面端创建独立原生窗口
        try {
          final w = await WebviewWindow.create(
            configuration: const CreateConfiguration(
              title: 'Steam 登录 - WorkshopHaul',
              windowWidth: 1200,
              windowHeight: 850,
            ),
          );
          w.launch(_loginUrl); // void，不需要 await
          if (mounted) setState(() => _desktopWindow = w);
        } catch (e, st) {
          debugPrint('[Desktop] create window failed: $e\n$st');
          if (mounted) setState(() => _desktopAvailable = false);
        }
      }
    } else {
      // 移动端创建内嵌 WebView
      try {
        final c = WebViewController()
          ..setJavaScriptMode(JavaScriptMode.unrestricted)
          // 不设背景色，让页面自己渲染（避免遮挡）
          ..setNavigationDelegate(NavigationDelegate(
            onPageStarted: (url) {
              debugPrint('[WebView] pageStarted: $url');
              if (mounted) setState(() => _mobileLoading = true);
            },
            onPageFinished: (url) {
              debugPrint('[WebView] pageFinished: $url');
              if (mounted) setState(() => _mobileLoading = false);
              // 页面加载完后检查是否空白，空白则刷新
              _checkAndRecoverBlank();
            },
            onWebResourceError: (error) {
              debugPrint('[WebView] resourceError: ${error.description} (${error.errorCode}) url=${error.url}');
            },
            onNavigationRequest: (req) {
              debugPrint('[WebView] navRequest: ${req.url}');
              // 全部放行 http(s)，其他协议也放行让 WebView 自己处理
              // 拦截可能导致当前页面被清空
              return NavigationDecision.navigate;
            },
          ))
          ..loadRequest(Uri.parse(_loginUrl));
        if (mounted) setState(() => _mobileController = c);
      } catch (e, st) {
        debugPrint('[Mobile] init webview failed: $e\n$st');
      }
    }
  }

  @override
  void dispose() {
    // 关掉桌面端窗口
    _desktopWindow?.close();
    super.dispose();
  }

  /// 检测页面是否空白，空白则自动刷新恢复
  Future<void> _checkAndRecoverBlank() async {
    final c = _mobileController;
    if (c == null || !mounted) return;
    // 等 2 秒让 JS 执行完
    await Future.delayed(const Duration(seconds: 2));
    if (!mounted) return;
    try {
      final result = await c.runJavaScriptReturningResult(
        'document.body ? document.body.innerText.trim().length : 0'
      );
      final textLen = int.tryParse(result.toString()) ?? 0;
      debugPrint('[WebView] body text length: $textLen');
      if (textLen < 10 && mounted) {
        debugPrint('[WebView] blank page detected, reloading...');
        await c.reload();
      }
    } catch (e) {
      debugPrint('[WebView] blank check failed: $e');
    }
  }

  Future<void> _completeLogin() async {
    setState(() => _saving = true);
    try {
      String cookie = '';
      String username = 'Steam User';

      if (_isDesktop && _desktopAvailable) {
        final w = _desktopWindow;
        if (w == null) throw Exception('原生窗口未就绪');
        final result = await w.evaluateJavaScript('document.cookie');
        cookie = (result ?? '').toString().trim();

        // 尝试提取用户名
        try {
          final u = await w.evaluateJavaScript('''
            (() => {
              for (const s of ['.account_name', '.pulldown_user_name', '.user_name']) {
                const el = document.querySelector(s);
                if (el && el.textContent.trim()) return el.textContent.trim();
              }
              return '';
            })()''');
          final n = (u ?? '').toString().trim();
          if (n.isNotEmpty) username = n;
        } catch (_) {}

        // 关掉原生窗口
        w.close();
      } else {
        // 移动端内嵌 WebView
        final c = _mobileController;
        if (c == null) throw Exception('WebView 未就绪');
        final result = await c.runJavaScriptReturningResult('document.cookie');
        cookie = result.toString().replaceAll('"', '').trim();

        try {
          final u = await c.runJavaScriptReturningResult('''
            (() => {
              for (const s of ['.account_name', '.pulldown_user_name', '.user_name']) {
                const el = document.querySelector(s);
                if (el && el.textContent.trim()) return el.textContent.trim();
              }
              return '';
            })()''');
          final n = u.toString().replaceAll('"', '').trim();
          if (n.isNotEmpty) username = n;
        } catch (_) {}
      }

      if (cookie.isEmpty || !cookie.contains('sessionid')) {
        if (!mounted) return;
        setState(() => _saving = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('还没检测到登录态，请先登录完成再点此按钮')),
        );
        return;
      }

      await widget.onSuccess(username, cookie);
    } catch (e, st) {
      debugPrint('[Login] complete failed: $e\n$st');
      if (mounted) {
        setState(() => _saving = false);
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('登录失败: $e')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    // 桌面端 + 不可用 → 显示错误信息
    if (_isDesktop && _desktopChecked && !_desktopAvailable) {
      return Scaffold(
        appBar: AppBar(title: const Text('Steam 登录')),
        body: Center(child: Padding(padding: const EdgeInsets.all(24), child: Column(
          mainAxisAlignment: MainAxisAlignment.center, children: [
          const Icon(Icons.cloud_off, size: 56, color: AppTheme.textMuted),
          const SizedBox(height: 16),
          const Text('原生浏览器组件不可用', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
          const SizedBox(height: 6),
          Text(Platform.isWindows
              ? 'Windows 需要安装 WebView2 Runtime（通常 Win10/11 自带）'
              : Platform.isLinux
                  ? 'Linux 需要安装: sudo apt install libwebkit2gtk-4.1-dev libsoup-3.0-dev'
                  : 'macOS 需要系统自带的 WKWebView',
              style: const TextStyle(fontSize: 12, color: AppTheme.textMuted),
              textAlign: TextAlign.center),
          const SizedBox(height: 20),
          ElevatedButton.icon(
            onPressed: () => Navigator.pop(context),
            icon: const Icon(Icons.arrow_back),
            label: const Text('返回'),
          ),
        ],
        ))),
      );
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Steam 登录')),
      body: _isDesktop
          ? _buildDesktopView()
          : _buildMobileView(),
      bottomNavigationBar: SafeArea(
        top: false,
        child: Container(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 14),
          decoration: const BoxDecoration(
            color: AppTheme.bgSecondary,
            border: Border(top: BorderSide(color: AppTheme.bgTertiary, width: 0.5)),
          ),
          child: SizedBox(
            height: 48,
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: _saving ? null : _completeLogin,
              icon: _saving
                  ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                  : const Icon(Icons.check, size: 20),
              label: Text(_saving ? '正在保存...' : '我已登录完成',
                  style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.accent,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// 桌面端视图：只显示状态提示 + 底部按钮（原生浏览器窗口独立弹出）
  Widget _buildDesktopView() {
    if (!_desktopChecked) {
      return const Center(child: CircularProgressIndicator());
    }
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          const Icon(Icons.open_in_browser, size: 56, color: AppTheme.accent),
          const SizedBox(height: 16),
          const Text('浏览器窗口应该已经弹出',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600)),
          const SizedBox(height: 8),
          Text(
            '在弹出的窗口里完成 Steam 登录后，回到这里点"我已登录完成"按钮。\n如果窗口没弹出来，看看任务栏或 Alt+Tab。',
            style: TextStyle(fontSize: 13, color: AppTheme.textMuted),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 20),
          Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            TextButton.icon(
              onPressed: () async {
                if (_desktopWindow != null) {
                  try { _desktopWindow!.launch(_loginUrl); } catch (_) {}
                }
              },
              icon: const Icon(Icons.refresh, size: 16),
              label: const Text('重新打开', style: TextStyle(fontSize: 13)),
            ),
            const SizedBox(width: 10),
            TextButton.icon(
              onPressed: () async {
                await launchUrl(Uri.parse(_loginUrl));
              },
              icon: const Icon(Icons.open_in_new, size: 16),
              label: const Text('用系统浏览器', style: TextStyle(fontSize: 13)),
            ),
          ]),
        ]),
      ),
    );
  }

  /// 移动端视图：内嵌 WebView
  Widget _buildMobileView() {
    if (_mobileController == null) {
      return const Center(child: CircularProgressIndicator());
    }
    return Stack(children: [
      WebViewWidget(controller: _mobileController!),
      if (_mobileLoading) const Center(child: CircularProgressIndicator()),
    ]);
  }
}

/// "已下载内容" 页面
class _DownloadedItemsPage extends StatefulWidget {
  final HistoryService historyService;
  final Function(String appId, String workshopId) onRedownload;
  const _DownloadedItemsPage({required this.historyService, required this.onRedownload});

  @override
  State<_DownloadedItemsPage> createState() => _DownloadedItemsPageState();
}

class _DownloadedItemsPageState extends State<_DownloadedItemsPage> {
  List<HistoryItem> _items = [];
  bool _loading = true;

  @override
  void initState() { super.initState(); _load(); }
  Future<void> _load() async {
    setState(() => _loading = true);
    final items = await widget.historyService.getAll();
    if (mounted) setState(() { _items = items; _loading = false; });
  }

  Future<void> _removeItem(String workshopId) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('确认删除'), content: const Text('确定删除这条记录？'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('取消')),
          TextButton(onPressed: () => Navigator.pop(c, true), child: const Text('删除')),
        ],
      ),
    );
    if (confirm == true) { await widget.historyService.remove(workshopId); _load(); }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('已下载内容')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _items.isEmpty
              ? Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
                  const Icon(Icons.inbox, size: 56, color: AppTheme.textMuted),
                  const SizedBox(height: 12),
                  const Text('还没有下载记录', style: TextStyle(color: AppTheme.textMuted)),
                ]))
              : _buildList(),
    );
  }

  Widget _buildList() {
    final groups = <String, List<HistoryItem>>{};
    for (final item in _items) {
      final key = item.appId.isEmpty ? 'unknown' : item.appId;
      groups.putIfAbsent(key, () => []).add(item);
    }
    return ListView(
      padding: const EdgeInsets.all(12),
      children: [
        Text('共 ${_items.length} 条记录', style: const TextStyle(fontSize: 12, color: AppTheme.textMuted)),
        const SizedBox(height: 10),
        for (final entry in groups.entries) ...[
          Card(shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Container(padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: const BoxDecoration(color: AppTheme.bgTertiary,
                  borderRadius: BorderRadius.vertical(top: Radius.circular(12))),
                child: Row(children: [
                  const Icon(Icons.videogame_asset, size: 18, color: AppTheme.accentLight),
                  const SizedBox(width: 8),
                  Expanded(child: Text(
                    entry.value.first.gameName.isEmpty ? 'AppID: ${entry.key}' : entry.value.first.gameName,
                    style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600))),
                  Text('${entry.value.length} 个', style: const TextStyle(fontSize: 12, color: AppTheme.textMuted)),
                ])),
              for (final item in entry.value) _row(item),
            ])),
          const SizedBox(height: 10),
        ],
      ],
    );
  }

  Widget _row(HistoryItem item) {
    return Container(padding: const EdgeInsets.all(12),
      decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: AppTheme.bgTertiary, width: 0.5))),
      child: Row(children: [
        if (item.previewUrl != null)
          ClipRRect(borderRadius: BorderRadius.circular(4),
            child: CachedNetworkImage(imageUrl: item.previewUrl!, width: 54, height: 54, fit: BoxFit.cover,
              placeholder: (_,__) => Container(width: 54, height: 54, color: AppTheme.bgInput),
              errorWidget: (_,__,___) => Container(width: 54, height: 54, color: AppTheme.bgInput, child: const Icon(Icons.image_not_supported, size: 18))))
        else Container(width: 54, height: 54, decoration: BoxDecoration(color: AppTheme.bgInput, borderRadius: BorderRadius.circular(4)), child: const Icon(Icons.inventory_2, size: 22)),
        const SizedBox(width: 12),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(item.itemName, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500), maxLines: 1, overflow: TextOverflow.ellipsis),
          const SizedBox(height: 3),
          Text('${item.formattedTime} · ${item.formattedSize}', style: const TextStyle(fontSize: 11, color: AppTheme.textMuted)),
        ])),
        Row(mainAxisSize: MainAxisSize.min, children: [
          IconButton(icon: const Icon(Icons.download, size: 18), onPressed: () => widget.onRedownload(item.appId, item.workshopId), color: AppTheme.accentLight),
          IconButton(icon: const Icon(Icons.delete_outline, size: 18), onPressed: () => _removeItem(item.workshopId), color: AppTheme.error),
        ]),
      ]));
  }
}
