import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../services/history_service.dart';
import '../utils/theme.dart';

class HistoryTab extends StatefulWidget {
  final HistoryService historyService;
  final Function(String appId, String workshopId) onRedownload;

  const HistoryTab({
    super.key,
    required this.historyService,
    required this.onRedownload,
  });

  @override
  State<HistoryTab> createState() => _HistoryTabState();
}

class _HistoryTabState extends State<HistoryTab> {
  List<HistoryItem> _items = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadHistory();
  }

  Future<void> _loadHistory() async {
    setState(() => _loading = true);
    final items = await widget.historyService.getAll();
    setState(() {
      _items = items;
      _loading = false;
    });
  }

  Future<void> _removeItem(String workshopId) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('确认删除'),
        content: const Text('确定删除这条记录？'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('取消')),
          TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('删除')),
        ],
      ),
    );

    if (confirm == true) {
      await widget.historyService.remove(workshopId);
      _loadHistory();
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_items.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.inbox, size: 64, color: AppTheme.textMuted),
            const SizedBox(height: 16),
            const Text('还没有下载记录 📭', style: TextStyle(color: AppTheme.textMuted)),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: _loadHistory,
              icon: const Icon(Icons.refresh),
              label: const Text('刷新'),
            ),
          ],
        ),
      );
    }

    // 按游戏分组
    final groups = <String, List<HistoryItem>>{};
    for (final item in _items) {
      final key = item.appId.isEmpty ? 'unknown' : item.appId;
      groups.putIfAbsent(key, () => []).add(item);
    }

    return Column(
      children: [
        // 顶部统计栏
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          color: AppTheme.bgSecondary,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '${groups.length} 个游戏 · ${_items.length} 个物品',
                style: const TextStyle(fontSize: 13, color: AppTheme.textSecondary),
              ),
              TextButton.icon(
                onPressed: _loadHistory,
                icon: const Icon(Icons.refresh, size: 18),
                label: const Text('刷新'),
              ),
            ],
          ),
        ),

        // 历史列表
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: groups.length,
            itemBuilder: (context, index) {
              final appId = groups.keys.elementAt(index);
              final items = groups[appId]!;
              final gameName = items.first.gameName.isEmpty
                  ? 'AppID: $appId'
                  : items.first.gameName;

              return Card(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // 游戏标题
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: const BoxDecoration(
                        color: AppTheme.bgTertiary,
                        borderRadius: BorderRadius.vertical(top: Radius.circular(12)),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.videogame_asset, size: 20, color: AppTheme.accentLight),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              gameName,
                              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
                            ),
                          ),
                          Text(
                            '${items.length} 个物品',
                            style: const TextStyle(fontSize: 12, color: AppTheme.textMuted),
                          ),
                        ],
                      ),
                    ),

                    // 物品列表
                    ...items.map((item) => _buildItemRow(item)),
                  ],
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildItemRow(HistoryItem item) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: AppTheme.bgTertiary, width: 0.5)),
      ),
      child: Row(
        children: [
          // 预览图
          if (item.previewUrl != null)
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: CachedNetworkImage(
                imageUrl: item.previewUrl!,
                width: 60,
                height: 60,
                fit: BoxFit.cover,
                placeholder: (_, __) => Container(width: 60, height: 60, color: AppTheme.bgInput),
                errorWidget: (_, __, ___) => Container(
                  width: 60,
                  height: 60,
                  color: AppTheme.bgInput,
                  child: const Icon(Icons.image_not_supported, size: 20),
                ),
              ),
            )
          else
            Container(
              width: 60,
              height: 60,
              decoration: BoxDecoration(
                color: AppTheme.bgInput,
                borderRadius: BorderRadius.circular(4),
              ),
              child: const Icon(Icons.inventory_2, size: 24),
            ),
          const SizedBox(width: 12),

          // 物品信息
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.itemName,
                  style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                Text(
                  '${item.formattedTime} · ${item.formattedSize}',
                  style: const TextStyle(fontSize: 12, color: AppTheme.textMuted),
                ),
              ],
            ),
          ),

          // 操作按钮
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                icon: const Icon(Icons.download, size: 20),
                onPressed: () => widget.onRedownload(item.appId, item.workshopId),
                tooltip: '重新下载',
                color: AppTheme.accentLight,
              ),
              IconButton(
                icon: const Icon(Icons.delete_outline, size: 20),
                onPressed: () => _removeItem(item.workshopId),
                tooltip: '删除记录',
                color: AppTheme.error,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
