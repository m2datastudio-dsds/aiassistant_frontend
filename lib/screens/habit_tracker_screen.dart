import 'package:flutter/material.dart';

import '../net/api_client.dart';
import '../net/habit_api.dart';
import '../ui/premium_surface.dart';

class HabitTrackerScreen extends StatefulWidget {
  const HabitTrackerScreen({super.key});

  @override
  State<HabitTrackerScreen> createState() => _HabitTrackerScreenState();
}

class _HabitTrackerScreenState extends State<HabitTrackerScreen> {
  final _api = HabitApi();
  bool _loading = true;
  String? _error;
  HabitDashboardData? _dashboard;
  List<HabitItem> _habits = const [];
  List<HabitNudge> _nudges = const [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final dashboard = await _api.dashboard();
      final habits = await _api.listHabits();
      final nudges = await _api.nudges();
      if (!mounted) return;
      setState(() {
        _dashboard = dashboard;
        _habits = habits;
        _nudges = nudges;
      });
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (_) {
      if (mounted) setState(() => _error = 'Unable to load habits.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _openCreate() async {
    final changed = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => const CreateHabitScreen()),
    );
    if (changed == true) _load();
  }

  Future<void> _openDetails(HabitItem habit) async {
    final changed = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => HabitDetailsScreen(habitId: habit.id)),
    );
    if (changed == true) _load();
  }

  Future<void> _complete(HabitItem habit) async {
    try {
      await _api.completeHabit(habit.id);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${habit.name} completed for today')),
      );
      _load();
    } on ApiException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.message)));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Habit Tracker'),
        actions: [
          IconButton(onPressed: _load, icon: const Icon(Icons.refresh))
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _openCreate,
        icon: const Icon(Icons.add),
        label: const Text('New Habit'),
      ),
      body: PremiumBackground(
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : _error != null
                ? _HabitError(message: _error!, onRetry: _load)
                : RefreshIndicator(
                    onRefresh: _load,
                    child: ListView(
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
                      children: [
                        _HabitHero(onCreate: _openCreate),
                        const SizedBox(height: 14),
                        if (_dashboard != null)
                          _DashboardPanel(data: _dashboard!),
                        const SizedBox(height: 16),
                        Text('Smart Nudges',
                            style: theme.textTheme.titleMedium
                                ?.copyWith(fontWeight: FontWeight.w800)),
                        const SizedBox(height: 10),
                        if (_nudges.isEmpty)
                          const _EmptyGlassMessage(
                              message:
                                  'Create a habit to receive personalized nudges.')
                        else
                          ..._nudges.take(3).map((nudge) => Padding(
                                padding: const EdgeInsets.only(bottom: 10),
                                child: _NudgeTile(nudge: nudge),
                              )),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Expanded(
                                child: Text('Your Habits',
                                    style: theme.textTheme.titleMedium
                                        ?.copyWith(
                                            fontWeight: FontWeight.w800))),
                            Text('${_habits.length} active'),
                          ],
                        ),
                        const SizedBox(height: 10),
                        if (_habits.isEmpty)
                          const _EmptyGlassMessage(
                              message:
                                  'No habits yet. Add your first habit to start tracking.')
                        else
                          ..._habits.map((habit) => Padding(
                                padding: const EdgeInsets.only(bottom: 12),
                                child: _HabitCard(
                                  habit: habit,
                                  onTap: () => _openDetails(habit),
                                  onComplete: habit.completedToday
                                      ? null
                                      : () => _complete(habit),
                                ),
                              )),
                      ],
                    ),
                  ),
      ),
    );
  }
}

class _HabitHero extends StatelessWidget {
  const _HabitHero({required this.onCreate});
  final VoidCallback onCreate;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return GlassPanel(
      child: Row(
        children: [
          const GradientIconBox(icon: Icons.track_changes_outlined, size: 54),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Habit Tracker',
                    style: theme.textTheme.headlineSmall
                        ?.copyWith(fontWeight: FontWeight.w900)),
                const SizedBox(height: 6),
                Text(
                    'Build routines, protect streaks, and get AI coaching from your progress.',
                    style: theme.textTheme.bodyMedium
                        ?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
              ],
            ),
          ),
          IconButton.filled(onPressed: onCreate, icon: const Icon(Icons.add)),
        ],
      ),
    );
  }
}

