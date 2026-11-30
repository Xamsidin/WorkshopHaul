import 'dart:io';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:file_selector/file_selector.dart';
import '../services/steam_service.dart';
import '../services/history_service.dart';
import '../services/steamcmd_service.dart';
import '../utils/theme.dart';

class DownloadTab extends StatefulWidget {
  final SteamService steamService;
  final HistoryService historyService;
  final String appId;
  final String gameName;
  final String workshopId;

  const DownloadTab({
    super.key,
    required this.steamService,
    required this.historyService,
    required this.appId,
    required this.gameName,
    required this.workshopId,
  });

  @override
  State<DownloadTab> createState() => _DownloadTabState();
}

class _DownloadTabState extends State<DownloadTab> {
  late TextEditingController _urlController;
  late TextEditingController _appIdController;
  late TextEditingController _workshopIdController;

  bool _downloading = false;
  double _progress = 0;
  String _statusText = '';
  final List<String> _logs = [];
  String _downloadDir = '';

  // Steam 登录状态（仅桌面端）
  final _steamUserController = TextEditingController();
  final _steamPassController = TextEditingController();
  String _loggedInUser = '';
  bool _loggingIn = false;

  static bool get _isDesktop => Platform.isLinux || Platform.isWindows;

  @override
  void initState() {
    super.initState();
    _urlController = TextEditingController();
    _appIdController = TextEditingController(text: widget.appId);
    _workshopIdController = TextEditingController(text: widget.workshopId);
    _initDownloadDir();
    _initSteamAccount();

    // 粘贴 URL 自动解析，无需点按钮
    _urlController.addListener(() {
      final text = _urlController.text.trim();
      if (text.isEmpty) return;
      final result = SteamService.parseWorkshopUrl(text);
      if (result != null &&
          result['workshop_id']!.isNotEmpty &&
          result['workshop_id'] != _workshopIdController.text) {
        setState(() {
          if (result['app_id']!.isNotEmpty) {
            _appIdController.text = result['app_id']!;
          }
          _workshopIdController.text = result['workshop_id']!;
        });
        _addLog('✅ 已自动解析: WorkshopID=${result['workshop_id']}');
      }
    });
  }

  Future<void> _initSteamAccount() async {
    if (!_isDesktop) return;
    final prefs = await SharedPreferences.getInstance();
    _steamUserController.text = prefs.getString('steam_username') ?? '';
    _steamPassController.text = prefs.getString('steam_password') ?? '';
    if (mounted) setState(() {});
  }

