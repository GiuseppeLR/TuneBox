import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'native.dart';
import 'ui/theme.dart';

/// 极简 Markdown 渲染（标题 / 列表 / 粗体 / 行内代码 / 链接 / 代码块 / 分割线），用于展示 Release 说明。
Widget buildMarkdown(BuildContext context, String md) {
  final lines = md.replaceAll('\r\n', '\n').split('\n');
  final children = <Widget>[];
  var i = 0;
  while (i < lines.length) {
    final raw = lines[i];
    final t = raw.trim();
    if (t.isEmpty) {
      i++;
      continue;
    }
    if (t.startsWith('```')) {
      final buf = <String>[];
      i++;
      while (i < lines.length && !lines[i].trim().startsWith('```')) {
        buf.add(lines[i]);
        i++;
      }
      i++;
      children.add(Container(
        width: double.infinity,
        margin: const EdgeInsets.symmetric(vertical: 6),
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: kInput,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: kBorder),
        ),
        child: SelectableText(
          buf.join('\n'),
          style: TextStyle(fontFamily: 'Consolas', fontSize: 12, color: kSub, height: 1.45),
        ),
      ));
      continue;
    }
    final hm = RegExp(r'^(#{1,4})\s+(.*)$').firstMatch(t);
    if (hm != null) {
      final level = hm.group(1)!.length;
      final size = level <= 1 ? 18.0 : (level == 2 ? 16.0 : (level == 3 ? 14.5 : 13.5));
      children.add(Padding(
        padding: EdgeInsets.only(top: level <= 2 ? 10 : 8, bottom: 4),
        child: Text(hm.group(2)!, style: TextStyle(fontSize: size, fontWeight: FontWeight.w800, color: kText)),
      ));
      i++;
      continue;
    }
    if (t == '---' || t == '***') {
      children.add(Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Divider(height: 1, color: kBorder),
      ));
      i++;
      continue;
    }
    if (t.startsWith('- ') || t.startsWith('* ') || t.startsWith('• ')) {
      final items = <String>[];
      while (i < lines.length) {
        final s = lines[i].trim();
        if (s.startsWith('- ') || s.startsWith('* ') || s.startsWith('• ')) {
          items.add(s.substring(2));
          i++;
        } else {
          break;
        }
      }
      children.add(Padding(
        padding: const EdgeInsets.only(left: 4, top: 2, bottom: 4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final it in items)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 2),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('•  ', style: TextStyle(color: kSub, fontSize: 13, height: 1.5)),
                    Expanded(
                      child: Text.rich(
                        TextSpan(children: _inlineSpans(it)),
                        style: TextStyle(color: kText, fontSize: 13, height: 1.5),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ));
      continue;
    }
    // 普通段落（含有序列表行，逐行渲染）
    final para = <String>[];
    while (i < lines.length) {
      final s = lines[i].trim();
      if (s.isEmpty ||
          s.startsWith('```') ||
          RegExp(r'^#{1,4}\s').hasMatch(s) ||
          s.startsWith('- ') ||
          s.startsWith('* ') ||
          s == '---' ||
          s == '***') {
        break;
      }
      para.add(s);
      i++;
    }
    children.add(Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Text.rich(
        TextSpan(children: _inlineSpans(para.join(' '))),
        style: TextStyle(color: kText, fontSize: 13, height: 1.5),
      ),
    ));
  }
  return Column(crossAxisAlignment: CrossAxisAlignment.start, children: children);
}

List<InlineSpan> _inlineSpans(String text) {
  final spans = <InlineSpan>[];
  final re = RegExp(r'(\*\*[^*]+\*\*|`[^`]+`|\[[^\]]+\]\([^)]+\))');
  var last = 0;
  for (final m in re.allMatches(text)) {
    if (m.start > last) spans.add(TextSpan(text: text.substring(last, m.start)));
    final tok = m.group(0)!;
    if (tok.startsWith('**')) {
      spans.add(TextSpan(
        text: tok.substring(2, tok.length - 2),
        style: TextStyle(fontWeight: FontWeight.w800, color: kText),
      ));
    } else if (tok.startsWith('`')) {
      spans.add(TextSpan(
        text: tok.substring(1, tok.length - 1),
        style: TextStyle(fontFamily: 'Consolas', fontSize: 12, color: kSub),
      ));
    } else {
      final mm = RegExp(r'^\[([^\]]+)\]\(([^)]+)\)$').firstMatch(tok);
      if (mm != null) {
        final label = mm.group(1)!;
        final url = mm.group(2)!;
        spans.add(TextSpan(
          text: label,
          style: TextStyle(color: kAccent, decoration: TextDecoration.underline),
          recognizer: TapGestureRecognizer()
            ..onTap = () {
              try {
                WinNative.shellExecute('open', url);
              } catch (_) {}
            },
        ));
      } else {
        spans.add(TextSpan(text: tok));
      }
    }
    last = m.end;
  }
  if (last < text.length) spans.add(TextSpan(text: text.substring(last)));
  return spans;
}