class _DashboardPanel extends StatelessWidget {
  const _DashboardPanel({required this.data});
  final HabitDashboardData data;

  @override
  Widget build(BuildContext context) {
    return GlassPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              _MetricCard(
                  label: 'Total Habits',
                  value: '${data.totalHabits}',
                  icon: Icons.checklist_outlined),
              _MetricCard(
                  label: 'Done Today',
                  value: '${data.completedToday}',
                  icon: Icons.today_outlined),
              _MetricCard(
                  label: 'Active Streaks',
                  value: '${data.activeStreaks}',
                  icon: Icons.local_fire_department_outlined),
              _MetricCard(
                  label: 'Best Streak',
                  value: '${data.longestStreak}',
                  icon: Icons.emoji_events_outlined),
            ],
          ),
          const SizedBox(height: 18),
          _ProgressLine(
              label: 'Weekly completion',
              value: data.weeklyCompletionPercentage),
          const SizedBox(height: 10),
          _ProgressLine(
              label: 'Monthly completion',
              value: data.monthlyCompletionPercentage),
        ],
      ),
    );
  }
}

class _MetricCard extends StatelessWidget {
  const _MetricCard(
      {required this.label, required this.value, required this.icon});
  final String label;
  final String value;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      width: 150,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface.withValues(alpha: 0.50),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
            color: theme.colorScheme.outlineVariant.withValues(alpha: 0.35)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: theme.colorScheme.primary),
          const SizedBox(height: 10),
          Text(value,
              style: theme.textTheme.headlineSmall
                  ?.copyWith(fontWeight: FontWeight.w900)),
          const SizedBox(height: 2),
          Text(label,
              style: theme.textTheme.bodySmall
                  ?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
        ],
      ),
    );
  }
}

class _ProgressLine extends StatelessWidget {
  const _ProgressLine({required this.label, required this.value});
  final String label;
  final int value;

  @override
  Widget build(BuildContext context) {
    final normalized = value.clamp(0, 100) / 100;
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(children: [
          Expanded(
              child: Text(label,
                  style: theme.textTheme.labelLarge
                      ?.copyWith(fontWeight: FontWeight.w700))),
          Text('$value%')
        ]),
        const SizedBox(height: 7),
        LinearProgressIndicator(
            value: normalized.toDouble(),
            minHeight: 8,
            borderRadius: BorderRadius.circular(999)),
      ],
    );
  }
}

class _HabitCard extends StatelessWidget {
  const _HabitCard(
      {required this.habit, required this.onTap, required this.onComplete});
  final HabitItem habit;
  final VoidCallback onTap;
  final VoidCallback? onComplete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final completed = habit.completedToday;
    return PressableGlassPanel(
      onTap: onTap,
      semanticLabel: habit.name,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              GradientIconBox(
                  icon: completed
                      ? Icons.verified_outlined
                      : Icons.radio_button_unchecked,
                  size: 42),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(habit.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleMedium
                            ?.copyWith(fontWeight: FontWeight.w800)),
                    const SizedBox(height: 4),
                    Text(
                        '${habit.category ?? 'General'} - ${habit.targetFrequency.toLowerCase()}',
                        style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant)),
                  ],
                ),
              ),
              FilledButton.tonalIcon(
                onPressed: onComplete,
                icon: Icon(completed ? Icons.check : Icons.done_outline,
                    size: 18),
                label: Text(completed ? 'Done' : 'Complete'),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _Pill(
                  icon: Icons.local_fire_department_outlined,
                  label: '${habit.stats.currentStreak} current'),
              _Pill(
                  icon: Icons.emoji_events_outlined,
                  label: '${habit.stats.longestStreak} best'),
              _Pill(
                  icon: Icons.insights_outlined,
                  label: '${habit.stats.completionRate.round()}% rate'),
              if ((habit.reminderTime ?? '').isNotEmpty)
                _Pill(icon: Icons.alarm_outlined, label: habit.reminderTime!),
            ],
          ),
          if ((habit.nudge ?? '').isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(habit.nudge!,
                style: theme.textTheme.bodySmall
                    ?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
          ],
        ],
      ),
    );
  }
}

class CreateHabitScreen extends StatefulWidget {
  const CreateHabitScreen({super.key, this.habit});
  final HabitItem? habit;

