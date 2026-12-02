import 'dart:io';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:file_selector/file_selector.dart';
import 'package:share_plus/share_plus.dart';

import '../services/account_service.dart';
import '../services/steam_service.dart';
import '../services/history_service.dart';
import '../utils/theme.dart';

class DownloadTab extends StatefulWidget {
  final SteamService steamService;
  final HistoryService historyService;
  final AccountService accountService;
  final String appId;
  final String gameName;
  final String workshopId;

  const DownloadTab({
    super.key,
    required this.steamService,
    required this.historyService,
    required this.accountService,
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

  @override
  void initState() {
    super.initState();
    _urlController = TextEditingController();
    _appIdController = TextEditingController(text: widget.appId);
    _workshopIdController = TextEditingController(text: widget.workshopId);
    _initDownloadDir();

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
      final dir = await getDirectoryPath();
      if (dir != null) await _saveDownloadDir(dir);
      return;
    }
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
    if (widget.appId != oldWidget.appId) _appIdController.text = widget.appId;
    if (widget.workshopId != oldWidget.workshopId) _workshopIdController.text = widget.workshopId;
  }

  void _addLog(String msg) {
    setState(() {
      _logs.add(msg);
      if (_logs.length > 80) _logs.removeAt(0);
    });
  }

  /// 导出日志为 txt 文件
  Future<File?> _exportLogs() async {
    if (_logs.isEmpty) return null;
    final buffer = StringBuffer();
    buffer.writeln('WorkshopHaul 日志导出');
    buffer.writeln('时间: ${DateTime.now()}');
    buffer.writeln('AppID: ${_appIdController.text.trim()}');
    buffer.writeln('WorkshopID: ${_workshopIdController.text.trim()}');
    buffer.writeln('下载目录: $_downloadDir');
    buffer.writeln('已登录: ${widget.accountService.isLoggedIn}');
    buffer.writeln('=' * 50);
    for (final log in _logs) {
      buffer.writeln(log);
    }

    final dir = await getTemporaryDirectory();
    final file = File('${dir.path}/workshop_haul_log_${DateTime.now().millisecondsSinceEpoch}.txt');
    await file.writeAsString(buffer.toString());
    return file;
  }

  Future<void> _exportAndSave() async {
    try {
      final file = await _exportLogs();
      if (file == null) {
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('暂无日志可导出')));
        return;
      }
      // 桌面端用 file_selector 让用户选保存位置
      if (!Platform.isAndroid) {
        final location = await getSaveLocation(suggestedName: 'workshop_haul_log.txt');
        if (location != null) {
          await file.copy(location.path);
          if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('已导出到: ${location.path}')));
        }
      } else {
        // Android 直接分享
        await Share.shareXFiles([XFile(file.path)], subject: 'WorkshopHaul 日志');
      }
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('导出失败: $e')));
    }
  }

  Future<void> _shareLogs() async {
    try {
      final file = await _exportLogs();
      if (file == null) {
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('暂无日志可分享')));
        return;
      }
      await Share.shareXFiles([XFile(file.path)], subject: 'WorkshopHaul 日志');
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('分享失败: $e')));
    }
  }

  Future<void> _startDownload() async {
    if (_workshopIdController.text.trim().isEmpty &&
        _urlController.text.trim().isNotEmpty) {
      final r = SteamService.parseWorkshopUrl(_urlController.text.trim());
      if (r != null) {
        setState(() {
          if (r['app_id']!.isNotEmpty) _appIdController.text = r['app_id']!;
          _workshopIdController.text = r['workshop_id']!;
        });
      }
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
    final cookie = widget.accountService.cookie;
    if (cookie.isNotEmpty) _addLog('🔐 已带 Steam Cookie 请求');

    try {
      // 统一：带 Cookie 请求物品详情 + file_url
      final item = await widget.steamService.getWorkshopItemDetails(
        workshopId,
        headers: widget.accountService.authHeaders(),
      );
      if (item == null) throw Exception('无法获取物品信息');

      final realAppId = appId.isEmpty ? item.appId : appId;
      if (appId.isEmpty && item.appId.isNotEmpty) {
        _appIdController.text = item.appId;
      }

      _addLog('📦 物品: ${item.title}');
      _addLog('📊 大小: ${SteamService.formatSize(item.fileSize)}');

      setState(() => _statusText = '准备下载...');
      if (_downloadDir.isEmpty) await _initDownloadDir();

      final rawFolder = widget.gameName.isNotEmpty ? widget.gameName : realAppId;
      final folder = rawFolder.replaceAll(RegExp(r'[\\/:*?"<>|]'), '_').trim();
      final gameDir = Directory('$_downloadDir/${folder.isEmpty ? 'Unknown' : folder}');
      final safeTitle = item.title.replaceAll(RegExp(r'[\\/:*?"<>|]'), '_').trim();

      if (item.fileUrl == null || item.fileUrl!.isEmpty) {
        if (!widget.accountService.isLoggedIn) {
          _addLog('❌ 该物品需要登录才能下载');
          _addLog('👉 请到"我"页面登录 Steam 后重试');
          throw Exception('需要登录');
        }
        // Cookie 也拿不到 file_url
        _addLog('❌ Steam 未返回公开下载链接');
        _addLog('👉 该物品可能需要订阅后才能下载，请尝试先在 Steam 客户端订阅');
        throw Exception('无公开下载链接');
      }

      _addLog('🔗 获取到下载链接');
      setState(() => _statusText = '下载中...');
      await gameDir.create(recursive: true);

      final urlPath = Uri.parse(item.fileUrl!).path;
      final extMatch = RegExp(r'\.[A-Za-z0-9]{1,5}$').firstMatch(urlPath);
      final ext = extMatch?.group(0) ?? '';
      final file = File('${gameDir.path}/${workshopId}_$safeTitle$ext');

      final client = http.Client();
      try {
        final request = http.Request('GET', Uri.parse(item.fileUrl!));
        request.headers.addAll(widget.accountService.authHeaders());
        final response = await client.send(request);
        if (response.statusCode != 200) {
          _addLog('❌ HTTP ${response.statusCode}');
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
                  _statusText =
                      '下载中 $percent% (${SteamService.formatSize(received)}/${SteamService.formatSize(total)})';
                });
              }
            }
          }
          await sink.flush();
        } finally {
          await sink.close();
        }
        _addLog('💾 已保存: ${file.path}');

        await widget.historyService.add(HistoryItem(
          appId: realAppId,
          workshopId: workshopId,
          itemName: item.title,
          gameName: widget.gameName,
          previewUrl: item.previewUrl,
          fileSize: item.fileSize,
          downloadedAt: DateTime.now().millisecondsSinceEpoch,
          localPath: file.path,
        ));

        _addLog('✅ 下载完成!');
        setState(() {
          _progress = 1;
          _statusText = '下载完成!';
        });
      } finally {
        client.close();
      }
    } catch (e) {
      _addLog('❌ ${e.toString()}');
      setState(() => _statusText = '下载失败');
    } finally {
      if (mounted) setState(() => _downloading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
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
                    onPressed: () {
                      final input = _urlController.text.trim();
                      final r = SteamService.parseWorkshopUrl(input);
                      if (r == null) return;
                      setState(() {
                        if (r['app_id']!.isNotEmpty) _appIdController.text = r['app_id']!;
                        _workshopIdController.text = r['workshop_id']!;
                      });
                      _addLog('✅ 解析成功');
                    },
                    icon: const Icon(Icons.arrow_forward),
                    label: const Text('解析 URL'),
                  ),
                ],
              ),
            ),
          ),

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
                  const SizedBox(height: 10),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      TextButton.icon(
                        onPressed: _logs.isEmpty ? null : _exportAndSave,
                        icon: const Icon(Icons.download_outlined, size: 16),
                        label: const Text('导出日志', style: TextStyle(fontSize: 12)),
                      ),
                      const SizedBox(width: 8),
                      TextButton.icon(
                        onPressed: _logs.isEmpty ? null : _shareLogs,
                        icon: const Icon(Icons.share_outlined, size: 16),
                        label: const Text('分享', style: TextStyle(fontSize: 12)),
                      ),
                    ],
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
    super.dispose();
  }
}
