import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';

import '../../domain/models.dart';
import '../../state/app_state.dart';

/// Shows the draw with a short slot-machine roll, lets the user lock
/// exercises and respin the rest.
class ResultScreen extends StatefulWidget {
  const ResultScreen({super.key});

  @override
  State<ResultScreen> createState() => _ResultScreenState();
}

class _ResultScreenState extends State<ResultScreen> {
  static const Duration _tick = Duration(milliseconds: 80);
  static const int _ticks = 10;

  final Random _random = Random();
  final Set<String> _locked = {};

  List<Exercise> _current = [];
  List<String>? _rolling;
  Timer? _timer;

  bool get _spinning => _rolling != null;

  @override
  void initState() {
    super.initState();
    // setState is not allowed during initState, so roll after the first frame.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _spin(initial: true);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _spin({bool initial = false}) {
    final state = AppScope.read(context);
    if (!initial && !state.useRespin()) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No free respins left today.')),
      );
      return;
    }

    final settings = state.settings;
    final locked = _current.where((e) => _locked.contains(e.id)).toList();
    final result = state.engine.draw(
      settings,
      random: _random,
      locked: locked,
      lastTrained: state.lastTrained,
    );
    final pool = state.engine.eligible(settings);

    if (result.isEmpty || pool.isEmpty) {
      setState(() => _current = result);
      return;
    }

    var count = 0;
    _timer?.cancel();
    _roll(result, pool);
    _timer = Timer.periodic(_tick, (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      count++;
      if (count >= _ticks) {
        timer.cancel();
        setState(() {
          _current = result;
          _rolling = null;
        });
        return;
      }
      _roll(result, pool);
    });
  }

  void _roll(List<Exercise> result, List<Exercise> pool) {
    setState(() {
      _rolling = [
        for (final e in result)
          _locked.contains(e.id) ? e.name : pool[_random.nextInt(pool.length)].name,
      ];
    });
  }

  void _toggleLock(Exercise e) {
    setState(() {
      if (!_locked.remove(e.id)) _locked.add(e.id);
    });
  }

  void _done() {
    AppScope.read(context).markDone(_current);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Nice work. Saved for today.')),
    );
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final theme = Theme.of(context);
    final rolling = _rolling;
    final settings = state.settings;

    Widget body;
    if (!_spinning && _current.isEmpty) {
      body = const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text(
            'No exercises match these settings.\nTry other parts or equipment.',
            textAlign: TextAlign.center,
          ),
        ),
      );
    } else {
      final length = rolling?.length ?? _current.length;
      body = ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
        children: [
          for (var i = 0; i < length; i++)
            _ExerciseTile(
              index: i,
              title: rolling != null ? rolling.elementAt(i) : _current.elementAt(i).name,
              subtitle: rolling != null ? 'Spinning…' : _subtitle(_current.elementAt(i)),
              locked: rolling == null && _locked.contains(_current.elementAt(i).id),
              onLock: rolling == null ? () => _toggleLock(_current.elementAt(i)) : null,
            ),
          if (!_spinning && _current.length < settings.count)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                'Only ${_current.length} exercises fit your settings.',
                textAlign: TextAlign.center,
                style: theme.textTheme.bodySmall,
              ),
            ),
        ],
      );
    }

    return Scaffold(
      appBar: AppBar(title: const Text("Today's set")),
      body: body,
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
          child: Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: _spinning ? null : () => _spin(),
                  child: Text('Respin (${state.respinsLeft})'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: FilledButton(
                  onPressed: _spinning || _current.isEmpty ? null : _done,
                  child: const Text('Done'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _subtitle(Exercise e) => '${e.part.label} · ${e.sets} × ${e.reps}';
}

class _ExerciseTile extends StatelessWidget {
  const _ExerciseTile({
    required this.index,
    required this.title,
    required this.subtitle,
    required this.locked,
    required this.onLock,
  });

  final int index;
  final String title;
  final String subtitle;
  final bool locked;
  final VoidCallback? onLock;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Card(
      elevation: 0,
      color: locked ? scheme.primaryContainer : scheme.surfaceContainerHighest,
      margin: const EdgeInsets.only(bottom: 10),
      child: ListTile(
        contentPadding: const EdgeInsets.fromLTRB(16, 6, 8, 6),
        leading: CircleAvatar(
          backgroundColor: scheme.surface,
          child: Text('${index + 1}'),
        ),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
        subtitle: Text(subtitle),
        trailing: IconButton(
          tooltip: locked ? 'Unlock' : 'Lock',
          onPressed: onLock,
          icon: Icon(locked ? Icons.lock : Icons.lock_open),
        ),
      ),
    );
  }
}
