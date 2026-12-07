import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'notifier.dart';
import 'rules.dart';

const _accent = Color(0xFF2DD4BF);
const _bg = Color(0xFF0B1020);
const _card = Color(0xFF151B2E);

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initNotifications();
  runApp(LookAwayApp(rules: await loadRules()));
}

class LookAwayApp extends StatelessWidget {
  const LookAwayApp({super.key, required this.rules});
  final List<Rule> rules;

  @override
  Widget build(BuildContext context) {
    final scheme = ColorScheme.fromSeed(
      seedColor: _accent,
      brightness: Brightness.dark,
      surface: _bg,
    );
    return MaterialApp(
      title: 'Look Away',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: scheme,
        scaffoldBackgroundColor: _bg,
        // Desktop defaults to a compact density; force one look everywhere.
        visualDensity: VisualDensity.standard,
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: _bg,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide.none,
          ),
        ),
      ),
      home: HomePage(rules: rules),
    );
  }
}

class HomePage extends StatefulWidget {
  const HomePage({super.key, required this.rules});
  final List<Rule> rules;

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  late final List<Rule> rules = widget.rules;
  bool paused = false;
  late final Timer _ticker;

  @override
  void initState() {
    super.initState();
    _restartAll();
    scheduleAndroid(rules);
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) => _tick());
  }

  @override
  void dispose() {
    _ticker.cancel();
    super.dispose();
  }

  void _tick() {
    if (paused) return;
    for (final r in takeDue(rules, DateTime.now())) {
      if (!Platform.isAndroid) notify(r); // Android: the OS schedule fires it
    }
    setState(() {});
  }

  void _restartAll() {
    final now = DateTime.now();
    for (final r in rules) {
      r.restart(now);
    }
  }

  Future<void> _changed() async {
    setState(() {});
    await saveRules(rules);
    await scheduleAndroid(paused ? const [] : rules);
  }

  void _togglePause() {
    paused = !paused;
    if (!paused) _restartAll();
    _changed();
  }

  Future<void> _edit([Rule? rule]) async {
    final saved = await showModalBottomSheet<Rule>(
      context: context,
      isScrollControlled: true,
      backgroundColor: _card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (_) => RuleEditor(rule: rule),
    );
    if (saved == null) return;
    saved.restart(DateTime.now());
    if (rule == null) rules.add(saved);
    _changed();
  }

  @override
  Widget build(BuildContext context) {
    final active = rules.where((r) => r.enabled).toList()
      ..sort((a, b) => a.nextDue.compareTo(b.nextDue));
    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _edit,
        backgroundColor: _accent,
        foregroundColor: _bg,
        icon: const Icon(Icons.add_rounded),
        label: const Text('New reminder'),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 100),
              children: [
                _header(),
                const SizedBox(height: 20),
                _NextUp(rule: active.isEmpty ? null : active.first, paused: paused),
                const SizedBox(height: 28),
                Text('Your reminders',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        color: Colors.white70, fontWeight: FontWeight.w600)),
                const SizedBox(height: 12),
                if (rules.isEmpty)
                  const Padding(
                    padding: EdgeInsets.all(32),
                    child: Center(
                        child: Text('No reminders yet. Add one below.',
                            style: TextStyle(color: Colors.white54))),
                  ),
                for (final r in rules)
                  _RuleCard(
                    rule: r,
                    paused: paused,
                    onToggle: (v) {
                      r.enabled = v;
                      if (v) r.restart(DateTime.now());
                      _changed();
                    },
                    onEdit: () => _edit(r),
                    onReset: () {
                      r.restart(DateTime.now());
                      _changed();
                    },
                    onDelete: () {
                      rules.remove(r);
                      _changed();
                    },
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _header() => Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: _accent.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(Icons.visibility_rounded, color: _accent),
          ),
          const SizedBox(width: 14),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Look Away',
                    style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700)),
                Text('Small breaks, healthier work',
                    style: TextStyle(color: Colors.white54)),
              ],
            ),
          ),
          FilledButton.tonalIcon(
            onPressed: _togglePause,
            icon: Icon(paused ? Icons.play_arrow_rounded : Icons.pause_rounded),
            label: Text(paused ? 'Resume' : 'Pause'),
          ),
        ],
      );
}

String _fmt(Duration d) {
  if (d.isNegative) d = Duration.zero;
  final m = d.inMinutes.remainder(60).toString().padLeft(2, '0');
  final s = d.inSeconds.remainder(60).toString().padLeft(2, '0');
  return d.inHours > 0 ? '${d.inHours}:$m:$s' : '$m:$s';
}

class _NextUp extends StatelessWidget {
  const _NextUp({required this.rule, required this.paused});
  final Rule? rule;
  final bool paused;

  @override
  Widget build(BuildContext context) {
    final r = rule;
    final left = r?.nextDue.difference(DateTime.now()) ?? Duration.zero;
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        gradient: const LinearGradient(
          colors: [Color(0xFF0F766E), Color(0xFF4338CA)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(paused ? 'PAUSED' : 'NEXT UP',
              style: const TextStyle(
                  letterSpacing: 2, fontSize: 12, color: Colors.white70)),
          const SizedBox(height: 8),
          Text(
            r == null ? 'Nothing scheduled' : '${r.emoji}  ${r.title}',
            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 4),
          Text(
            paused || r == null ? '--:--' : _fmt(left),
            style: const TextStyle(
              fontSize: 56,
              fontWeight: FontWeight.w300,
              fontFeatures: [FontFeature.tabularFigures()],
            ),
          ),
          if (r != null)
            Text(r.message, style: const TextStyle(color: Colors.white70)),
        ],
      ),
    );
  }
}

