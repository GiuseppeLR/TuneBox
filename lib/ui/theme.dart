import 'dart:io';
import 'package:flutter/material.dart';
import 'package:path/path.dart' as p;
import '../ps.dart' show appDirPath;

/// 应用配色（支持多套主题，运行时切换）。
class AppPalette {
  final Brightness brightness;
  final Color bg;
  final Color panel;
  final Color panelHi;
  final Color border;
  final Color text;
  final Color sub;
  final Color accent;
  final Color ok;
  final Color warn;
  final Color input;
  final Color btnBg;
  final Color btnDisabledBg;
  final Color btnDisabledFg;
  final Color pillBg;
  final Color faint;
  final Color sub2;
  final Color faint2;
  final Color faint3;
  final Color selectedBg;
  final Color selectedFg;
  final Color okBg;
  final Color warnBg;
  final Color builtinFg;
  final Color builtinBg;
  final Color heroFrom;
  final Color heroTo;
  final Color heroBorder;
  final Color heroText;
  final Color modeActiveBg;
  final Color modeActiveFg;
  final Color redDot;
  final Color zebra;
  final Color dividerSoft;
  final Color tagBlueFg;
  final Color tagPurpleFg;
  final Color tagBlueBg;
  final Color tagPurpleBg;

  const AppPalette({
    required this.bg,
    required this.panel,
    required this.panelHi,
    required this.border,
    required this.text,
    required this.sub,
    required this.accent,
    required this.ok,
    required this.warn,
    required this.input,
    this.brightness = Brightness.dark,
    this.btnBg = const Color(0xFF2A303B),
    this.btnDisabledBg = const Color(0xFF232833),
    this.btnDisabledFg = const Color(0xFF5F6B7C),
    this.pillBg = const Color(0xFF232833),
    this.faint = const Color(0xFF6B7688),
    this.sub2 = const Color(0xFF8C98AC),
    this.faint2 = const Color(0xFF5F6B7C),
    this.faint3 = const Color(0xFF7C889B),
    this.selectedBg = const Color(0xFF22345F),
    this.selectedFg = const Color(0xFF7FB0FF),
    this.okBg = const Color(0xFF1C3A2E),
    this.warnBg = const Color(0xFF3E321C),
    this.builtinFg = const Color(0xFF8FB4FF),
    this.builtinBg = const Color(0xFF20304F),
    this.heroFrom = const Color(0xFF22345F),
    this.heroTo = const Color(0xFF1F232B),
    this.heroBorder = const Color(0xFF31436B),
    this.heroText = const Color(0xFFB9C6DE),
    this.modeActiveBg = const Color(0xFF2A3E66),
    this.modeActiveFg = const Color(0xFF9DC0FF),
    this.redDot = const Color(0xFFFF5A5A),
    this.zebra = const Color(0x08FFFFFF),
    this.dividerSoft = const Color(0x14FFFFFF),
    this.tagBlueFg = const Color(0xFF7AAAFF),
    this.tagPurpleFg = const Color(0xFFBEAAFF),
    this.tagBlueBg = const Color(0xFF1C2E54),
    this.tagPurpleBg = const Color(0xFF302556),
  });
}

class AppThemeDef {
  final String id;
  final String name;
  final AppPalette palette;

  const AppThemeDef(this.id, this.name, this.palette);
}

const AppPalette kPaletteBlue = AppPalette(
  bg: Color(0xFF15181E),
  panel: Color(0xFF1F232B),
  panelHi: Color(0xFF262C37),
  border: Color(0xFF303743),
  text: Color(0xFFEEF1F6),
  sub: Color(0xFF98A2B3),
  accent: Color(0xFF4F8CFF),
  ok: Color(0xFF56C482),
  warn: Color(0xFFF0A642),
  input: Color(0xFF151920),
);

const AppPalette kPaletteBlack = AppPalette(
  bg: Color(0xFF000000),
  panel: Color(0xFF0C0E12),
  panelHi: Color(0xFF14181F),
  border: Color(0xFF232A35),
  text: Color(0xFFEEF1F6),
  sub: Color(0xFF93A0B2),
  accent: Color(0xFF4F8CFF),
  ok: Color(0xFF56C482),
  warn: Color(0xFFF0A642),
  input: Color(0xFF05070A),
  btnBg: Color(0xFF1A1F28),
  btnDisabledBg: Color(0xFF14181F),
  pillBg: Color(0xFF14181F),
  selectedBg: Color(0xFF17325F),
  heroFrom: Color(0xFF0B1A3A),
  heroTo: Color(0xFF000000),
  heroBorder: Color(0xFF1F3355),
  modeActiveBg: Color(0xFF1D2C4C),
  zebra: Color(0x0DFFFFFF),
);

