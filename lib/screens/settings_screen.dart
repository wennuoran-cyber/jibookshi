import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/reading_provider.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final _form = GlobalKey<FormState>();
  late Future<List<dynamic>> _plans;

  @override
  void initState() {
    super.initState();
    _plans = context.read<ReadingProvider>().fetchList('/plans');
  }

  @override
  Widget build(BuildContext context) {
    final p = context.watch<ReadingProvider>();
    final s = p.s;
    return Scaffold(
      appBar: AppBar(title: Text(s.tr('st_title'))),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        Text(s.tr('st_scale')),
        Wrap(spacing: 8, children: [
          for (final v in [1.0, 1.5, 2.0])
            ChoiceChip(
              label: Text('${(v * 100).round()}%'),
              selected: p.textScale == v,
              onSelected: (_) => p.updateAccess(scale: v),
            ),
        ]),
        SwitchListTile(
          title: Text(s.tr('st_motion')),
          value: p.reduceMotion,
          onChanged: (v) => p.updateAccess(motion: v),
        ),
        Form(
          key: _form,
          child: TextFormField(
            initialValue: '${p.dailyGoalMinutes}',
            keyboardType: TextInputType.number,
            decoration: InputDecoration(labelText: s.tr('st_goal')),
            validator: (v) {
              final n = int.tryParse(v ?? '');
              return n == null || n < 1 || n > 600 ? s.tr('st_goal_err') : null;
            },
            onSaved: (v) => p.updateAccess(goal: int.parse(v!)),
          ),
        ),
        TextButton(
          onPressed: () {
            if (_form.currentState!.validate()) _form.currentState!.save();
          },
          child: Text(s.tr('dp_save')),
        ),
        const Divider(),
        Text(s.tr('st_server')),
        FutureBuilder<List<dynamic>>(
          future: _plans,
          builder: (context, snap) {
            if (snap.connectionState != ConnectionState.done) return Text(s.tr('st_loading'));
            final data = snap.data ?? [];
            return Column(children: [
              if (snap.hasError)
                Text(s.tr('st_error'))
              else if (data.isEmpty)
                Text(s.tr('st_empty'))
              else
                for (final e in data) ListTile(title: Text('${e['title']}')),
              OutlinedButton(
                onPressed: () => setState(() {
                  _plans = p.fetchList('/plans');
                }),
                child: Text(s.tr('st_retry')),
              ),
            ]);
          },
        ),
      ]),
    );
  }
}
