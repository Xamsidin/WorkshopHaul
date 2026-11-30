import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:path_provider/path_provider.dart';

/// SteamCMD 服务（仅桌面端）：负责安装、登录、下载需要账号的创意工坊物品
class SteamCmdService {
  static Future<Directory> _baseDir() async {
    final support = await getApplicationSupportDirectory();
    final dir = Directory('${support.path}/steamcmd');
    if (!dir.existsSync()) dir.createSync(recursive: true);
    return dir;
  }

  static Future<File> _executable() async {
    final dir = await _baseDir();
    return File(Platform.isWindows
        ? '${dir.path}/steamcmd.exe'
        : '${dir.path}/steamcmd.sh');
  }

  static Future<bool> isInstalled() async => (await _executable()).existsSync();

  /// 自动下载安装 SteamCMD
  static Future<void> install({required void Function(String) onLog}) async {
    if (await isInstalled()) return;
    final dir = await _baseDir();
    final isWin = Platform.isWindows;
    final url = isWin
        ? 'https://steamcdn-a.akamaihd.net/client/installer/steamcmd.zip'
        : 'https://steamcdn-a.akamaihd.net/client/installer/steamcmd_linux.tar.gz';
    final archive = File('${dir.path}/${isWin ? 'steamcmd.zip' : 'steamcmd.tar.gz'}');

    onLog('📥 下载 SteamCMD...');
    final client = HttpClient();
    try {
      final request = await client.getUrl(Uri.parse(url));
      final response = await request.close();
      if (response.statusCode != 200) {
        throw Exception('SteamCMD 下载失败: HTTP ${response.statusCode}');
      }
      final sink = archive.openWrite();
      await response.pipe(sink);
      await sink.close();
    } finally {
      client.close();
    }

    onLog('📦 解压 SteamCMD...');
    if (isWin) {
      final result = await Process.run('powershell', [
        '-command',
        'Expand-Archive -Path "${archive.path}" -DestinationPath "${dir.path}" -Force'
      ]);
      if (result.exitCode != 0) throw Exception('解压失败: ${result.stderr}');
    } else {
      final result = await Process.run('tar', ['-xzf', archive.path, '-C', dir.path]);
      if (result.exitCode != 0) throw Exception('解压失败: ${result.stderr}');
    }
    await archive.delete();

    if (!await isInstalled()) throw Exception('SteamCMD 安装失败');
    onLog('✅ SteamCMD 安装完成');
  }

  /// 交互式运行 SteamCMD
  /// [onGuard] 需要 Steam Guard 验证码时回调，返回用户输入的验证码
  static Future<bool> _run(
    List<String> args, {
    required void Function(String) onLog,
    Future<String> Function()? onGuard,
    required RegExp successPattern,
  }) async {
    final dir = await _baseDir();
    final exe = await _executable();
    final process = await Process.start(exe.path, args, workingDirectory: dir.path);

    var success = false;
    var guardRequested = false;
    final completer = Completer<bool>();

    void handleLine(String line) {
      onLog(line);
      if (successPattern.hasMatch(line)) success = true;
      if (!guardRequested &&
          onGuard != null &&
          RegExp(r'(Steam Guard|Two-factor|two.factor|Enter.*code)', caseSensitive: false)
              .hasMatch(line)) {
        guardRequested = true;
        onGuard().then((code) {
          process.stdin.writeln(code.trim());
        }).catchError((_) {
          process.stdin.writeln('');
        });
      }
    }

    process.stdout
        .transform(const SystemEncoding().decoder)
        .transform(const LineSplitter())
        .listen(handleLine, onDone: () {});
    process.stderr
        .transform(const SystemEncoding().decoder)
        .transform(const LineSplitter())
        .listen(handleLine, onDone: () {});

    final exitCode = await process.exitCode;
    if (exitCode != 0 && !success) {
      onLog('⚠️ SteamCMD 退出码: $exitCode');
    }
    completer.complete(success);
    return completer.future;
  }

  /// 登录 Steam（成功后会缓存凭据，后续下载免 Guard）
  static Future<bool> login(
    String username,
    String password, {
    required void Function(String) onLog,
    Future<String> Function()? onGuard,
  }) async {
    await install(onLog: onLog);
    return _run(
      ['+login', username, password, '+quit'],
      onLog: onLog,
      onGuard: onGuard,
      successPattern: RegExp(r'Logged in OK', caseSensitive: false),
    );
  }

  /// 通过 SteamCMD 下载创意工坊物品，返回物品所在目录
  static Future<Directory?> downloadItem({
    required String appId,
    required String workshopId,
    String? username,
    String? password,
    required void Function(String) onLog,
    Future<String> Function()? onGuard,
  }) async {
    await install(onLog: onLog);
    final args = <String>[
      '+login',
      username ?? 'anonymous',
      if (username != null && password != null) password,
      '+workshop_download_item',
      appId,
      workshopId,
      '+quit',
    ];
    final ok = await _run(
      args,
      onLog: onLog,
      onGuard: onGuard,
      successPattern: RegExp(r'Success\.\s*Downloaded item', caseSensitive: false),
    );
    if (!ok) return null;

    final dir = await _baseDir();
    final itemDir = Directory('${dir.path}/steamapps/workshop/content/$appId/$workshopId');
    return itemDir.existsSync() ? itemDir : null;
  }

  /// 递归复制目录（跨设备 rename 会失败，用复制）
  static Future<void> copyDirectory(Directory source, Directory target) async {
    if (!target.existsSync()) target.createSync(recursive: true);
    await for (final entity in source.list(recursive: false)) {
      final name = entity.path.split(Platform.pathSeparator).last;
      if (entity is Directory) {
        await copyDirectory(entity, Directory('${target.path}/$name'));
      } else if (entity is File) {
        await entity.copy('${target.path}/$name');
      }
    }
  }
}