  @override
  State<CreateHabitScreen> createState() => _CreateHabitScreenState();
}

class _CreateHabitScreenState extends State<CreateHabitScreen> {
  final _api = HabitApi();
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _description = TextEditingController();
  final _category = TextEditingController(text: 'General');
  String _frequency = 'DAILY';
  TimeOfDay? _reminder;
  DateTime _startDate = DateTime.now();
  bool _isActive = true;
  bool _saving = false;
  bool get _editing => widget.habit != null;

  @override
  void initState() {
    super.initState();
    final habit = widget.habit;
    if (habit != null) {
      _name.text = habit.name;
      _description.text = habit.description ?? '';
      _category.text = habit.category ?? 'General';
      _frequency = habit.targetFrequency;
      _startDate = habit.startDate;
      _isActive = habit.isActive;
      final reminder = habit.reminderTime;
      if (reminder != null && reminder.contains(':')) {
        final parts = reminder.split(':');
        _reminder = TimeOfDay(
            hour: int.tryParse(parts[0]) ?? 9,
            minute: int.tryParse(parts[1]) ?? 0);
      }
    }
  }

  @override
  void dispose() {
    _name.dispose();
    _description.dispose();
    _category.dispose();
    super.dispose();
  }

  String? _formatReminder() {
    final value = _reminder;
    if (value == null) return null;
    return '${value.hour.toString().padLeft(2, '0')}:${value.minute.toString().padLeft(2, '0')}';
  }

  Future<void> _pickReminder() async {
    final picked = await showTimePicker(
        context: context,
        initialTime: _reminder ?? const TimeOfDay(hour: 19, minute: 0));
    if (picked != null) setState(() => _reminder = picked);
  }

  Future<void> _pickStartDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _startDate,
      firstDate: DateTime.now().subtract(const Duration(days: 365)),
      lastDate: DateTime.now().add(const Duration(days: 365 * 3)),
    );
    if (picked != null) setState(() => _startDate = picked);
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      if (_editing) {
        await _api.updateHabit(
          id: widget.habit!.id,
          name: _name.text.trim(),
          description: _description.text.trim(),
          category: _category.text.trim(),
          targetFrequency: _frequency,
          reminderTime: _formatReminder() ?? '',
          startDate: _startDate,
          isActive: _isActive,
        );
      } else {
        await _api.createHabit(
          name: _name.text.trim(),
          description: _description.text.trim(),
          category:
              _category.text.trim().isEmpty ? 'General' : _category.text.trim(),
          targetFrequency: _frequency,
          reminderTime: _formatReminder(),
          startDate: _startDate,
        );
      }
      if (mounted) Navigator.of(context).pop(true);
    } on ApiException catch (e) {
      if (mounted)
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.message)));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(_editing ? 'Edit Habit' : 'Create Habit')),
      bottomNavigationBar: SafeArea(
        minimum: const EdgeInsets.fromLTRB(16, 8, 16, 16),
        child: FilledButton.icon(
          onPressed: _saving ? null : _save,
          icon: _saving
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2))
              : const Icon(Icons.save_outlined),
          label: Text(_saving
              ? 'Saving...'
              : (_editing ? 'Save Changes' : 'Create Habit')),
        ),
      ),
      body: PremiumBackground(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 110),
            children: [
              GlassPanel(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Habit details',
                        style: theme.textTheme.titleLarge
                            ?.copyWith(fontWeight: FontWeight.w900)),
                    const SizedBox(height: 16),
                    TextFormField(
                        controller: _name,
                        decoration: const InputDecoration(
                            labelText: 'Habit name',
                            prefixIcon: Icon(Icons.track_changes_outlined)),
                        validator: (value) =>
                            value == null || value.trim().isEmpty
                                ? 'Habit name is required'
                                : null),
                    const SizedBox(height: 12),
                    TextFormField(
                        controller: _description,
                        minLines: 3,
                        maxLines: 5,
                        decoration: const InputDecoration(
                            labelText: 'Description',
                            prefixIcon: Icon(Icons.notes_outlined))),
                    const SizedBox(height: 12),
                    TextFormField(
                        controller: _category,
                        decoration: const InputDecoration(
                            labelText: 'Category',
                            prefixIcon: Icon(Icons.category_outlined))),
                    const SizedBox(height: 16),
                    SegmentedButton<String>(
                      segments: const [
                        ButtonSegment(
                            value: 'DAILY',
                            label: Text('Daily'),
                            icon: Icon(Icons.today_outlined)),
                        ButtonSegment(
                            value: 'WEEKLY',
                            label: Text('Weekly'),
                            icon: Icon(Icons.date_range_outlined)),
                      ],
                      selected: {_frequency},
                      onSelectionChanged: (values) =>
                          setState(() => _frequency = values.first),
                    ),
                    const SizedBox(height: 12),
                    _ActionRow(
                        icon: Icons.alarm_outlined,
                        title: 'Reminder time',
                        value: _reminder == null
                            ? 'No reminder'
                            : _reminder!.format(context),
                        onTap: _pickReminder,
                        trailing: _reminder == null
                            ? null
                            : IconButton(
                                onPressed: () =>
                                    setState(() => _reminder = null),
                                icon: const Icon(Icons.close))),
                    const SizedBox(height: 12),
                    _ActionRow(
                        icon: Icons.event_outlined,
                        title: 'Start date',
                        value:
                            '${_startDate.day}/${_startDate.month}/${_startDate.year}',
                        onTap: _pickStartDate),
                    if (_editing)
                      SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          value: _isActive,
                          title: const Text('Active habit'),
                          onChanged: (value) =>
                              setState(() => _isActive = value)),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class HabitDetailsScreen extends StatefulWidget {
  const HabitDetailsScreen({super.key, required this.habitId});
  final String habitId;

  @override
  State<HabitDetailsScreen> createState() => _HabitDetailsScreenState();
}