const AppPalette kPalettePurple = AppPalette(
  bg: Color(0xFF14121C),
  panel: Color(0xFF1E1A29),
  panelHi: Color(0xFF262036),
  border: Color(0xFF332B48),
  text: Color(0xFFEFEAF8),
  sub: Color(0xFFA69BC0),
  accent: Color(0xFF9B7BFF),
  ok: Color(0xFF56C482),
  warn: Color(0xFFF0A642),
  input: Color(0xFF120F1A),
  btnBg: Color(0xFF2C2640),
  btnDisabledBg: Color(0xFF221D30),
  pillBg: Color(0xFF221D30),
  faint: Color(0xFF83789B),
  sub2: Color(0xFFB3A8C9),
  faint2: Color(0xFF7C7194),
  faint3: Color(0xFF8E83A6),
  selectedBg: Color(0xFF322656),
  selectedFg: Color(0xFFC2B0FF),
  builtinFg: Color(0xFFC3B6FF),
  builtinBg: Color(0xFF2D2452),
  heroFrom: Color(0xFF2A2350),
  heroTo: Color(0xFF1B1728),
  heroBorder: Color(0xFF3C3163),
  heroText: Color(0xFFCFC4E8),
  modeActiveBg: Color(0xFF33285A),
  modeActiveFg: Color(0xFFC5B4FF),
  zebra: Color(0x0DFFFFFF),
);

const AppPalette kPaletteForest = AppPalette(
  bg: Color(0xFF111916),
  panel: Color(0xFF18231F),
  panelHi: Color(0xFF1F2E28),
  border: Color(0xFF2A3D35),
  text: Color(0xFFE8F1EC),
  sub: Color(0xFF9AB3A8),
  accent: Color(0xFF45B97C),
  ok: Color(0xFF56C482),
  warn: Color(0xFFF0A642),
  input: Color(0xFF0F1613),
  btnBg: Color(0xFF24362F),
  btnDisabledBg: Color(0xFF1B2924),
  pillBg: Color(0xFF1B2924),
  faint: Color(0xFF7E968B),
  sub2: Color(0xFFA6BDB2),
  faint2: Color(0xFF789084),
  faint3: Color(0xFF88A195),
  selectedBg: Color(0xFF1F3A2C),
  selectedFg: Color(0xFF8FE0B4),
  builtinFg: Color(0xFF9FE3BB),
  builtinBg: Color(0xFF1F4032),
  heroFrom: Color(0xFF16302A),
  heroTo: Color(0xFF151F1C),
  heroBorder: Color(0xFF2A4A3B),
  heroText: Color(0xFFB7D6C5),
  modeActiveBg: Color(0xFF23402F),
  modeActiveFg: Color(0xFF9FE3BB),
  zebra: Color(0x0DFFFFFF),
);

const AppPalette kPaletteOrange = AppPalette(
  bg: Color(0xFF191512),
  panel: Color(0xFF231D17),
  panelHi: Color(0xFF2C241C),
  border: Color(0xFF3B3025),
  text: Color(0xFFF2ECE3),
  sub: Color(0xFFB4A795),
  accent: Color(0xFFF0883E),
  ok: Color(0xFF56C482),
  warn: Color(0xFFF0A642),
  input: Color(0xFF16120F),
  btnBg: Color(0xFF33291F),
  btnDisabledBg: Color(0xFF261F19),
  pillBg: Color(0xFF261F19),
  faint: Color(0xFF948673),
  sub2: Color(0xFFBDB09C),
  faint2: Color(0xFF8C7F6D),
  faint3: Color(0xFF9E907D),
  selectedBg: Color(0xFF3E2A1B),
  selectedFg: Color(0xFFFFC18C),
  builtinFg: Color(0xFFFFC49A),
  builtinBg: Color(0xFF45301E),
  heroFrom: Color(0xFF3A2618),
  heroTo: Color(0xFF1E1813),
  heroBorder: Color(0xFF573B26),
  heroText: Color(0xFFE6C8AE),
  modeActiveBg: Color(0xFF4A3120),
  modeActiveFg: Color(0xFFFFD0A6),
  zebra: Color(0x0DFFFFFF),
);

