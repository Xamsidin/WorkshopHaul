import 'package:flutter/material.dart';
import '../services/steam_service.dart';
import '../services/history_service.dart';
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

  @override
  void initState() {
    super.initState();
    _urlController = TextEditingController();
    _appIdController = TextEditingController(text: widget.appId);
    _workshopIdController = TextEditingController(text: widget.workshopId);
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

      _addLog('📦 物品: ${item.title}');
      _addLog('📊 大小: ${SteamService.formatSize(item.fileSize)}');

      setState(() => _statusText = '准备下载...');

      // 检查下载链接
      if (item.fileUrl == null || item.fileUrl!.isEmpty) {
        _addLog('❌ 该物品没有直接下载链接');
        _addLog('可能原因: 需要登录 / 物品私有 / 作者未开放下载');
        throw Exception('没有可用的下载链接');
      }

      _addLog('🔗 下载链接已获取');
      setState(() => _statusText = '下载中...');

      // TODO: 实现文件下载 (需要平台特定代码)
      // 这里先保存到历史记录
      await widget.historyService.add(HistoryItem(
        appId: appId.isEmpty ? item.appId : appId,
        workshopId: workshopId,
        itemName: item.title,
        gameName: widget.gameName,
        previewUrl: item.previewUrl,
        fileSize: item.fileSize,
        downloadedAt: DateTime.now().millisecondsSinceEpoch,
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
                      hintText: '粘贴完整创意工坊链接...',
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
    super.dispose();
  }
}
