import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// 三端统一账户服务：桌面/移动全存 Steam Cookie
class AccountService {
  AccountService._();
  static final _instance = AccountService._();
  factory AccountService() => _instance;

  String _loggedUser = '';
  String _cookie = '';

  bool get isLoggedIn => _loggedUser.isNotEmpty && _cookie.isNotEmpty;
  String get loggedUser => _loggedUser;
  String get cookie => _cookie;

  static const String version = '1.0.0';
  static const String repo = 'https://github.com/Xamsidin/WorkshopHaul';
  static const String checkUpdateUrl =
      'https://api.github.com/repos/Xamsidin/WorkshopHaul/releases/latest';

  Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    _loggedUser = prefs.getString('steam_logged_user') ?? '';
    _cookie = prefs.getString('steam_cookie') ?? '';
  }

  /// 登录成功后保存 Cookie + 用户名
  Future<void> saveLogin({
    required String username,
    required String cookie,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('steam_logged_user', username);
    await prefs.setString('steam_cookie', cookie);
    _loggedUser = username;
    _cookie = cookie;
  }

  Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('steam_logged_user');
    await prefs.remove('steam_cookie');
    _loggedUser = '';
    _cookie = '';
  }

  /// 构建 http headers，自动带 Cookie
  Map<String, String> authHeaders({Map<String, String>? extra}) {
    final headers = <String, String>{
      'User-Agent': 'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Safari/537.36',
      'Accept': 'application/json, text/plain, */*',
    };
    if (_cookie.isNotEmpty) headers['Cookie'] = _cookie;
    if (extra != null) headers.addAll(extra);
    return headers;
  }
}
