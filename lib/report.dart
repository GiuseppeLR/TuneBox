import 'models.dart';

String _h(String? s) {
  if (s == null) return '';
  return s
      .replaceAll('&', '&amp;')
      .replaceAll('<', '&lt;')
      .replaceAll('>', '&gt;')
      .replaceAll('"', '&quot;')
      .replaceAll("'", '&#39;');
}

String _fmt(DateTime t) {
  String two(int v) => v.toString().padLeft(2, '0');
  return '${t.year}-${two(t.month)}-${two(t.day)} ${two(t.hour)}:${two(t.minute)}:${two(t.second)}';
}

const _css = r'''
*{box-sizing:border-box}
body{margin:0;background:#eef1f7;color:#1c2333;font:14px/1.65 'Microsoft YaHei UI','Segoe UI',Arial,sans-serif}
.wrap{max-width:1120px;margin:0 auto;padding:26px 18px 44px}
.hero{display:flex;justify-content:space-between;align-items:flex-end;gap:16px;margin-bottom:16px}
.hero h1{margin:0 0 4px;font-size:24px;letter-spacing:.3px}
.sub{color:#67748a;font-size:12.5px}
.brand{font-weight:800;font-size:20px;color:#3b6fe0;letter-spacing:.5px;border:1px solid #cfdcf8;background:#f3f7ff;border-radius:8px;padding:4px 12px}
.grid{display:grid;grid-template-columns:repeat(auto-fit,minmax(210px,1fr));gap:10px;margin-bottom:16px}
.stat{background:#fff;border:1px solid #dfe5ef;border-radius:10px;padding:11px 13px}
.stat .k{font-size:11.5px;color:#6d7a90;letter-spacing:.4px}
.stat .v{font-size:15px;font-weight:700;margin-top:2px;word-break:break-word}
.stat .s{font-size:12px;color:#6d7a90;margin-top:2px;word-break:break-word}
.card{background:#fff;border:1px solid #dfe5ef;border-radius:12px;margin-bottom:16px;overflow:hidden}
.card h2{margin:0;padding:11px 16px;font-size:14.5px;border-bottom:1px solid #e6ebf3;display:flex;justify-content:space-between;align-items:center;gap:12px}
.card h2 .cnt{font-size:12px;color:#7b879b;font-weight:400;white-space:nowrap}
.card .body{padding:2px 16px 10px}
table{width:100%;border-collapse:collapse}
th,td{padding:7px 10px;border-bottom:1px solid #eef1f6;vertical-align:top;text-align:left}
tr:last-child td,tr:last-child th{border-bottom:0}
th.k{width:118px;color:#6d7a90;font-weight:500;white-space:nowrap}
.tt th{background:#f8fafd;color:#6d7a90;font-weight:600;font-size:12.5px;white-space:nowrap}
.td-num{text-align:right;font-variant-numeric:tabular-nums;white-space:nowrap}
.code{font:12px Consolas,'Courier New',monospace;color:#51607a;word-break:break-all}
a.code{color:#3b6fe0}
.pill{display:inline-block;padding:1px 9px;border-radius:999px;font-size:12px;font-weight:700;white-space:nowrap}
.ok{color:#157a4a;background:#e2f5ea}
.no{color:#946200;background:#fff2d4}
.in{color:#3c5bb5;background:#e9efff}
.bar{height:8px;min-width:110px;background:#eef2f8;border-radius:4px;overflow:hidden}
.bar span{display:block;height:100%;background:linear-gradient(90deg,#6a9bff,#3b6fe0);border-radius:4px}
.toolbar{display:flex;gap:8px;padding:10px 16px 0;align-items:center;flex-wrap:wrap}
.toolbar button{border:1px solid #ccd6e6;background:#fff;color:#36435a;border-radius:7px;padding:4px 12px;font-size:12.5px;cursor:pointer}
.toolbar button.on{background:#3b6fe0;border-color:#3b6fe0;color:#fff}
.toolbar .hint{color:#7b879b;font-size:12px;margin-left:auto}
.muted{color:#7b879b}
footer{color:#7b879b;font-size:12px;line-height:1.9;margin-top:16px}
@media print{body{background:#fff}.wrap{max-width:none;padding:0}.card{break-inside:avoid;border-color:#ccc}.toolbar{display:none}#tools-table tbody tr{display:table-row !important}.bar span{-webkit-print-color-adjust:exact;print-color-adjust:exact}}
''';