class _HabitDetailsScreenState extends State<HabitDetailsScreen> {
  final _api = HabitApi();
  bool _loading = true;
  String? _error;
  HabitItem? _habit;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final habit = await _api.getHabit(widget.habitId);
      if (mounted) setState(() => _habit = habit);
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _complete() async {
    final habit = _habit;
    if (habit == null) return;
    try {
      await _api.completeHabit(habit.id);
      await _load();
      if (mounted)
        ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Habit completed for today')));
    } on ApiException catch (e) {
      if (mounted)
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  Future<void> _edit() async {
    final habit = _habit;
    if (habit == null) return;
    final changed = await Navigator.of(context).push<bool>(
        MaterialPageRoute(builder: (_) => CreateHabitScreen(habit: habit)));
    if (changed == true) _load();
  }

  Future<void> _delete() async {
    final habit = _habit;
    if (habit == null) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete habit?'),
        content: Text('This will archive ${habit.name}.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Cancel')),
          FilledButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text('Delete')),
        ],
      ),
    );
    if (confirmed != true) return;
    await _api.deleteHabit(habit.id);
    if (mounted) Navigator.of(context).pop(true);
  }

  Future<void> _openCoach() async {
    final habit = _habit;
    if (habit == null) return;
    await Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => HabitCoachScreen(habit: habit)));
  }

  @override
  Widget build(BuildContext context) {
    final habit = _habit;
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(habit?.name ?? 'Habit Details'),
        actions: [
          IconButton(
              onPressed: habit == null ? null : _openCoach,
              icon: const Icon(Icons.psychology_outlined)),
          IconButton(
              onPressed: habit == null ? null : _edit,
              icon: const Icon(Icons.edit_outlined)),
          IconButton(
              onPressed: habit == null ? null : _delete,
              icon: const Icon(Icons.delete_outline)),
        ],
      ),
      body: PremiumBackground(
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : _error != null
                ? _HabitError(message: _error!, onRetry: _load)
                : habit == null
                    ? const _EmptyGlassMessage(message: 'Habit not found.')
                    : RefreshIndicator(
                        onRefresh: _load,
                        child: ListView(
                          padding: const EdgeInsets.all(16),
                          children: [
                            GlassPanel(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      const GradientIconBox(
                                          icon: Icons.track_changes_outlined,
                                          size: 50),
                                      const SizedBox(width: 14),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(habit.name,
                                                style: theme
                                                    .textTheme.titleLarge
                                                    ?.copyWith(
                                                        fontWeight:
                                                            FontWeight.w900)),
                                            const SizedBox(height: 4),
                                            Text(
                                                habit.description?.isEmpty ==
                                                        false
                                                    ? habit.description!
                                                    : 'No description',
                                                style: theme
                                                    .textTheme.bodyMedium
                                                    ?.copyWith(
                                                        color: theme.colorScheme
                                                            .onSurfaceVariant)),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 14),
                                  Wrap(spacing: 8, runSpacing: 8, children: [
                                    _Pill(
                                        icon: Icons.category_outlined,
                                        label: habit.category ?? 'General'),
                                    _Pill(
                                        icon: Icons.repeat_outlined,
                                        label: habit.targetFrequency
                                            .toLowerCase()),
                                    _Pill(
                                        icon: Icons
                                            .local_fire_department_outlined,
                                        label:
                                            '${habit.stats.currentStreak} current'),
                                    _Pill(
                                        icon: Icons.emoji_events_outlined,
                                        label:
                                            '${habit.stats.longestStreak} best'),
                                  ]),
                                  const SizedBox(height: 16),
                                  FilledButton.icon(
                                      onPressed: habit.completedToday
                                          ? null
                                          : _complete,
                                      icon: Icon(habit.completedToday
                                          ? Icons.check
                                          : Icons.done_outline),
                                      label: Text(habit.completedToday
                                          ? 'Completed Today'
                                          : 'Mark Complete')),
                                ],
                              ),
                            ),
                            const SizedBox(height: 14),
                            GlassPanel(
                                child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                  Text('Completion History',
                                      style: theme.textTheme.titleMedium
                                          ?.copyWith(
                                              fontWeight: FontWeight.w800)),
                                  const SizedBox(height: 12),
                                  _HabitCalendar(logs: habit.logs)
                                ])),
                            const SizedBox(height: 14),
                            GlassPanel(
                                child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                  Text('AI Coach',
                                      style: theme.textTheme.titleMedium
                                          ?.copyWith(
                                              fontWeight: FontWeight.w800)),
                                  const SizedBox(height: 8),
                                  Text(
                                      habit.nudge ??
                                          'Ask your coach for a personalized next step.',
                                      style: theme.textTheme.bodyMedium
                                          ?.copyWith(
                                              color: theme.colorScheme
                                                  .onSurfaceVariant)),
                                  const SizedBox(height: 12),
                                  OutlinedButton.icon(
                                      onPressed: _openCoach,
                                      icon:
                                          const Icon(Icons.psychology_outlined),
                                      label: const Text('Open Coach'))
                                ])),
                          ],
                        ),
                      ),
      ),
    );
  }
}

