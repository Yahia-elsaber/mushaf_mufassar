import 'package:flutter/material.dart';

import '../data.dart';
import '../home_widgets.dart';
import '../theme.dart';
import 'index_screen.dart' show Segmented;

Future<void> showSettingsSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: MC.of(context).surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
    ),
    builder: (_) => const _SettingsSheet(),
  );
}

class _SettingsSheet extends StatelessWidget {
  const _SettingsSheet();

  Widget _label(MC c, String t) => Padding(
        padding: const EdgeInsets.only(top: 18, bottom: 8),
        child: Text(t, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: c.muted)),
      );

  Future<void> _confirmReset(BuildContext context) async {
    final c = MC.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: c.surface,
        title: Text('بدء ختمة جديدة؟', style: TextStyle(fontFamily: kTitle, color: c.ink)),
        content: Text(
          'سيُصفَّر عدّاد الصفحات المقروءة في نجمة الختمة. المحفوظات وآخر قراءة لن تتأثر.',
          style: TextStyle(color: c.ink, height: 1.7),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('إلغاء')),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('ابدأ من جديد')),
        ],
      ),
    );
    if (ok == true) {
      Prefs.resetKhatma();
      HomeWidgets.refresh();
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = MC.of(context);
    return ValueListenableBuilder<AppSettings>(
      valueListenable: Prefs.settings,
      builder: (context, st, _) {
        return SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    const Star(size: 24, stroke: 1.3),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text('الإعدادات', style: TextStyle(fontFamily: kTitle, fontSize: 19, color: c.ink)),
                    ),
                    IconButton(
                      tooltip: 'إغلاق',
                      icon: Icon(Icons.close, color: c.muted),
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                  ],
                ),
                _label(c, 'المظهر'),
                Segmented(
                  labels: const ['تلقائي', 'نهاري', 'ليلي'],
                  index: st.theme,
                  onChanged: (i) => Prefs.setSettings(st.copyWith(theme: i)),
                ),
                _label(c, 'حجم خط المصحف: ${ar(st.fontSize.round())}'),
                Slider(
                  min: 20,
                  max: 38,
                  divisions: 18,
                  value: st.fontSize.clamp(20.0, 38.0).toDouble(),
                  label: ar(st.fontSize.round()),
                  onChanged: (v) => Prefs.setSettings(st.copyWith(fontSize: v)),
                ),
                Text(
                  Quran.surahs.first.ayat.first.text,
                  textAlign: TextAlign.center,
                  style: TextStyle(fontFamily: kQuran, fontSize: st.fontSize, height: 2, color: c.ink),
                ),
                _label(c, 'التفسير الذي يفتح أولًا'),
                Segmented(
                  labels: kTafsirs.map((t) => t.name).toList(),
                  index: st.defTafsir,
                  onChanged: (i) {
                    Prefs.sessionTab = null;
                    Prefs.setSettings(st.copyWith(defTafsir: i));
                  },
                ),
                _label(c, 'نجمة الختمة'),
                ValueListenableBuilder<int>(
                  valueListenable: Prefs.revision,
                  builder: (context, _, __) => Row(
                    children: [
                      Expanded(
                        child: Text(
                          'قرأت ${ar(Prefs.pagesRead)} صفحة من ${ar(Prefs.totalPages)}',
                          style: TextStyle(color: c.ink),
                        ),
                      ),
                      TextButton(
                        onPressed: () => _confirmReset(context),
                        child: Text('ختمة جديدة', style: TextStyle(color: c.ink, fontWeight: FontWeight.w600)),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                Divider(color: c.line),
                const SizedBox(height: 8),
                Text('المصادر', style: TextStyle(fontWeight: FontWeight.w600, color: c.muted)),
                const SizedBox(height: 4),
                Text(
                  'نص المصحف: رواية حفص بالرسم العثماني من بيانات خالد حسني، '
                  'ومطابَق حرفًا بحرف مع نص مجمع الملك فهد (الإصدار ١٣) في جميع الآيات.\n'
                  'التفاسير: الجلالين، والتفسير الميسّر، وابن كثير — من المكتبة القرآنية الشاملة (QUL).\n'
                  'الخطوط: Amiri Quran وAmiri وReem Kufi وIBM Plex Sans Arabic (رخصة OFL).',
                  style: TextStyle(fontSize: 13, height: 1.9, color: c.muted),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
