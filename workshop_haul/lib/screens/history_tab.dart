import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:cached_network_image/cached_network_image.dart';
import 'package:url_launcher/url_launcher.dart';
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

/// 全屏 WebView 登录 Steam — 带崩溃防护。
/// WebView 原生层初始化失败时，自动 fallback 到外部浏览器 + 手动 Cookie。
class _SteamLoginPage extends StatefulWidget {
  final Future<void> Function(String username, String cookie) onSuccess;
  const _SteamLoginPage({required this.onSuccess});

  @override
  State<_SteamLoginPage> createState() => _SteamLoginPageState();
}

class _SteamLoginPageState extends State<_SteamLoginPage> {
  WebViewController? _controller;
  bool _loading = true;
  bool _saving = false;
  String? _initError;

  @override
  void initState() {
    super.initState();
    _tryInitWebView();
  }

  Future<void> _tryInitWebView() async {
    try {
      final c = WebViewController()
        ..setJavaScriptMode(JavaScriptMode.unrestricted)
        ..setBackgroundColor(const Color(0xFF1B2838))
        ..setNavigationDelegate(NavigationDelegate(
          onPageStarted: (_) { if (mounted) setState(() => _loading = true); },
          onPageFinished: (_) { if (mounted) setState(() => _loading = false); },
          onWebResourceError: (error) {
            debugPrint('[WebView] resource error: ${error.description} (${error.errorCode})');
          },
          onNavigationRequest: (req) {
            if (req.url.startsWith('http://') || req.url.startsWith('https://')) {
              return NavigationDecision.navigate;
            }
            return NavigationDecision.prevent;
          },
        ))
        ..loadRequest(Uri.parse('https://store.steampowered.com/login/?redir=%2F'));
      // 触发一次操作确认原生层真的起来了
      await c.getUserAgent();
      if (mounted) setState(() => _controller = c);
    } catch (e, st) {
      debugPrint('[WebView] init FAILED: $e\n$st');
      if (mounted) {
        setState(() {
          _initError = e.toString();
          _loading = false;
        });
      }
    }
  }

