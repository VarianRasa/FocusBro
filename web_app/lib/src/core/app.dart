import 'dart:async';

import 'package:flutter/material.dart';

class FocusBroWebApp extends StatelessWidget {
  const FocusBroWebApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'FocusBro Web',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF276A5B)),
        useMaterial3: true,
        splashFactory: InkSplash.splashFactory,
      ),
      home: const FocusHomePage(),
      debugShowCheckedModeBanner: false,
    );
  }
}

class _DemoTask {
  _DemoTask({
    required this.title,
    required this.tag,
    required this.minutes,
    this.done = false,
  });

  final String title;
  final String tag;
  final int minutes;
  bool done;
}

class _DemoNote {
  _DemoNote({
    required this.title,
    required this.body,
    this.pinned = false,
  });

  final String title;
  final String body;
  bool pinned;
}

class FocusHomePage extends StatefulWidget {
  const FocusHomePage({super.key});

  @override
  State<FocusHomePage> createState() => _FocusHomePageState();
}

class _FocusHomePageState extends State<FocusHomePage> {
  int _tabIndex = 0;
  Duration _sessionLength = const Duration(minutes: 25);
  String _selectedPreset = 'Pomodoro';
  Timer? _timer;
  Duration _remaining = const Duration(minutes: 25);
  bool _isRunning = false;
  int _completedSessions = 4;
  int _focusedMinutesToday = 115;

  final List<_DemoTask> _tasks = [
    _DemoTask(title: 'Draft UI sprint checklist', tag: 'Product', minutes: 25),
    _DemoTask(
        title: 'Review study module notes',
        tag: 'Study',
        minutes: 45,
        done: true),
    _DemoTask(title: 'Clean inbox & archive', tag: 'Admin', minutes: 15),
  ];
  int _activeTaskIndex = 0;

  final List<_DemoNote> _notes = [
    _DemoNote(
      title: 'Deep Work Rule',
      body:
          'Mute notifications and commit to one target outcome per timer cycle.',
      pinned: true,
    ),
    _DemoNote(
      title: 'Afternoon Review',
      body: 'Check remaining agenda items before wrapping up the 16:00 block.',
    ),
  ];

  final TextEditingController _taskController = TextEditingController();
  final TextEditingController _noteController = TextEditingController();

