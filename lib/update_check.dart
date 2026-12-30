import 'dart:async';
import 'dart:convert';
import 'dart:io';

/// 当前应用版本（显示在「检查更新」对话框里，与 pubspec.yaml 的 version 保持一致）。
const kAppVersion = '2.3.0';
const kGithubUrl = 'https://github.com/GiuseppeLR/TuneBox';
const kReleasesUrl = 'https://github.com/GiuseppeLR/TuneBox/releases';
const _kLatestApi = 'https://api.github.com/repos/GiuseppeLR/TuneBox/releases/latest';

class UpdateAsset {
  final String name;
  final String url;
  final String digest;
  final int size;

  const UpdateAsset({required this.name, required this.url, this.digest = '', this.size = 0});
}

class UpdateResult {
  final bool ok;
  final bool hasNew;
  final String message;
  final String? latest;
  final String? url;
  final String releaseName;
  final String body;
  final String publishedAt;
  final List<UpdateAsset> assets;

  const UpdateResult({
    required this.ok,
    this.hasNew = false,
    required this.message,
    this.latest,
    this.url,
    this.releaseName = '',
    this.body = '',
    this.publishedAt = '',
    this.assets = const [],
  });
}

/// 从 release 的附件中挑出适合当前平台的更新包（Windows x64 zip）。
UpdateAsset? pickWindowsAsset(List<UpdateAsset> assets) {
  final zips = assets.where((a) {
    final n = a.name.toLowerCase();
    return n.endsWith('.zip') && (n.contains('windows') || n.contains('win'));
  }).toList();
  if (zips.isEmpty) return null;
  for (final a in zips) {
    final n = a.name.toLowerCase();
    if (n.contains('x64') || n.contains('amd64')) return a;
  }
  return zips.first;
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

/// 访问 GitHub API 读取最新 Release（含说明/附件信息）并和当前版本比较。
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
    final releaseName = (j['name'] ?? '').toString();
    final relBody = (j['body'] ?? '').toString();
    final publishedAt = (j['published_at'] ?? '').toString();
    final assets = <UpdateAsset>[];
    if (j['assets'] is List) {
      for (final a in (j['assets'] as List)) {
        if (a is! Map) continue;
        final an = (a['name'] ?? '').toString();
        final au = (a['browser_download_url'] ?? '').toString();
        if (an.isEmpty || au.isEmpty) continue;
        var sz = 0;
        final sv = a['size'];
        if (sv is num) sz = sv.toInt();
        final dg = (a['digest'] ?? '').toString();
        assets.add(UpdateAsset(name: an, url: au, digest: dg, size: sz));
      }
    }
    if (latest.isEmpty) {
      return UpdateResult(ok: true, message: '最新 Release 没有版本号。', url: url, releaseName: releaseName, body: relBody, publishedAt: publishedAt, assets: assets);
    }
    final c = compareVersions(latest, kAppVersion);
    if (c > 0) {
      return UpdateResult(
        ok: true,
        hasNew: true,
        latest: latest,
        url: url,
        releaseName: releaseName,
        body: relBody,
        publishedAt: publishedAt,
        assets: assets,
        message: '发现新版本 v$latest（当前 v$kAppVersion）。',
      );
    }
    return UpdateResult(
      ok: true,
      latest: latest,
      url: url,
      releaseName: releaseName,
      body: relBody,
      publishedAt: publishedAt,
      assets: assets,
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