  Future<void> _completeLogin() async {
    final c = _controller;
    if (c == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('WebView 未就绪，请用"手动输入 Cookie"登录')),
      );
      return;
    }
    setState(() => _saving = true);
    try {
      final result = await c.runJavaScriptReturningResult('document.cookie');
      final cookie = result.toString().replaceAll('"', '').trim();
      if (cookie.isEmpty || !cookie.contains('sessionid')) {
        if (!mounted) return;
        setState(() => _saving = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('还没检测到登录态，请先在上方页面登录')),
        );
        return;
      }
      String username = 'Steam User';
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
      await widget.onSuccess(username, cookie);
    } catch (e) {
      if (mounted) {
        setState(() => _saving = false);
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('登录失败: $e')));
      }
    }
  }

  Future<void> _manualCookie() async {
    final uCtrl = TextEditingController();
    final cCtrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('手动输入 Cookie'),
        content: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
          const Text('浏览器登录 Steam → F12 → Application → Cookies → 复制 cookie',
              style: TextStyle(fontSize: 12, color: AppTheme.textMuted)),
          const SizedBox(height: 10),
          TextField(controller: uCtrl, decoration: const InputDecoration(labelText: '用户名（备注）')),
          const SizedBox(height: 8),
          TextField(controller: cCtrl, maxLines: 4,
            decoration: const InputDecoration(labelText: 'Cookie', hintText: 'sessionid=xxx; steamLogin=yyy; ...')),
        ])),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('取消')),
          ElevatedButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('保存')),
        ],
      ),
    );
    if (ok == true && context.mounted) {
      await widget.onSuccess(
        uCtrl.text.trim().isEmpty ? 'Steam User' : uCtrl.text.trim(),
        cCtrl.text.trim(),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    // 全局防护：WebView 原生层崩溃时不要让整个 app 崩掉
    ErrorWidget.builder = (details) {
      return Container(
        color: AppTheme.bgPrimary,
        padding: const EdgeInsets.all(24),
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          const Icon(Icons.error_outline, size: 64, color: Colors.orange),
          const SizedBox(height: 16),
          const Text('WebView 崩溃了', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
          const SizedBox(height: 8),
          Text(details.exceptionAsString(), style: const TextStyle(fontSize: 12, color: AppTheme.textMuted), maxLines: 3, overflow: TextOverflow.ellipsis),
          const SizedBox(height: 20),
          ElevatedButton.icon(
            onPressed: () => Navigator.pop(context),
            icon: const Icon(Icons.arrow_back),
            label: const Text('返回'),
          ),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: () => launchUrl(Uri.parse('https://store.steampowered.com/login')),
            icon: const Icon(Icons.open_in_browser),
            label: const Text('外部浏览器打开'),
          ),
        ]),
      );
    };

    return Scaffold(
      appBar: AppBar(
        title: const Text('Steam 登录'),
        actions: [
          PopupMenuButton<String>(
            onSelected: (v) {
              if (v == 'refresh') _controller?.reload();
              else if (v == 'browser') launchUrl(Uri.parse('https://store.steampowered.com/login'));
              else if (v == 'manual') _manualCookie();
            },
            itemBuilder: (_) => const [
              PopupMenuItem(value: 'refresh', child: Row(children: [Icon(Icons.refresh, size: 18), SizedBox(width: 10), Text('刷新页面')])),
              PopupMenuItem(value: 'browser', child: Row(children: [Icon(Icons.open_in_browser, size: 18), SizedBox(width: 10), Text('浏览器打开')])),
              PopupMenuItem(value: 'manual', child: Row(children: [Icon(Icons.edit_note, size: 18), SizedBox(width: 10), Text('手动输入 Cookie')])),
            ],
          ),
        ],
      ),
      body: _initError != null
          ? _buildFallback()
          : (_controller == null
              ? const Center(child: CircularProgressIndicator())
              : Column(children: [
                  Expanded(child: Stack(children: [
                    WebViewWidget(controller: _controller!),
                    if (_loading) const Center(child: CircularProgressIndicator()),
                  ])),
                  SafeArea(
                    top: false,
                    child: Container(
                      padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
                      decoration: const BoxDecoration(
                        color: AppTheme.bgSecondary,
                        border: Border(top: BorderSide(color: AppTheme.bgTertiary, width: 0.5)),
                      ),
                      child: SizedBox(
                        width: double.infinity,
                        height: 48,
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
                ])),
    );
  }

  /// WebView 初始化失败时显示的 fallback 界面
  Widget _buildFallback() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          const Icon(Icons.cloud_off, size: 64, color: AppTheme.textMuted),
          const SizedBox(height: 16),
          const Text('内嵌浏览器启动失败', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
          const SizedBox(height: 8),
          const Text('可能是系统缺少 WebView 组件（Android System WebView / WebView2 / WebKitGTK）',
              style: TextStyle(fontSize: 12, color: AppTheme.textMuted), textAlign: TextAlign.center),
          if (_initError != null) ...[
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(color: Colors.red.withOpacity(0.1), borderRadius: BorderRadius.circular(6)),
              child: Text(_initError!, style: const TextStyle(fontSize: 11, color: Colors.redAccent), maxLines: 3, overflow: TextOverflow.ellipsis),
            ),
          ],
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            height: 48,
            child: ElevatedButton.icon(
              onPressed: () => launchUrl(Uri.parse('https://store.steampowered.com/login')),
              icon: const Icon(Icons.open_in_browser),
              label: const Text('用外部浏览器登录', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.accent,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
            ),
          ),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            height: 48,
            child: OutlinedButton.icon(
              onPressed: _manualCookie,
              icon: const Icon(Icons.edit_note),
              label: const Text('手动输入 Cookie'),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppTheme.textSecondary,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
            ),
          ),
        ]),
      ),
    );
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
