import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

/// 下载历史记录项
class HistoryItem {
  final String appId;
  final String workshopId;
  final String itemName;
  final String gameName;
  final String? gameIconUrl;
  final String? previewUrl;
  final int fileSize;
  final int downloadedAt;
  final String? localPath;

  HistoryItem({
    required this.appId,
    required this.workshopId,
    required this.itemName,
    required this.gameName,
    this.gameIconUrl,
    this.previewUrl,
    this.fileSize = 0,
    required this.downloadedAt,
    this.localPath,
  });

  Map<String, dynamic> toJson() => {
        'app_id': appId,
        'workshop_id': workshopId,
        'item_name': itemName,
        'game_name': gameName,
        'game_icon_url': gameIconUrl,
        'preview_url': previewUrl,
        'file_size': fileSize,
        'downloaded_at': downloadedAt,
        'local_path': localPath,
      };

  factory HistoryItem.fromJson(Map<String, dynamic> json) => HistoryItem(
        appId: json['app_id'] ?? '',
        workshopId: json['workshop_id'] ?? '',
        itemName: json['item_name'] ?? '',
        gameName: json['game_name'] ?? '',
        gameIconUrl: json['game_icon_url'],
        previewUrl: json['preview_url'],
        fileSize: json['file_size'] ?? 0,
        downloadedAt: json['downloaded_at'] ?? 0,
        localPath: json['local_path'],
      );

  String get formattedTime {
    final date = DateTime.fromMillisecondsSinceEpoch(downloadedAt);
    return '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')} '
        '${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
  }

  String get formattedSize {
    if (fileSize < 1024) return '$fileSize B';
    if (fileSize < 1024 * 1024) return '${(fileSize / 1024).toStringAsFixed(1)} KB';
    if (fileSize < 1024 * 1024 * 1024) {
      return '${(fileSize / (1024 * 1024)).toStringAsFixed(1)} MB';
    }
    return '${(fileSize / (1024 * 1024 * 1024)).toStringAsFixed(2)} GB';
  }
}

/// 历史记录管理
class HistoryService {
  static const String _key = 'download_history';
  static const int _maxItems = 100;

  /// 获取所有历史记录
  Future<List<HistoryItem>> getAll() async {
    final prefs = await SharedPreferences.getInstance();
    final jsonStr = prefs.getString(_key);
    if (jsonStr == null) return [];

    try {
      final List<dynamic> list = json.decode(jsonStr);
      return list.map((item) => HistoryItem.fromJson(item)).toList();
    } catch (e) {
      return [];
    }
  }

  /// 添加历史记录
  Future<void> add(HistoryItem item) async {
    final items = await getAll();

    // 去重 (同 workshopId 更新时间)
    items.removeWhere((i) => i.workshopId == item.workshopId);
    items.insert(0, item);

    // 限制数量
    if (items.length > _maxItems) {
      items.removeRange(_maxItems, items.length);
    }

    await _save(items);
  }

  /// 删除单条记录
  Future<void> remove(String workshopId) async {
    final items = await getAll();
    items.removeWhere((i) => i.workshopId == workshopId);
    await _save(items);
  }

  /// 清空所有记录
  Future<void> clear() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_key);
  }

  /// 按游戏分组
  Future<Map<String, List<HistoryItem>>> groupByGame() async {
    final items = await getAll();
    final Map<String, List<HistoryItem>> groups = {};

    for (final item in items) {
      final key = item.appId.isEmpty ? 'unknown' : item.appId;
      groups.putIfAbsent(key, () => []).add(item);
    }

    return groups;
  }

  Future<void> _save(List<HistoryItem> items) async {
    final prefs = await SharedPreferences.getInstance();
    final jsonStr = json.encode(items.map((i) => i.toJson()).toList());
    await prefs.setString(_key, jsonStr);
  }
}
