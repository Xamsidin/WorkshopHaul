import 'dart:convert';
import 'package:http/http.dart' as http;

/// Steam 游戏信息
class GameInfo {
  final String appId;
  final String name;
  final String? iconUrl;
  final bool isFree;

  GameInfo({
    required this.appId,
    required this.name,
    this.iconUrl,
    this.isFree = false,
  });

  factory GameInfo.fromStoreSearch(Map<String, dynamic> json) {
    return GameInfo(
      appId: json['id'].toString(),
      name: json['name'] ?? '',
      iconUrl: json['tiny_image'],
      isFree: json['price'] == null,
    );
  }
}

/// 创意工坊物品信息
class WorkshopItem {
  final String workshopId;
  final String appId;
  final String title;
  final String? description;
  final String? fileUrl;
  final String? previewUrl;
  final int fileSize;
  final int timeCreated;
  final int timeUpdated;
  final int subscriptions;

  WorkshopItem({
    required this.workshopId,
    required this.appId,
    required this.title,
    this.description,
    this.fileUrl,
    this.previewUrl,
    this.fileSize = 0,
    this.timeCreated = 0,
    this.timeUpdated = 0,
    this.subscriptions = 0,
  });

  factory WorkshopItem.fromDetails(Map<String, dynamic> json) {
    return WorkshopItem(
      workshopId: json['publishedfileid'] ?? '',
      appId: json['creator_app_id']?.toString() ?? '',
      title: json['title'] ?? 'Unknown',
      description: json['description'],
      fileUrl: json['file_url'],
      previewUrl: json['preview_url'],
      fileSize: int.tryParse(json['file_size']?.toString() ?? '0') ?? 0,
      timeCreated: json['time_created'] ?? 0,
      timeUpdated: json['time_updated'] ?? 0,
      subscriptions: json['subscriptions'] ?? 0,
    );
  }
}

/// Steam API 服务
class SteamService {
  static const String _storeSearchUrl =
      'https://store.steampowered.com/api/storesearch/';
  static const String _workshopDetailsUrl =
      'https://api.steampowered.com/ISteamRemoteStorage/GetPublishedFileDetails/v1/';

  /// 搜索游戏
  Future<List<GameInfo>> searchGames(String query, {int maxResults = 20}) async {
    if (query.trim().isEmpty) return [];

    try {
      final uri = Uri.parse(_storeSearchUrl).replace(queryParameters: {
        'term': query,
        'l': 'english',
        'cc': 'US',
      });

      final response = await http.get(uri).timeout(
        const Duration(seconds: 15),
        onTimeout: () => throw Exception('请求超时'),
      );

      if (response.statusCode != 200) {
        throw Exception('HTTP ${response.statusCode}');
      }

      final data = json.decode(response.body);
      final items = data['items'] as List? ?? [];

      return items
          .take(maxResults)
          .map((item) => GameInfo.fromStoreSearch(item))
          .toList();
    } catch (e) {
      throw Exception('搜索失败: $e');
    }
  }

  /// 获取创意工坊物品详情（可带 Cookie 提高 file_url 命中率）
  Future<WorkshopItem?> getWorkshopItemDetails(
    String workshopId, {
    Map<String, String>? headers,
  }) async {
    try {
      final response = await http.post(
        Uri.parse(_workshopDetailsUrl),
        headers: headers,
        body: {
          'itemcount': '1',
          'publishedfileids[0]': workshopId,
        },
      ).timeout(
        const Duration(seconds: 15),
        onTimeout: () => throw Exception('请求超时'),
      );

      if (response.statusCode != 200) {
        throw Exception('HTTP ${response.statusCode}');
      }

      final data = json.decode(response.body);
      final details = data['response']?['publishedfiledetails'] as List?;

      if (details == null || details.isEmpty) return null;

      return WorkshopItem.fromDetails(details[0]);
    } catch (e) {
      throw Exception('获取物品详情失败: $e');
    }
  }

  /// 解析创意工坊 URL
  static Map<String, String>? parseWorkshopUrl(String input) {
    input = input.trim();
    if (input.isEmpty) return null;

    String? appId;
    String? workshopId;

    // 格式1: ?id=XXX
    final idMatch = RegExp(r'[?&]id=(\d+)').firstMatch(input);
    if (idMatch != null) workshopId = idMatch.group(1);

    // 格式2: /app/APPID/
    final appMatch = RegExp(r'/app/(\d+)').firstMatch(input);
    if (appMatch != null) appId = appMatch.group(1);

    // 格式3: 纯数字 (WorkshopID)
    if (workshopId == null && RegExp(r'^\d+$').hasMatch(input)) {
      workshopId = input;
    }

    // 格式4: AppID,WorkshopID
    final pairMatch = RegExp(r'^(\d+)[,\s]+(\d+)$').firstMatch(input);
    if (pairMatch != null) {
      appId = pairMatch.group(1);
      workshopId = pairMatch.group(2);
    }

    if (workshopId == null) return null;

    return {
      'app_id': appId ?? '',
      'workshop_id': workshopId,
    };
  }

  /// 格式化文件大小
  static String formatSize(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    if (bytes < 1024 * 1024 * 1024) {
      return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
    }
    return '${(bytes / (1024 * 1024 * 1024)).toStringAsFixed(2)} GB';
  }

  /// 格式化时间戳
  static String formatTime(int timestamp) {
    if (timestamp == 0) return '—';
    final date = DateTime.fromMillisecondsSinceEpoch(timestamp * 1000);
    return '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
  }
}