class HabitCoachScreen extends StatefulWidget {
  const HabitCoachScreen({super.key, required this.habit});
  final HabitItem habit;

  @override
  State<HabitCoachScreen> createState() => _HabitCoachScreenState();
}

class _HabitCoachScreenState extends State<HabitCoachScreen> {
  final _api = HabitApi();
  bool _loading = true;
  String? _message;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadCoach();
  }

  Future<void> _loadCoach() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final response = await _api.coach(widget.habit.id);
      if (mounted) setState(() => _message = response.message);
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('AI Habit Coach')),
      body: PremiumBackground(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            GlassPanel(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(children: [
                    const GradientIconBox(
                        icon: Icons.psychology_outlined, size: 52),
                    const SizedBox(width: 14),
                    Expanded(
                        child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                          Text(widget.habit.name,
                              style: theme.textTheme.titleLarge
                                  ?.copyWith(fontWeight: FontWeight.w900)),
                          const SizedBox(height: 4),
                          Text('Personalized guidance from your habit history.',
                              style: theme.textTheme.bodyMedium?.copyWith(
                                  color: theme.colorScheme.onSurfaceVariant))
                        ]))
                  ]),
                  const SizedBox(height: 18),
                  if (_loading)
                    const Center(
                        child: Padding(
                            padding: EdgeInsets.all(18),
                            child: CircularProgressIndicator()))
                  else if (_error != null)
                    _InlineError(message: _error!, onRetry: _loadCoach)
                  else
                    Text(_message ?? 'No coach message yet.',
                        style:
                            theme.textTheme.bodyLarge?.copyWith(height: 1.45)),
                  const SizedBox(height: 16),
                  OutlinedButton.icon(
                      onPressed: _loading ? null : _loadCoach,
                      icon: const Icon(Icons.auto_awesome_outlined),
                      label: const Text('Refresh Advice')),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HabitCalendar extends StatelessWidget {
  const _HabitCalendar({required this.logs});
  final List<HabitLogItem> logs;

  @override
  Widget build(BuildContext context) {
    final completed = logs.where((log) => log.completed).map((log) {
      final d = log.date;
      return DateTime(d.year, d.month, d.day)
          .toIso8601String()
          .substring(0, 10);
    }).toSet();
    final today = DateTime.now();
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: 35,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 7, mainAxisSpacing: 8, crossAxisSpacing: 8),
      itemBuilder: (context, index) {
        final date = today.subtract(Duration(days: 34 - index));
        final key = DateTime(date.year, date.month, date.day)
            .toIso8601String()
            .substring(0, 10);
        final done = completed.contains(key);
        final theme = Theme.of(context);
        return Tooltip(
          message:
              '${date.day}/${date.month}/${date.year}${done ? ' completed' : ''}',
          child: Container(
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: done
                  ? theme.colorScheme.primary
                  : theme.colorScheme.surface.withValues(alpha: 0.55),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                  color:
                      theme.colorScheme.outlineVariant.withValues(alpha: 0.35)),
            ),
            child: Text('${date.day}',
                style: TextStyle(
                    color: done
                        ? theme.colorScheme.onPrimary
                        : theme.colorScheme.onSurfaceVariant,
                    fontWeight: FontWeight.w800,
                    fontSize: 12)),
          ),
        );
      },
    );
  }
}

