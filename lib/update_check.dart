import 'dart:async';
import 'dart:convert';
import 'dart:io';

/// 当前应用版本（显示在「检查更新」对话框里，与 pubspec.yaml 的 version 保持一致）。
const kAppVersion = '2.2.0';
const kGithubUrl = 'https://github.com/GiuseppeLR/TuneBox';
const kReleasesUrl = 'https://github.com/GiuseppeLR/TuneBox/releases';
const _kLatestApi = 'https://api.github.com/repos/GiuseppeLR/TuneBox/releases/latest';

class UpdateResult {
  final bool ok;
  final bool hasNew;
  final String message;
  final String? latest;
  final String? url;

  const UpdateResult({
    required this.ok,
    this.hasNew = false,
    required this.message,
    this.latest,
    this.url,
  });
}

List<int> _verParts(String v) {
  final out = <int>[];
  for (final seg in v.trim().split('.')) {
    final m = RegExp(r'^\d+').firstMatch(seg.trim());
    if (m == null) break;
    out.add(int.parse(m.group(0)!));
  }
  return out;
}

/// 比较语义化版本号：a > b 返回正数。
int compareVersions(String a, String b) {
  final pa = _verParts(a);
  final pb = _verParts(b);
  final n = pa.length > pb.length ? pa.length : pb.length;
  for (var i = 0; i < n; i++) {
    final x = i < pa.length ? pa[i] : 0;
    final y = i < pb.length ? pb[i] : 0;
    if (x != y) return x.compareTo(y);
  }
  return 0;
}

/// 访问 GitHub API 读取最新 Release 并和当前版本比较。
Future<UpdateResult> checkForUpdates() async {
  final client = HttpClient()..connectionTimeout = const Duration(seconds: 8);
  try {
    final req = await client.getUrl(Uri.parse(_kLatestApi));
    req.headers.set('User-Agent', 'TuneBox/$kAppVersion');
    req.headers.set('Accept', 'application/vnd.github+json');
    final resp = await req.close().timeout(const Duration(seconds: 12));
    final body = await resp.transform(utf8.decoder).join().timeout(const Duration(seconds: 12));

    if (resp.statusCode == 404) {
      return const UpdateResult(
        ok: true,
        message: 'GitHub 仓库暂未发布 Release（或仓库还没有内容）。当前已是最新开发版，可在 GitHub 页面查看。',
        url: kReleasesUrl,
      );
    }
    if (resp.statusCode != 200) {
      return UpdateResult(
        ok: false,
        message: 'GitHub 返回 HTTP ${resp.statusCode}，暂时无法检查更新。',
        url: kReleasesUrl,
      );
    }

    final j = jsonDecode(body);
    if (j is! Map) {
      return const UpdateResult(ok: false, message: 'GitHub 返回的数据格式无法识别。', url: kReleasesUrl);
    }
    final tag = (j['tag_name'] ?? j['name'] ?? '').toString();
    final url = (j['html_url'] ?? kReleasesUrl).toString();
    final latest = tag.replaceAll(RegExp(r'^[vV]'), '').trim();
    if (latest.isEmpty) {
      return UpdateResult(ok: true, message: '最新 Release 没有版本号。', url: url);
    }
    final c = compareVersions(latest, kAppVersion);
    if (c > 0) {
      return UpdateResult(
        ok: true,
        hasNew: true,
        latest: latest,
        url: url,
        message: '发现新版本 v$latest（当前 v$kAppVersion）。点击「打开发布页」即可前往下载。',
      );
    }
    return UpdateResult(
      ok: true,
      latest: latest,
      url: url,
      message: '已是最新版本 v$kAppVersion。',
    );
  } catch (_) {
    return const UpdateResult(
      ok: false,
      message: '检查更新失败：无法连接 GitHub（可能是网络或代理问题）。',
      url: kReleasesUrl,
    );
  } finally {
    client.close(force: true);
  }
}