  /// 弹出 Steam Guard 验证码输入框
  Future<String> _askGuardCode() async {
    final controller = TextEditingController();
    final code = await showDialog<String>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        title: const Text('Steam Guard 验证'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('请输入邮箱或手机令牌收到的验证码',
                style: TextStyle(fontSize: 13, color: AppTheme.textSecondary)),
            const SizedBox(height: 12),
            TextField(
              controller: controller,
              autofocus: true,
              textCapitalization: TextCapitalization.characters,
              decoration: const InputDecoration(hintText: '验证码'),
            ),
          ],
        ),
        actions: [
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, controller.text.trim()),
            child: const Text('确定'),
          ),
        ],
      ),
    );
    return code ?? '';
  }

  Future<void> _steamLogin() async {
    final user = _steamUserController.text.trim();
    final pass = _steamPassController.text;
    if (user.isEmpty || pass.isEmpty) {
      _addLog('❌ 请填写 Steam 用户名和密码');
      return;
    }
    setState(() => _loggingIn = true);
    _addLog('🔐 正在登录 Steam...');
    try {
      final ok = await SteamCmdService.login(
        user,
        pass,
        onLog: _addLog,
        onGuard: _askGuardCode,
      );
      if (ok) {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('steam_username', user);
        await prefs.setString('steam_password', pass);
        setState(() => _loggedInUser = user);
        _addLog('✅ 登录成功，凭据已缓存（仅本机）');
      } else {
        _addLog('❌ 登录失败，请检查用户名/密码/验证码');
      }
    } catch (e) {
      _addLog('❌ $e');
    } finally {
      if (mounted) setState(() => _loggingIn = false);
    }
  }

  Future<void> _steamLogout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('steam_username');
    await prefs.remove('steam_password');
    _steamUserController.clear();
    _steamPassController.clear();
    setState(() => _loggedInUser = '');
    _addLog('已注销并清除本机凭据');
  }

  Future<String> _defaultDownloadDir() async {
    if (Platform.isAndroid) {
      final dir = await getExternalStorageDirectory();
      if (dir != null) return '${dir.path}/WorkshopHaul';
    } else {
      final dir = await getDownloadsDirectory();
      if (dir != null) return '${dir.path}/WorkshopHaul';
    }
    final dir = await getApplicationDocumentsDirectory();
    return '${dir.path}/WorkshopHaul';
  }

  Future<void> _initDownloadDir() async {
    final prefs = await SharedPreferences.getInstance();
    var dir = prefs.getString('download_dir') ?? '';
    if (dir.isEmpty) dir = await _defaultDownloadDir();
    if (mounted) setState(() => _downloadDir = dir);
  }

  Future<void> _saveDownloadDir(String dir) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('download_dir', dir);
    if (mounted) setState(() => _downloadDir = dir);
    _addLog('📂 下载目录: $dir');
  }

  Future<void> _pickDownloadDir() async {
    if (!Platform.isAndroid) {
      // Windows / Linux: 系统目录选择器
      final dir = await getDirectoryPath();
      if (dir != null) await _saveDownloadDir(dir);
      return;
    }

    // Android: 预设目录 + 手动输入
    final presets = <MapEntry<String, String>>[];
    final ext = await getExternalStorageDirectory();
    if (ext != null) {
      presets.add(MapEntry('应用外部存储（推荐）', '${ext.path}/WorkshopHaul'));
    }
    final docs = await getApplicationDocumentsDirectory();
    presets.add(MapEntry('应用文档目录', '${docs.path}/WorkshopHaul'));

    if (!mounted) return;
    final choice = await showDialog<String>(
      context: context,
      builder: (ctx) => SimpleDialog(
        title: const Text('选择下载目录'),
        children: [
          ...presets.map((p) => SimpleDialogOption(
                onPressed: () => Navigator.pop(ctx, p.value),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(p.key, style: const TextStyle(fontSize: 15)),
                    Text(p.value,
                        style: const TextStyle(fontSize: 11, color: AppTheme.textMuted),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis),
                  ],
                ),
              )),
          SimpleDialogOption(
            onPressed: () => Navigator.pop(ctx, '__manual__'),
            child: const Row(
              children: [
                Icon(Icons.edit, size: 18, color: AppTheme.accentLight),
                SizedBox(width: 8),
                Text('手动输入路径', style: TextStyle(color: AppTheme.accentLight)),
              ],
            ),
          ),
        ],
      ),
    );

    if (choice == null) return;
    if (choice == '__manual__') {
      if (!mounted) return;
      final controller = TextEditingController(text: _downloadDir);
      final input = await showDialog<String>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('输入下载目录'),
          content: TextField(
            controller: controller,
            decoration: const InputDecoration(hintText: '/storage/emulated/0/...'),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('取消')),
            ElevatedButton(
                onPressed: () => Navigator.pop(ctx, controller.text.trim()),
                child: const Text('确定')),
          ],
        ),
      );
      if (input != null && input.isNotEmpty) await _saveDownloadDir(input);
    } else {
      await _saveDownloadDir(choice);
    }
  }

  @override
  void didUpdateWidget(DownloadTab oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.appId != oldWidget.appId) {
      _appIdController.text = widget.appId;
    }
    if (widget.workshopId != oldWidget.workshopId) {
      _workshopIdController.text = widget.workshopId;
    }
  }

  void _addLog(String msg) {
    setState(() {
      _logs.add(msg);
      if (_logs.length > 50) _logs.removeAt(0);
    });
  }

  void _parseUrl() {
    final input = _urlController.text.trim();
    if (input.isEmpty) return;

    final result = SteamService.parseWorkshopUrl(input);
    if (result == null) {
      _addLog('❌ 无法解析 URL');
      return;
    }

    setState(() {
      _appIdController.text = result['app_id'] ?? '';
      _workshopIdController.text = result['workshop_id'] ?? '';
    });
    _addLog('✅ 解析成功: AppID=${result['app_id']}, WorkshopID=${result['workshop_id']}');
  }

  Future<void> _startDownload() async {
    // 如果直接粘贴了 URL 没点解析，这里兜底自动解析
    if (_workshopIdController.text.trim().isEmpty &&
        _urlController.text.trim().isNotEmpty) {
      _parseUrl();
    }

    final appId = _appIdController.text.trim();
    final workshopId = _workshopIdController.text.trim();

    if (workshopId.isEmpty) {
      _addLog('❌ 请填写 WorkshopID');
      return;
    }

    setState(() {
      _downloading = true;
      _progress = 0;
      _statusText = '获取物品信息...';
      _logs.clear();
    });

    _addLog('🚀 开始下载 WorkshopID=$workshopId');

    try {
      // 获取物品详情
      final item = await widget.steamService.getWorkshopItemDetails(workshopId);
      if (item == null) throw Exception('无法获取物品信息');

      // AppID 自动回填（链接里只有 WorkshopID 时）
      final realAppId = appId.isEmpty ? item.appId : appId;
      if (appId.isEmpty && item.appId.isNotEmpty) {
        _appIdController.text = item.appId;
      }

      _addLog('📦 物品: ${item.title}');
      _addLog('📊 大小: ${SteamService.formatSize(item.fileSize)}');

      setState(() => _statusText = '准备下载...');

      // 文件保存位置（两种下载方式共用）
      if (_downloadDir.isEmpty) await _initDownloadDir();
      final rawFolder = widget.gameName.isNotEmpty ? widget.gameName : realAppId;
      final folder = rawFolder.replaceAll(RegExp(r'[\\/:*?"<>|]'), '_').trim();
      final gameDir = Directory('$_downloadDir/${folder.isEmpty ? 'Unknown' : folder}');
      final safeTitle = item.title.replaceAll(RegExp(r'[\\/:*?"<>|]'), '_').trim();
      String savedPath;

      // 无公开下载链接 → 走 SteamCMD（支持登录）
      if (item.fileUrl == null || item.fileUrl!.isEmpty) {
        if (!_isDesktop) {
          _addLog('❌ 该物品需要 Steam 账号登录才能下载');
          _addLog('Android 暂不支持登录下载，请使用 Windows/Linux 版');
          throw Exception('需要登录下载');
        }
        if (realAppId.isEmpty) throw Exception('无法确定 AppID，请搜索游戏填入');

        final prefs = await SharedPreferences.getInstance();
        final user = prefs.getString('steam_username');
        final pass = prefs.getString('steam_password');
        _addLog(user != null && user.isNotEmpty
            ? '🔐 无公开链接，使用 Steam 账号 ($user) 下载...'
            : '🔐 无公开链接，尝试 SteamCMD 匿名下载（失败请先登录）...');

        final itemDir = await SteamCmdService.downloadItem(
          appId: realAppId,
          workshopId: workshopId,
          username: user?.isNotEmpty == true ? user : null,
          password: pass,
          onLog: _addLog,
          onGuard: _askGuardCode,
        );
        if (itemDir == null) {
          _addLog('❌ SteamCMD 下载失败，若未登录请先在下方登录 Steam');
          throw Exception('SteamCMD 下载失败');
        }

        final targetDir = Directory('${gameDir.path}/${workshopId}_$safeTitle');
        setState(() => _statusText = '移动文件...');
        await SteamCmdService.copyDirectory(itemDir, targetDir);
        savedPath = targetDir.path;
        _addLog('💾 已保存: $savedPath');
        setState(() => _progress = 1.0);
      } else {
        _addLog('🔗 下载链接已获取');
        setState(() => _statusText = '下载中...');

        await gameDir.create(recursive: true);

        // 文件名：WorkshopID_标题.扩展名
        final urlPath = Uri.parse(item.fileUrl!).path;
        final extMatch = RegExp(r'\.[A-Za-z0-9]{1,5}$').firstMatch(urlPath);
        final ext = extMatch?.group(0) ?? '';
        final file = File('${gameDir.path}/${workshopId}_$safeTitle$ext');

        // 流式下载写入文件
        final client = http.Client();
        try {
          final response = await client.send(http.Request('GET', Uri.parse(item.fileUrl!)));
          if (response.statusCode != 200) {
            throw Exception('下载失败: HTTP ${response.statusCode}');
          }
          final total = response.contentLength ?? item.fileSize;
          var received = 0;
          var lastPercent = -1;
          final sink = file.openWrite();
          try {
            await for (final chunk in response.stream) {
              sink.add(chunk);
              received += chunk.length;
              if (total > 0) {
                final percent = (received * 100 ~/ total);
                if (percent != lastPercent && mounted) {
                  lastPercent = percent;
                  setState(() {
                    _progress = received / total;
                    _statusText = '下载中 $percent% (${SteamService.formatSize(received)}/${SteamService.formatSize(total)})';
                  });
                }
              }
            }
            await sink.flush();
          } finally {
            await sink.close();
          }
          _addLog('💾 已保存: ${file.path}');
          savedPath = file.path;
        } finally {
          client.close();
        }
      }

      // 保存到历史记录
      await widget.historyService.add(HistoryItem(
        appId: realAppId,
        workshopId: workshopId,
        itemName: item.title,
        gameName: widget.gameName,
        previewUrl: item.previewUrl,
        fileSize: item.fileSize,
        downloadedAt: DateTime.now().millisecondsSinceEpoch,
        localPath: savedPath,
      ));

      _addLog('✅ 下载完成!');
      setState(() {
        _progress = 1.0;
        _statusText = '下载完成!';
      });
    } catch (e) {
      _addLog('❌ ${e.toString()}');
      setState(() => _statusText = '下载失败');
    } finally {
      setState(() => _downloading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // URL 解析
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(Icons.link, color: AppTheme.accentLight, size: 20),
                      SizedBox(width: 8),
                      Text('创意工坊 URL', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: AppTheme.accentLight)),
                    ],
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _urlController,
                    decoration: const InputDecoration(
                      hintText: '粘贴创意工坊链接，自动解析...',
                      prefixIcon: Icon(Icons.link),
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextButton.icon(
                    onPressed: _parseUrl,
                    icon: const Icon(Icons.arrow_forward),
                    label: const Text('解析 URL'),
                  ),
                ],
              ),
            ),
          ),

          // 手动输入
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(Icons.edit, color: AppTheme.accentLight, size: 20),
                      SizedBox(width: 8),
                      Text('手动输入', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: AppTheme.accentLight)),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _appIdController,
                          decoration: const InputDecoration(labelText: 'AppID'),
                          keyboardType: TextInputType.number,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: TextField(
                          controller: _workshopIdController,
                          decoration: const InputDecoration(labelText: 'WorkshopID'),
                          keyboardType: TextInputType.number,
                        ),
                      ),
                    ],
                  ),
                  if (widget.gameName.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Text('游戏: ${widget.gameName}', style: const TextStyle(fontSize: 12, color: AppTheme.textMuted)),
                    ),
                ],
              ),
            ),
          ),

          // Steam 登录（仅桌面端，用于需要账号的物品）
          if (_isDesktop)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.account_circle, color: AppTheme.accentLight, size: 20),
                        const SizedBox(width: 8),
                        const Text('Steam 登录（可选）',
                            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: AppTheme.accentLight)),
                        const Spacer(),
                        if (_loggedInUser.isNotEmpty)
                          Text('已登录: $_loggedInUser',
                              style: const TextStyle(fontSize: 12, color: Colors.greenAccent)),
                      ],
                    ),
                    const SizedBox(height: 4),
                    const Text('需要账号的创意工坊物品通过 SteamCMD 下载，凭据仅保存在本机',
                        style: TextStyle(fontSize: 11, color: AppTheme.textMuted)),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _steamUserController,
                            decoration: const InputDecoration(labelText: 'Steam 用户名'),
                            enabled: !_loggingIn,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: TextField(
                            controller: _steamPassController,
                            decoration: const InputDecoration(labelText: '密码'),
                            obscureText: true,
                            enabled: !_loggingIn,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        TextButton.icon(
                          onPressed: _loggingIn ? null : _steamLogin,
                          icon: _loggingIn
                              ? const SizedBox(
                                  width: 16, height: 16,
                                  child: CircularProgressIndicator(strokeWidth: 2))
                              : const Icon(Icons.login),
                          label: Text(_loggingIn ? '登录中...' : '登录'),
                        ),
                        if (_loggedInUser.isNotEmpty ||
                            _steamUserController.text.isNotEmpty)
                          TextButton.icon(
                            onPressed: _loggingIn ? null : _steamLogout,
                            icon: const Icon(Icons.logout),
                            label: const Text('注销'),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ),

          // 下载目录
          Card(
            child: ListTile(
              leading: const Icon(Icons.folder_open, color: AppTheme.accentLight),
              title: const Text('下载目录', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
              subtitle: Text(
                _downloadDir.isEmpty ? '加载中...' : _downloadDir,
                style: const TextStyle(fontSize: 12, color: AppTheme.textMuted),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              trailing: TextButton(
                onPressed: _downloading ? null : _pickDownloadDir,
                child: const Text('更改'),
              ),
            ),
          ),

          // 下载按钮和进度
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  ElevatedButton.icon(
                    onPressed: _downloading ? null : _startDownload,
                    icon: const Icon(Icons.download),
                    label: const Text('开始下载'),
                    style: ElevatedButton.styleFrom(
                      minimumSize: const Size(double.infinity, 48),
                    ),
                  ),
                  if (_downloading || _progress > 0) ...[
                    const SizedBox(height: 16),
                    LinearProgressIndicator(value: _progress),
                    const SizedBox(height: 8),
                    Text(_statusText, style: const TextStyle(fontSize: 13, color: AppTheme.textSecondary)),
                  ],
                ],
              ),
            ),
          ),

          // 日志
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(Icons.list_alt, color: AppTheme.accentLight, size: 20),
                      SizedBox(width: 8),
                      Text('日志', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: AppTheme.accentLight)),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Container(
                    height: 200,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppTheme.bgInput,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: ListView.builder(
                      itemCount: _logs.length,
                      itemBuilder: (context, index) => Padding(
                        padding: const EdgeInsets.only(bottom: 4),
                        child: Text(
                          _logs[index],
                          style: const TextStyle(fontSize: 12, fontFamily: 'monospace', color: AppTheme.textSecondary),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _urlController.dispose();
    _appIdController.dispose();
    _workshopIdController.dispose();
    _steamUserController.dispose();
    _steamPassController.dispose();
    super.dispose();
  }
}