class _ActionRow extends StatelessWidget {
  const _ActionRow(
      {required this.icon,
      required this.title,
      required this.value,
      required this.onTap,
      this.trailing});
  final IconData icon;
  final String title;
  final String value;
  final VoidCallback onTap;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Material(
      color: theme.colorScheme.surface.withValues(alpha: 0.44),
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(children: [
            Icon(icon, color: theme.colorScheme.primary),
            const SizedBox(width: 12),
            Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                  Text(title,
                      style: theme.textTheme.labelMedium?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant)),
                  const SizedBox(height: 3),
                  Text(value,
                      style: theme.textTheme.titleSmall
                          ?.copyWith(fontWeight: FontWeight.w800))
                ])),
            trailing ?? const Icon(Icons.chevron_right)
          ]),
        ),
      ),
    );
  }
}

class _NudgeTile extends StatelessWidget {
  const _NudgeTile({required this.nudge});
  final HabitNudge nudge;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return GlassPanel(
      padding: const EdgeInsets.all(14),
      child: Row(children: [
        Icon(Icons.lightbulb_outline, color: theme.colorScheme.primary),
        const SizedBox(width: 12),
        Expanded(child: Text(nudge.message))
      ]),
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill({required this.icon, required this.label});
  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
          color: theme.colorScheme.primaryContainer.withValues(alpha: 0.55),
          borderRadius: BorderRadius.circular(999)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(icon, size: 15, color: theme.colorScheme.primary),
        const SizedBox(width: 5),
        Text(label,
            style: theme.textTheme.labelMedium
                ?.copyWith(fontWeight: FontWeight.w700))
      ]),
    );
  }
}

class _HabitError extends StatelessWidget {
  const _HabitError({required this.message, required this.onRetry});
  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: GlassPanel(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Icon(Icons.error_outline,
                color: Theme.of(context).colorScheme.error, size: 42),
            const SizedBox(height: 10),
            Text(message, textAlign: TextAlign.center),
            const SizedBox(height: 14),
            FilledButton.icon(
                onPressed: onRetry,
                icon: const Icon(Icons.refresh),
                label: const Text('Try Again'))
          ]),
        ),
      ),
    );
  }
}

class _InlineError extends StatelessWidget {
  const _InlineError({required this.message, required this.onRetry});
  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Column(children: [
      Text(message, textAlign: TextAlign.center),
      const SizedBox(height: 12),
      OutlinedButton.icon(
          onPressed: onRetry,
          icon: const Icon(Icons.refresh),
          label: const Text('Try Again'))
    ]);
  }
}

class _EmptyGlassMessage extends StatelessWidget {
  const _EmptyGlassMessage({required this.message});
  final String message;

  @override
  Widget build(BuildContext context) {
    return GlassPanel(
        child: Center(child: Text(message, textAlign: TextAlign.center)));
  }
}
