class ToolItem {
  final String id;
  final String name;
  final String category;
  final String description;
  final List<String> exeNames;
  final List<String> probePaths;
  final String wingetId;
  final String wingetSource;
  final String url;
  final bool needsAdmin;
  final String kind;
  final String command;
  final String args;

  ToolItem({
    required this.id,
    required this.name,
    required this.category,
    required this.description,
    required this.exeNames,
    required this.probePaths,
    required this.wingetId,
    required this.wingetSource,
    required this.url,
    required this.needsAdmin,
    required this.kind,
    required this.command,
    required this.args,
  });

  factory ToolItem.fromJson(Map<String, dynamic> j) {
    return ToolItem(
      id: (j['id'] ?? '').toString(),
      name: (j['name'] ?? '').toString(),
      category: (j['category'] ?? '').toString(),
      description: (j['description'] ?? '').toString(),
      exeNames: ((j['exeNames'] as List?) ?? const []).map((e) => e.toString()).toList(),
      probePaths: ((j['probePaths'] as List?) ?? const []).map((e) => e.toString()).toList(),
      wingetId: (j['wingetId'] ?? '').toString(),
      wingetSource: (j['wingetSource'] ?? 'winget').toString(),
      url: (j['url'] ?? '').toString(),
      needsAdmin: j['needsAdmin'] == true,
      kind: (j['kind'] ?? 'tool').toString(),
      command: (j['command'] ?? '').toString(),
      args: (j['args'] ?? '').toString(),
    );
  }

  bool get isTool => kind == 'tool';
  bool get isPanel => kind == 'panel';
  bool get isSpecial => kind == 'special';

  String get wingetCommand {
    if (wingetId.isEmpty) return '';
    var cmd = 'winget install --id $wingetId --exact --accept-package-agreements --accept-source-agreements';
    if (wingetSource.isNotEmpty && wingetSource != 'winget') cmd += ' --source $wingetSource';
    return cmd;
  }
}

class ToolState {
  final ToolItem item;
  String? path;
  bool found;
  bool builtin;

  ToolState(this.item) : found = false, builtin = false;
}

class StartupEntry {
  final String name;
  final String source;
  final String command;
  final bool isFolder;

  StartupEntry({
    required this.name,
    required this.source,
    required this.command,
    required this.isFolder,
  });

  factory StartupEntry.fromJson(Map<String, dynamic> j) {
    return StartupEntry(
      name: (j['name'] ?? '').toString(),
      source: (j['source'] ?? '').toString(),
      command: (j['command'] ?? '').toString(),
      isFolder: j['isFolder'] == true,
    );
  }
}

class ProcessUsage {
  final String name;
  final double mb;

  ProcessUsage(this.name, this.mb);

  factory ProcessUsage.fromJson(Map<String, dynamic> j) {
    final v = j['mb'];
    final mb = v is num ? v.toDouble() : double.tryParse(v.toString()) ?? 0;
    return ProcessUsage((j['name'] ?? '').toString(), mb);
  }
}

class SystemSnapshot {
  String osName = '未知';
  String osBuild = '';
  String computerName = '';
  String cpuName = '未知';
  String cpuCores = '';
  String cpuMaxClock = '';
  String gpuName = '未知';
  String gpuDriver = '';
  String motherboard = '未知';
  String bios = '';
  String model = '';
  double ramTotalGb = 0;
  double ramAvailGb = 0;
  int uptimeSeconds = 0;
  String powerPlan = '未知';
  String timerCurrentMs = '';
  String timerFinestMs = '';
  List<String> disks = [];
  List<ProcessUsage> processes = [];
}