const AppPalette kPaletteLight = AppPalette(
  brightness: Brightness.light,
  bg: Color(0xFFF1F4F9),
  panel: Color(0xFFFFFFFF),
  panelHi: Color(0xFFE8EEF6),
  border: Color(0xFFD5DDE8),
  text: Color(0xFF1B2430),
  sub: Color(0xFF52607A),
  accent: Color(0xFF2F6FE4),
  ok: Color(0xFF1E9E5E),
  warn: Color(0xFFB97612),
  input: Color(0xFFF7F9FC),
  btnBg: Color(0xFFE4EAF3),
  btnDisabledBg: Color(0xFFEBF0F6),
  btnDisabledFg: Color(0xFF9AA6B6),
  pillBg: Color(0xFFE1E7F1),
  faint: Color(0xFF7D8AA0),
  sub2: Color(0xFF5B6880),
  faint2: Color(0xFF8A96A8),
  faint3: Color(0xFF74808F),
  selectedBg: Color(0xFFD6E3FF),
  selectedFg: Color(0xFF2454B8),
  okBg: Color(0xFFDDF3E7),
  warnBg: Color(0xFFFBEFD8),
  builtinFg: Color(0xFF2F5FBF),
  builtinBg: Color(0xFFDCE7FF),
  heroFrom: Color(0xFFDCE7FF),
  heroTo: Color(0xFFFFFFFF),
  heroBorder: Color(0xFFB9CCEB),
  heroText: Color(0xFF33415A),
  modeActiveBg: Color(0xFFD6E3FF),
  modeActiveFg: Color(0xFF2454B8),
  redDot: Color(0xFFE5484D),
  zebra: Color(0x0A1B2430),
  dividerSoft: Color(0x1F1B2430),
  tagBlueFg: Color(0xFF2F5FBF),
  tagPurpleFg: Color(0xFF6D4FD8),
  tagBlueBg: Color(0xFFDCE7FF),
  tagPurpleBg: Color(0xFFEBE2FF),
);

const List<AppThemeDef> kAppThemes = [
  AppThemeDef('blue', '幽蓝（默认）', kPaletteBlue),
  AppThemeDef('black', '纯黑 OLED', kPaletteBlack),
  AppThemeDef('purple', '暮紫', kPalettePurple),
  AppThemeDef('forest', '森林绿', kPaletteForest),
  AppThemeDef('orange', '暖橙', kPaletteOrange),
  AppThemeDef('light', '浅色', kPaletteLight),
];

/// 当前生效的配色（全局可变；切换主题后整个应用会重建）。
AppPalette gPalette = kPaletteBlue;
String gThemeId = 'blue';

void applyThemeId(String id) {
  for (final t in kAppThemes) {
    if (t.id == id) {
      gPalette = t.palette;
      gThemeId = id;
      return;
    }
  }
  gPalette = kPaletteBlue;
  gThemeId = 'blue';
}

String normalizeThemeId(String id) {
  for (final t in kAppThemes) {
    if (t.id == id) return id;
  }
  return 'blue';
}

/// 主题切换后通知根组件整体重建。
final ValueNotifier<int> gThemeTick = ValueNotifier<int>(0);

File _themeFile() => File(p.join(appDirPath(), 'data', 'theme.txt'));

/// 启动时读取上次选择的主题（不存在/非法则用默认）。
void loadThemeId() {
  try {
    final f = _themeFile();
    if (f.existsSync()) applyThemeId(normalizeThemeId(f.readAsStringSync().trim()));
  } catch (_) {}
}

void saveThemeId(String id) {
  try {
    final f = _themeFile();
    f.parent.createSync(recursive: true);
    f.writeAsStringSync(id);
  } catch (_) {}
}

/// 应用并持久化主题，然后触发整个应用重建。
void applyThemeAndPersist(String id) {
  applyThemeId(id);
  saveThemeId(gThemeId);
  gThemeTick.value++;
}

// ---- 语义色 getter（供各页面直接引用，跟随当前主题） ----
Color get kBg => gPalette.bg;
Color get kPanel => gPalette.panel;
Color get kPanelHi => gPalette.panelHi;
Color get kBorder => gPalette.border;
Color get kText => gPalette.text;
Color get kSub => gPalette.sub;
Color get kAccent => gPalette.accent;
Color get kOk => gPalette.ok;
Color get kWarn => gPalette.warn;
Color get kInput => gPalette.input;
Color get kBtnBg => gPalette.btnBg;
Color get kBtnDisabledBg => gPalette.btnDisabledBg;
Color get kBtnDisabledFg => gPalette.btnDisabledFg;
Color get kPillBg => gPalette.pillBg;
Color get kFaint => gPalette.faint;
Color get kSub2 => gPalette.sub2;
Color get kFaint2 => gPalette.faint2;
Color get kFaint3 => gPalette.faint3;
Color get kSelectedBg => gPalette.selectedBg;
Color get kSelectedFg => gPalette.selectedFg;
Color get kOkBg => gPalette.okBg;
Color get kWarnBg => gPalette.warnBg;
Color get kBuiltinFg => gPalette.builtinFg;
Color get kBuiltinBg => gPalette.builtinBg;
Color get kHeroFrom => gPalette.heroFrom;
Color get kHeroTo => gPalette.heroTo;
Color get kHeroBorder => gPalette.heroBorder;
Color get kHeroText => gPalette.heroText;
Color get kModeActiveBg => gPalette.modeActiveBg;
Color get kModeActiveFg => gPalette.modeActiveFg;
Color get kRedDot => gPalette.redDot;
Color get kZebra => gPalette.zebra;
Color get kDividerSoft => gPalette.dividerSoft;
Color get kTagBlueFg => gPalette.tagBlueFg;
Color get kTagPurpleFg => gPalette.tagPurpleFg;
Color get kTagBlueBg => gPalette.tagBlueBg;
Color get kTagPurpleBg => gPalette.tagPurpleBg;