  @override
  void dispose() {
    _timer?.cancel();
    _taskController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  void _selectPreset(String label, int minutes) {
    _timer?.cancel();
    setState(() {
      _selectedPreset = label;
      _sessionLength = Duration(minutes: minutes);
      _remaining = _sessionLength;
      _isRunning = false;
    });
  }

  void _toggleTimer() {
    if (_isRunning) {
      _timer?.cancel();
      setState(() => _isRunning = false);
      return;
    }

    if (_remaining == Duration.zero) {
      setState(() => _remaining = _sessionLength);
    }
    setState(() => _isRunning = true);
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_remaining <= const Duration(seconds: 1)) {
        timer.cancel();
        setState(() {
          _remaining = Duration.zero;
          _isRunning = false;
          _completedSessions += 1;
          _focusedMinutesToday += _sessionLength.inMinutes;
        });
      } else {
        setState(() => _remaining -= const Duration(seconds: 1));
      }
    });
  }

  void _resetTimer() {
    _timer?.cancel();
    setState(() {
      _remaining = _sessionLength;
      _isRunning = false;
    });
  }

  String get _formattedTime {
    final minutes = _remaining.inMinutes.toString().padLeft(2, '0');
    final seconds = (_remaining.inSeconds % 60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }

  void _addTask() {
    final text = _taskController.text.trim();
    if (text.isEmpty) return;
    setState(() {
      _tasks.insert(0, _DemoTask(title: text, tag: 'Focus', minutes: 25));
      _activeTaskIndex = 0;
      _taskController.clear();
    });
  }

  void _addNote() {
    final text = _noteController.text.trim();
    if (text.isEmpty) return;
    setState(() {
      _notes.insert(
        0,
        _DemoNote(title: 'Quick Note', body: text, pinned: false),
      );
      _noteController.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('FocusBro'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: Chip(
              visualDensity: VisualDensity.compact,
              avatar: Icon(Icons.local_fire_department,
                  size: 16, color: colors.primary),
              label: Text('$_completedSessions sessions'),
            ),
          ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: switch (_tabIndex) {
            0 => _buildFocusTab(theme),
            1 => _buildAgendaTab(theme),
            2 => _buildNotesTab(theme),
            _ => _buildStatsTab(theme),
          },
        ),
      ),
      bottomNavigationBar: NavigationBar(
        height: 62,
        selectedIndex: _tabIndex,
        onDestinationSelected: (index) => setState(() => _tabIndex = index),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.timer_outlined),
            selectedIcon: Icon(Icons.timer),
            label: 'Focus',
          ),
          NavigationDestination(
            icon: Icon(Icons.checklist_outlined),
            selectedIcon: Icon(Icons.checklist),
            label: 'Agenda',
          ),
          NavigationDestination(
            icon: Icon(Icons.note_outlined),
            selectedIcon: Icon(Icons.note),
            label: 'Notes',
          ),
          NavigationDestination(
            icon: Icon(Icons.bar_chart_outlined),
            selectedIcon: Icon(Icons.bar_chart),
            label: 'Stats',
          ),
        ],
      ),
    );
  }

  Widget _buildFocusTab(ThemeData theme) {
    final colors = theme.colorScheme;
    final totalSeconds = _sessionLength.inSeconds;
    final progress = totalSeconds <= 0
        ? 0.0
        : (_remaining.inSeconds / totalSeconds).clamp(0.0, 1.0);
    final activeTask = _tasks.isEmpty
        ? null
        : _tasks[_activeTaskIndex.clamp(0, _tasks.length - 1)];

    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Make room for focused work', style: theme.textTheme.titleLarge),
          const SizedBox(height: 4),
          Text(
            'Choose one task, then give it your attention for a focused '
            '25-minute session.',
            style: theme.textTheme.bodyMedium
                ?.copyWith(color: colors.onSurfaceVariant),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              for (final preset in [
                ('Pomodoro', 25),
                ('Short Break', 5),
                ('Deep Work', 45)
              ])
                ChoiceChip(
                  visualDensity: VisualDensity.compact,
                  label: Text('${preset.$1} · ${preset.$2}m'),
                  selected: _selectedPreset == preset.$1,
                  onSelected: (_) => _selectPreset(preset.$1, preset.$2),
                ),
            ],
          ),
          const SizedBox(height: 10),
          Center(
            child: Column(
              children: [
                SizedBox(
                  width: 132,
                  height: 132,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      SizedBox.expand(
                        child: CircularProgressIndicator(
                          value: progress,
                          strokeWidth: 7,
                          backgroundColor: colors.surfaceContainerHighest,
                        ),
                      ),
                      Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            _formattedTime,
                            key: const ValueKey('focus-timer'),
                            style: theme.textTheme.headlineMedium?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            _isRunning ? 'Session active' : _selectedPreset,
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: colors.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 12,
                  runSpacing: 8,
                  alignment: WrapAlignment.center,
                  children: [
                    FilledButton.icon(
                      onPressed: _toggleTimer,
                      icon: Icon(_isRunning ? Icons.pause : Icons.play_arrow),
                      label: Text(_isRunning
                          ? 'Pause session'
                          : _remaining == Duration.zero
                              ? 'Start again'
                              : 'Start a focus session'),
                    ),
                    OutlinedButton.icon(
                      onPressed: _resetTimer,
                      icon: const Icon(Icons.restart_alt),
                      label: const Text('Reset'),
                    ),
                  ],
                ),
                if (_remaining == Duration.zero)
                  Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: Text(
                      'Session complete. Take a short break.',
                      style: theme.textTheme.titleMedium,
                    ),
                  ),
              ],
            ),
          ),
          if (activeTask != null) ...[
            const SizedBox(height: 14),
            Card(
              elevation: 0,
              color: colors.surfaceContainerLow,
              child: ListTile(
                leading: Icon(Icons.track_changes, color: colors.primary),
                title: Text(activeTask.title),
                subtitle: Text(
                    'Active task · ${activeTask.tag} · ${activeTask.minutes}m'),
                trailing: IconButton(
                  tooltip: 'Open Agenda',
                  onPressed: () => setState(() => _tabIndex = 1),
                  icon: const Icon(Icons.chevron_right),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildAgendaTab(ThemeData theme) {
    final colors = theme.colorScheme;
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Text('Agenda & Tasks', style: theme.textTheme.titleLarge),
        const SizedBox(height: 4),
        Text(
          'Plan your focus queue and mark finished work.',
          style: theme.textTheme.bodySmall
              ?.copyWith(color: colors.onSurfaceVariant),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _taskController,
                onSubmitted: (_) => _addTask(),
                decoration: const InputDecoration(
                  hintText: 'Add a focus task...',
                  border: OutlineInputBorder(),
                  isDense: true,
                ),
              ),
            ),
            const SizedBox(width: 8),
            FilledButton(onPressed: _addTask, child: const Text('Add')),
          ],
        ),
        const SizedBox(height: 14),
        for (var i = 0; i < _tasks.length; i++)
          Card(
            elevation: 0,
            color: i == _activeTaskIndex
                ? colors.primaryContainer.withValues(alpha: 0.45)
                : colors.surfaceContainerLow,
            margin: const EdgeInsets.only(bottom: 8),
            child: CheckboxListTile(
              value: _tasks[i].done,
              onChanged: (val) => setState(() => _tasks[i].done = val ?? false),
              title: Text(
                _tasks[i].title,
                style: TextStyle(
                  decoration:
                      _tasks[i].done ? TextDecoration.lineThrough : null,
                ),
              ),
              subtitle: Text('${_tasks[i].tag} · ${_tasks[i].minutes} min'),
              secondary: IconButton(
                tooltip: 'Focus on this task',
                icon: Icon(
                  i == _activeTaskIndex
                      ? Icons.play_circle
                      : Icons.play_circle_outline,
                  color: colors.primary,
                ),
                onPressed: () => setState(() {
                  _activeTaskIndex = i;
                  _tabIndex = 0;
                }),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildNotesTab(ThemeData theme) {
    final colors = theme.colorScheme;
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Text('Session Notes', style: theme.textTheme.titleLarge),
        const SizedBox(height: 4),
        Text(
          'Capture quick ideas without leaving your flow.',
          style: theme.textTheme.bodySmall
              ?.copyWith(color: colors.onSurfaceVariant),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _noteController,
                onSubmitted: (_) => _addNote(),
                decoration: const InputDecoration(
                  hintText: 'Write a quick note...',
                  border: OutlineInputBorder(),
                  isDense: true,
                ),
              ),
            ),
            const SizedBox(width: 8),
            FilledButton(onPressed: _addNote, child: const Text('Save')),
          ],
        ),
        const SizedBox(height: 14),
        for (final note in _notes)
          Card(
            elevation: 0,
            color: colors.surfaceContainerLow,
            margin: const EdgeInsets.only(bottom: 10),
            child: ListTile(
              title: Text(note.title),
              subtitle: Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(note.body),
              ),
              trailing: IconButton(
                tooltip: note.pinned ? 'Unpin' : 'Pin note',
                onPressed: () => setState(() => note.pinned = !note.pinned),
                icon: Icon(
                  note.pinned ? Icons.push_pin : Icons.push_pin_outlined,
                  color: note.pinned ? colors.primary : colors.onSurfaceVariant,
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildStatsTab(ThemeData theme) {
    final colors = theme.colorScheme;
    final doneCount = _tasks.where((t) => t.done).length;
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Text('Focus Overview', style: theme.textTheme.titleLarge),
        const SizedBox(height: 4),
        Text(
          'Daily productivity rhythm across timers and completed tasks.',
          style: theme.textTheme.bodySmall
              ?.copyWith(color: colors.onSurfaceVariant),
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: _StatCard(
                label: 'Focused Today',
                value: '${_focusedMinutesToday}m',
                icon: Icons.timer,
                colors: colors,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _StatCard(
                label: 'Sessions',
                value: '$_completedSessions',
                icon: Icons.bolt,
                colors: colors,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        _StatCard(
          label: 'Completed Tasks',
          value: '$doneCount / ${_tasks.length}',
          icon: Icons.check_circle_outline,
          colors: colors,
        ),
      ],
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.label,
    required this.value,
    required this.icon,
    required this.colors,
  });

  final String label;
  final String value;
  final IconData icon;
  final ColorScheme colors;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      elevation: 0,
      color: colors.surfaceContainerLow,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Icon(icon, color: colors.primary),
            const SizedBox(width: 12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(value, style: theme.textTheme.titleLarge),
                Text(
                  label,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