const _js = r'''
(function () {
  var btns = document.querySelectorAll('.toolbar button');
  function apply(f) {
    var rows = document.querySelectorAll('#tools-table tbody tr');
    for (var i = 0; i < rows.length; i++) {
      rows[i].style.display = (f === 'all' || rows[i].getAttribute('data-s') === f) ? '' : 'none';
    }
  }
  for (var i = 0; i < btns.length; i++) {
    btns[i].addEventListener('click', function () {
      var f = this.getAttribute('data-f');
      for (var j = 0; j < btns.length; j++) { btns[j].className = (btns[j] === this) ? 'on' : ''; }
      apply(f);
    });
  }
})();
''';

String buildHtmlReport(SystemSnapshot s, List<ToolState> states, List<StartupEntry> startup) {
  final b = StringBuffer();
  final now = _fmt(DateTime.now());

  b.writeln('<!DOCTYPE html>');
  b.writeln('<html lang="zh-CN">');
  b.writeln('<head>');
  b.writeln('<meta charset="utf-8">');
  b.writeln('<meta name="viewport" content="width=device-width, initial-scale=1">');
  b.writeln('<title>TuneBox 系统体检报告 · ${_h(s.computerName)}</title>');
  b.writeln('<style>$_css</style>');
  b.writeln('</head>');
  b.writeln('<body><div class="wrap">');

  b.writeln('<header class="hero"><div>');
  b.writeln('<h1>调机工具箱 · 系统体检报告</h1>');
  b.writeln('<div class="sub">生成时间 ${_h(now)} ｜ 主机 ${_h(s.computerName)} ｜ 只读采集，未修改任何系统设置</div>');
  b.writeln('</div><div class="brand">TuneBox</div></header>');

  void stat(String k, String v, [String sub = '']) {
    b.writeln('<div class="stat"><div class="k">${_h(k)}</div><div class="v">${_h(v)}</div>'
        '${sub.isEmpty ? '' : '<div class="s">${_h(sub)}</div>'}</div>');
  }

  String row(String k, String vHtml) =>
      '<tr><th class="k">${_h(k)}</th><td>$vHtml</td></tr>';

  b.writeln('<div class="grid">');
  stat('操作系统', s.osName, s.osBuild.isNotEmpty ? 'Build ${s.osBuild}' : '');
  stat('处理器', s.cpuName, '${s.cpuCores} · ${s.cpuMaxClock} MHz');
  stat('内存', '可用 ${s.ramAvailGb.toStringAsFixed(1)} GB', '共 ${s.ramTotalGb.toStringAsFixed(1)} GB');
  stat('计时器分辨率', s.timerCurrentMs.isNotEmpty ? '${s.timerCurrentMs} ms' : '未知',
      s.timerFinestMs.isNotEmpty ? '最小可请求 ${s.timerFinestMs} ms' : '');
  stat('电源计划', s.powerPlan, '运行时间 ${formatUptime(s.uptimeSeconds)}');
  b.writeln('</div>');

  // 系统与硬件
  b.writeln('<section class="card"><h2>系统与硬件</h2><div class="body"><table>');
  b.writeln(row('系统', _h('${s.osName}${s.osBuild.isNotEmpty ? '  (Build ${s.osBuild})' : ''}')));
  b.writeln(row('主机名', _h(s.computerName)));
  b.writeln(row('处理器', _h('${s.cpuName}  ${s.cpuCores}  @ ${s.cpuMaxClock} MHz')));
  b.writeln(row('显卡', _h(s.gpuName)));
  if (s.gpuDriver.isNotEmpty) b.writeln(row('显卡驱动', _h(s.gpuDriver)));
  b.writeln(row('主板', _h(s.motherboard)));
  b.writeln(row('BIOS', _h(s.bios)));
  b.writeln(row('机型', _h(s.model)));
  if (s.disks.isNotEmpty) b.writeln(row('硬盘', s.disks.map(_h).join('<br>')));
  b.writeln(row('运行时间', _h(formatUptime(s.uptimeSeconds))));
  b.writeln(row('计时器', _h('当前 ${s.timerCurrentMs.isEmpty ? '未知' : '${s.timerCurrentMs} ms'}'
      '${s.timerFinestMs.isEmpty ? '' : ' · 最小可请求 ${s.timerFinestMs} ms'}')));
  b.writeln('</table></div></section>');

  // 内存占用 Top
  b.writeln('<section class="card"><h2>内存占用 Top ${s.processes.length}</h2><div class="body"><table class="tt">');
  b.writeln('<thead><tr><th style="width:44px">#</th><th>进程</th>'
      '<th style="width:120px" class="td-num">内存 (MB)</th><th style="width:34%">占总内存</th></tr></thead><tbody>');
  final totalMb = s.ramTotalGb * 1024.0;
  for (var i = 0; i < s.processes.length; i++) {
    final p = s.processes[i];
    var pct = totalMb > 0 ? p.mb / totalMb * 100.0 : 0.0;
    if (pct < 0) pct = 0;
    if (pct > 100) pct = 100;
    b.writeln('<tr><td class="td-num">${i + 1}</td><td>${_h(p.name)}</td>'
        '<td class="td-num">${p.mb.toStringAsFixed(1)}</td>'
        '<td><div class="bar"><span style="width:${pct.toStringAsFixed(1)}%"></span></div></td></tr>');
  }
  if (s.processes.isEmpty) b.writeln('<tr><td colspan="4" class="muted">（无数据）</td></tr>');
  b.writeln('</tbody></table></div></section>');

  // 开机启动项
  b.writeln('<section class="card"><h2>开机启动项<span class="cnt">${startup.length} 项</span></h2>'
      '<div class="body"><table class="tt">');
  b.writeln('<thead><tr><th>名称</th><th style="width:170px">来源</th><th>命令</th></tr></thead><tbody>');
  for (final e in startup) {
    b.writeln('<tr><td>${_h(e.name)}</td><td class="muted">${_h(e.source)}</td>'
        '<td class="code">${_h(e.command)}</td></tr>');
  }
  if (startup.isEmpty) b.writeln('<tr><td colspan="3" class="muted">（未发现）</td></tr>');
  b.writeln('</tbody></table></div></section>');

  // 工具库状态
  var found = 0;
  var total = 0;
  for (final st in states) {
    if (st.item.isTool) {
      total++;
      if (st.found) found++;
    }
  }
  final builtinCount = states.length - total;
  b.writeln('<section class="card"><h2>工具库状态<span class="cnt">外部工具已找到 $found / $total · 系统内置 $builtinCount 项</span></h2>');
  b.writeln('<div class="toolbar"><button class="on" data-f="all">全部</button>'
      '<button data-f="ok">已找到</button><button data-f="no">未找到</button>'
      '<span class="hint">点击按钮可筛选，打印时自动全部显示</span></div>');
  b.writeln('<div class="body"><table class="tt" id="tools-table">');
  b.writeln('<thead><tr><th style="width:78px">状态</th><th style="width:190px">工具</th>'
      '<th style="width:88px">类别</th><th>用途</th><th style="width:30%">位置 / 官网</th></tr></thead><tbody>');
  for (final st in states) {
    String label;
    String cls;
    String dataS;
    if (!st.item.isTool) {
      label = '内置';
      cls = 'in';
      dataS = 'ok';
    } else if (st.found) {
      label = '已找到';
      cls = 'ok';
      dataS = 'ok';
    } else {
      label = '未找到';
      cls = 'no';
      dataS = 'no';
    }

    String location;
    if (st.item.isPanel) {
      location = '<span class="code">${_h('${st.item.command} ${st.item.args}'.trim())}</span>';
    } else if (st.item.isSpecial) {
      location = '<span class="muted">Windows 系统保护</span>';
    } else if (st.found && st.path != null) {
      location = '<span class="code">${_h(st.path)}</span>';
    } else if (st.item.url.toLowerCase().startsWith('http')) {
      location = '<a class="code" href="${_h(st.item.url)}" target="_blank" rel="noopener">下载页</a>';
    } else {
      location = '<span class="muted">—</span>';
    }
    b.writeln('<tr data-s="$dataS"><td><span class="pill $cls">$label</span></td>'
        '<td>${_h(st.item.name)}</td><td class="muted">${_h(st.item.category)}</td>'
        '<td>${_h(st.item.description)}</td><td>$location</td></tr>');
  }
  b.writeln('</tbody></table></div></section>');

  b.writeln('<footer>本报告只进行了只读采集，未对系统做任何修改。调机前请先创建还原点。<br>'
      '由 TuneBox 调机工具箱生成 · ${_h(now)}</footer>');
  b.writeln('</div>');
  b.writeln('<script>$_js</script>');
  b.writeln('</body></html>');
  return b.toString();
}

String formatUptime(int seconds) {
  if (seconds <= 0) return '未知';
  final days = seconds ~/ 86400;
  final hours = (seconds % 86400) ~/ 3600;
  final mins = (seconds % 3600) ~/ 60;
  if (days > 0) return '$days 天 $hours 小时 $mins 分';
  if (hours > 0) return '$hours 小时 $mins 分';
  return '$mins 分 ${seconds % 60} 秒';
}