ThemeData buildDarkTheme() {
  final p = gPalette;
  final base = ThemeData(
    useMaterial3: true,
    brightness: p.brightness,
    scaffoldBackgroundColor: p.bg,
    fontFamily: 'Microsoft YaHei UI',
    colorScheme: ColorScheme(
      brightness: p.brightness,
      primary: p.accent,
      onPrimary: Colors.white,
      secondary: p.accent,
      onSecondary: Colors.white,
      error: const Color(0xFFE5484D),
      onError: Colors.white,
      surface: p.panel,
      onSurface: p.text,
    ),
  );
  return base.copyWith(
    textTheme: base.textTheme.apply(bodyColor: p.text, displayColor: p.text),
    dividerColor: p.border,
    tooltipTheme: TooltipThemeData(
      decoration: BoxDecoration(color: p.panelHi, borderRadius: BorderRadius.circular(6)),
      textStyle: TextStyle(color: p.text, fontSize: 12),
    ),
    scrollbarTheme: ScrollbarThemeData(
      thumbColor: WidgetStateProperty.all(p.text.withValues(alpha: 0.25)),
      radius: const Radius.circular(8),
      thickness: WidgetStateProperty.all(8),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: p.input,
      hintStyle: TextStyle(color: p.faint, fontSize: 13),
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      isDense: true,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: BorderSide(color: p.border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: BorderSide(color: p.border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: BorderSide(color: p.accent),
      ),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: p.panel,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: p.panelHi,
      contentTextStyle: TextStyle(color: p.text, fontSize: 13),
      behavior: SnackBarBehavior.floating,
    ),
  );
}

/// 圆角按钮（主按钮 / 次按钮）。
class AppButton extends StatelessWidget {
  final String text;
  final VoidCallback? onPressed;
  final bool primary;
  final bool small;
  final IconData? icon;

  const AppButton({
    super.key,
    required this.text,
    this.onPressed,
    this.primary = false,
    this.small = false,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null;
    final bg = !enabled ? kBtnDisabledBg : (primary ? kAccent : kBtnBg);
    final fg = !enabled ? kBtnDisabledFg : (primary ? Colors.white : kText);
    return MouseRegion(
      cursor: enabled ? SystemMouseCursors.click : SystemMouseCursors.basic,
      child: Material(
        color: bg,
        borderRadius: BorderRadius.circular(8),
        child: InkWell(
          borderRadius: BorderRadius.circular(8),
          onTap: onPressed,
          hoverColor: kText.withValues(alpha: 0.06),
          child: Padding(
            padding: small
                ? const EdgeInsets.symmetric(horizontal: 10, vertical: 6)
                : const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (icon != null) ...[
                  Icon(icon, size: small ? 14 : 16, color: fg),
                  const SizedBox(width: 6),
                ],
                Text(
                  text,
                  style: TextStyle(
                    color: fg,
                    fontSize: small ? 12 : 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// 药丸形页签 / 筛选按钮。
class PillTab extends StatelessWidget {
  final String text;
  final bool active;
  final VoidCallback onTap;

  const PillTab({super.key, required this.text, required this.active, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: active ? kAccent : kPillBg,
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
          child: Text(
            text,
            style: TextStyle(
              color: active ? Colors.white : kSub,
              fontSize: 13,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ),
    );
  }
}

/// 圆角卡片。
class PanelCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;

  const PanelCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: kPanel,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: kBorder),
      ),
      padding: padding,
      child: child,
    );
  }
}

/// 药丸小标签。
class Tag extends StatelessWidget {
  final String text;
  final Color color;
  final Color bg;

  const Tag({super.key, required this.text, required this.color, required this.bg});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(999)),
      child: Text(
        text,
        style: TextStyle(color: color, fontSize: 11.5, fontWeight: FontWeight.w700),
      ),
    );
  }
}

/// 状态标签：已找到 / 未找到 / 内置。
Tag statusTagFor(bool found, bool builtin) {
  if (builtin) return Tag(text: '内置', color: kBuiltinFg, bg: kBuiltinBg);
  if (found) return Tag(text: '已找到', color: kOk, bg: kOkBg);
  return Tag(text: '未找到', color: kWarn, bg: kWarnBg);
}

/// 小提示条。
void showSnack(BuildContext context, String message) {
  if (!context.mounted) return;
  final messenger = ScaffoldMessenger.maybeOf(context);
  if (messenger == null) return;
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message), duration: const Duration(seconds: 3)));
}