class _RuleCard extends StatelessWidget {
  const _RuleCard({
    required this.rule,
    required this.paused,
    required this.onToggle,
    required this.onEdit,
    required this.onReset,
    required this.onDelete,
  });
  final Rule rule;
  final bool paused;
  final ValueChanged<bool> onToggle;
  final VoidCallback onEdit, onReset, onDelete;

  @override
  Widget build(BuildContext context) {
    final left = rule.nextDue.difference(DateTime.now());
    final running = rule.enabled && !paused;
    final progress = running
        ? (1 - left.inSeconds / rule.interval.inSeconds).clamp(0.0, 1.0)
        : 0.0;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: _card,
        borderRadius: BorderRadius.circular(22),
        child: InkWell(
          borderRadius: BorderRadius.circular(22),
          onTap: onEdit,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 8, 14),
            child: Row(
              children: [
                SizedBox(
                  width: 52,
                  height: 52,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      CircularProgressIndicator(
                        value: progress,
                        strokeWidth: 4,
                        color: _accent,
                        backgroundColor: Colors.white10,
                      ),
                      Text(rule.emoji, style: const TextStyle(fontSize: 22)),
                    ],
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(rule.title,
                          style: const TextStyle(
                              fontSize: 16, fontWeight: FontWeight.w600)),
                      const SizedBox(height: 2),
                      Text(
                        'Every ${rule.minutes} min'
                        '${running ? '  •  in ${_fmt(left)}' : ''}',
                        style: const TextStyle(color: Colors.white54),
                      ),
                    ],
                  ),
                ),
                Switch(
                  value: rule.enabled,
                  onChanged: onToggle,
                  activeThumbColor: _bg,
                  activeTrackColor: _accent,
                ),
                PopupMenuButton<String>(
                  tooltip: 'More',
                  icon: const Icon(Icons.more_vert_rounded),
                  onSelected: (v) => switch (v) {
                    'edit' => onEdit(),
                    'reset' => onReset(),
                    _ => onDelete(),
                  },
                  itemBuilder: (_) => const [
                    PopupMenuItem(value: 'edit', child: Text('Edit')),
                    PopupMenuItem(value: 'reset', child: Text('Restart timer')),
                    PopupMenuItem(value: 'delete', child: Text('Delete')),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class RuleEditor extends StatefulWidget {
  const RuleEditor({super.key, this.rule});
  final Rule? rule;

  @override
  State<RuleEditor> createState() => _RuleEditorState();
}

class _RuleEditorState extends State<RuleEditor> {
  static const _emojis = ['👀', '💧', '🧘', '🚶', '☕', '🧠', '🍎', '⏰'];
  static const _presets = [5, 20, 30, 45, 60, 90];

  late final _title = TextEditingController(text: widget.rule?.title);
  late final _message = TextEditingController(text: widget.rule?.message);
  late final _minutes =
      TextEditingController(text: '${widget.rule?.minutes ?? 20}');
  late String _emoji = widget.rule?.emoji ?? '⏰';
  String? _error;

  @override
  void dispose() {
    _title.dispose();
    _message.dispose();
    _minutes.dispose();
    super.dispose();
  }

  void _save() {
    final title = _title.text.trim();
    final minutes = int.tryParse(_minutes.text);
    if (title.isEmpty) return setState(() => _error = 'Give it a name');
    if (minutes == null || minutes < 1 || minutes > 1440) {
      return setState(() => _error = 'Minutes must be between 1 and 1440');
    }
    final message = _message.text.trim().isEmpty
        ? 'Time for a break.'
        : _message.text.trim();
    final r = widget.rule ??
        Rule(id: newRuleId(), title: title, message: message, minutes: minutes);
    r
      ..title = title
      ..message = message
      ..minutes = minutes
      ..emoji = _emoji;
    Navigator.pop(context, r);
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
          24, 12, 24, 24 + MediaQuery.of(context).viewInsets.bottom),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                  color: Colors.white24,
                  borderRadius: BorderRadius.circular(2)),
            ),
          ),
          const SizedBox(height: 20),
          Text(widget.rule == null ? 'New reminder' : 'Edit reminder',
              style:
                  const TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
          const SizedBox(height: 16),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final e in _emojis)
                ChoiceChip(
                  label: Text(e, style: const TextStyle(fontSize: 20)),
                  selected: _emoji == e,
                  onSelected: (_) => setState(() => _emoji = e),
                ),
            ],
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _title,
            autofocus: widget.rule == null,
            decoration: const InputDecoration(labelText: 'Name'),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _message,
            decoration: const InputDecoration(labelText: 'Message (optional)'),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _minutes,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            decoration: const InputDecoration(
                labelText: 'Remind me every', suffixText: 'minutes'),
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            children: [
              for (final p in _presets)
                ChoiceChip(
                  label: Text('$p min'),
                  selected: _minutes.text == '$p',
                  onSelected: (_) => setState(() => _minutes.text = '$p'),
                ),
            ],
          ),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Text(_error!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error)),
            ),
          const SizedBox(height: 20),
          FilledButton(
            onPressed: _save,
            style: FilledButton.styleFrom(
              backgroundColor: _accent,
              foregroundColor: _bg,
              padding: const EdgeInsets.symmetric(vertical: 16),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16)),
            ),
            child: const Text('Save', style: TextStyle(fontSize: 16)),
          ),
        ],
      ),
    );
  }
}
