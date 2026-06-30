import 'package:flutter/material.dart';

import '../localization/app_locale_controller.dart';
import '../localization/app_strings.dart';
import '../net/api_client.dart';
import '../net/chat_api.dart';
import '../storage/onboarding_store.dart';
import '../ui/premium_surface.dart';
import '../ui/responsive.dart';

class ConversationalOnboardingScreen extends StatefulWidget {
  const ConversationalOnboardingScreen({super.key});

  @override
  State<ConversationalOnboardingScreen> createState() =>
      _ConversationalOnboardingScreenState();
}

class _ConversationalOnboardingScreenState
    extends State<ConversationalOnboardingScreen> {
  final _chat = ChatApi();
  final _store = OnboardingStore();
  final _roleController = TextEditingController();
  final _goalController = TextEditingController();
  final _scrollController = ScrollController();

  final List<_OnboardingMessage> _messages = [];
  final List<String> _priorities = [];

  _OnboardingStage _stage = _OnboardingStage.role;
  String? _experienceLevel;
  bool _loading = false;
  String? _error;

  String get _roleAnswer => _userAnswers.isNotEmpty ? _userAnswers[0] : '';
  String get _goalAnswer => _userAnswers.length > 1 ? _userAnswers[1] : '';
  List<String> get _userAnswers => _messages
      .where((message) => message.isUser)
      .map((message) => message.content)
      .toList(growable: false);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final strings = AppStrings.of(context);
      _messages.addAll([
        _OnboardingMessage.assistant(strings.onboardingWelcome),
        _OnboardingMessage.assistant(strings.onboardingRoleQuestion),
      ]);
      setState(() {});
      _jumpToEnd();
    });
  }

  @override
  void dispose() {
    _roleController.dispose();
    _goalController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _jumpToEnd() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scrollController.hasClients) return;
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
      );
    });
  }

  void _appendMessage(_OnboardingMessage message) {
    setState(() => _messages.add(message));
    _jumpToEnd();
  }

  Future<void> _skip() async {
    await _store.markCompleted();
    if (!mounted) return;
    Navigator.of(context).pop();
  }

  void _submitRole() {
    final value = _roleController.text.trim();
    if (value.isEmpty || _loading) return;
    final strings = AppStrings.of(context);
    _roleController.clear();
    setState(() {
      _messages.add(_OnboardingMessage.user(value));
      _messages.add(_OnboardingMessage.assistant(strings.onboardingGoalQuestion));
      _stage = _OnboardingStage.goal;
      _error = null;
    });
    _jumpToEnd();
  }

  void _submitGoal() {
    final value = _goalController.text.trim();
    if (value.isEmpty || _loading) return;
    final strings = AppStrings.of(context);
    _goalController.clear();
    setState(() {
      _messages.add(_OnboardingMessage.user(value));
      _messages.add(
        _OnboardingMessage.assistant(strings.onboardingExperienceQuestion),
      );
      _stage = _OnboardingStage.experience;
      _error = null;
    });
    _jumpToEnd();
  }

  void _submitExperience(String level) {
    if (_loading) return;
    final strings = AppStrings.of(context);
    final label = switch (level) {
      'beginner' => strings.experienceBeginner,
      'intermediate' => strings.experienceIntermediate,
      _ => strings.experienceAdvanced,
    };

    setState(() {
      _experienceLevel = level;
      _messages.add(_OnboardingMessage.user(label));
      _messages.add(
        _OnboardingMessage.assistant(strings.onboardingPrioritiesQuestion),
      );
      _stage = _OnboardingStage.priorities;
      _error = null;
    });
    _jumpToEnd();
  }

  void _togglePriority(String value) {
    if (_loading) return;
    setState(() {
      if (_priorities.contains(value)) {
        _priorities.remove(value);
      } else if (_priorities.length < 5) {
        _priorities.add(value);
      }
    });
  }

  Future<void> _generatePlan() async {
    if (_loading || _priorities.isEmpty || _experienceLevel == null) return;

    final answers = _userAnswers;

    if (answers.length < 2) return;
    final role = answers[0];
    final goal = answers[1];

    final strings = AppStrings.of(context);
    final preferredLanguage =
        AppLocaleScope.of(context).preferredAiLanguageCode ??
        Localizations.localeOf(context).languageCode;

    setState(() {
      _loading = true;
      _error = null;
      _messages.add(_OnboardingMessage.user(_priorities.join(', ')));
    });
    _jumpToEnd();

    try {
      await _store.saveProfile(
        OnboardingProfile(
          role: role,
          primaryGoal: goal,
          experienceLevel: _experienceLevel!,
          priorities: _priorities,
        ),
      );

      final plan = await _chat.generateOnboardingPlan(
        request: OnboardingPlanRequest(
          role: role,
          primaryGoal: goal,
          experienceLevel: _experienceLevel!,
          priorities: _priorities,
        ),
        preferredLanguage: preferredLanguage,
      );

      if (!mounted) return;
      setState(() {
        _messages.add(_OnboardingMessage.assistant(plan));
        _stage = _OnboardingStage.complete;
      });
      _jumpToEnd();
    } on ApiException catch (e) {
      setState(() => _error = e.message);
    } catch (_) {
      setState(() => _error = strings.onboardingError);
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  List<String> _priorityOptions(AppStrings strings) => [
        strings.chat,
        strings.mail,
        strings.smartReminders,
        strings.voiceAssistant,
        strings.translation,
      ];

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final theme = Theme.of(context);
    final maxWidth = Responsive.maxContentWidth(context);
    final progressSteps = _OnboardingStage.values.length;
    final currentStep = switch (_stage) {
      _OnboardingStage.role => 1,
      _OnboardingStage.goal => 2,
      _OnboardingStage.experience => 3,
      _OnboardingStage.priorities => 4,
      _OnboardingStage.complete => 5,
    };

    return Scaffold(
      backgroundColor: const Color(0xFF081126),
      appBar: AppBar(
        automaticallyImplyLeading: false,
        backgroundColor: Colors.transparent,
        foregroundColor: const Color(0xFFECE7F7),
        surfaceTintColor: Colors.transparent,
        title: Text(strings.conversationalOnboarding),
        actions: [
          TextButton(
            onPressed: _loading ? null : _skip,
            child: Text(
              strings.skipForNow,
              style: const TextStyle(
                color: Color(0xFFDDB1FF),
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color(0xFF081126),
              Color(0xFF09142B),
              Color(0xFF111633),
            ],
          ),
        ),
        child: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final compactWidth = constraints.maxWidth < 360;
              final compactHeight = constraints.maxHeight < 700;
              final compact = compactWidth || compactHeight;

              return Center(
                child: ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: maxWidth),
                  child: ListView(
                    controller: _scrollController,
                    padding: EdgeInsets.fromLTRB(
                      compact ? 12 : 16,
                      compact ? 8 : 12,
                      compact ? 12 : 16,
                      compact ? 18 : 24,
                    ),
                    children: [
                      Container(
                        width: double.infinity,
                        padding: EdgeInsets.all(compact ? 16 : 22),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(
                            compact ? 20 : 24,
                          ),
                          border: Border.all(
                            color: const Color(0xFF38445D),
                          ),
                          gradient: const LinearGradient(
                            begin: Alignment.topRight,
                            end: Alignment.bottomLeft,
                            colors: [
                              Color(0xFF32364F),
                              Color(0xFF1D2A3B),
                              Color(0xFF233E45),
                            ],
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.22),
                              blurRadius: 24,
                              offset: const Offset(0, 14),
                            ),
                          ],
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                GradientIconBox(
                                  icon: Icons.support_agent_outlined,
                                  size: compact ? 46 : 56,
                                ),
                                SizedBox(width: compact ? 10 : 14),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Container(
                                        padding: EdgeInsets.symmetric(
                                          horizontal: compact ? 8 : 10,
                                          vertical: compact ? 5 : 6,
                                        ),
                                        decoration: BoxDecoration(
                                          color: theme.colorScheme.primary
                                              .withValues(alpha: 0.10),
                                          borderRadius:
                                              BorderRadius.circular(999),
                                        ),
                                        child: Text(
                                          'STEP $currentStep OF $progressSteps',
                                          style: theme.textTheme.labelSmall
                                              ?.copyWith(
                                                color: const Color(0xFFE7B4FF),
                                                fontWeight: FontWeight.w800,
                                                letterSpacing: 0.9,
                                              ),
                                        ),
                                      ),
                                      SizedBox(height: compact ? 10 : 12),
                                      Text(
                                        strings.onboardingTitle,
                                        style: (compact
                                                ? theme.textTheme.titleLarge
                                                : theme.textTheme.headlineSmall)
                                            ?.copyWith(
                                              color: const Color(0xFFE6ECFF),
                                              fontWeight: FontWeight.w800,
                                              letterSpacing: -0.4,
                                            ),
                                      ),
                                      SizedBox(height: compact ? 6 : 8),
                                      Text(
                                        strings.onboardingSubtitle,
                                        maxLines: compact ? 2 : null,
                                        overflow: compact
                                            ? TextOverflow.ellipsis
                                            : TextOverflow.visible,
                                        style: (compact
                                                ? theme.textTheme.bodyMedium
                                                : theme.textTheme.bodyLarge)
                                            ?.copyWith(
                                              color: const Color(0xFFB5AEC4),
                                              fontWeight: FontWeight.w600,
                                            ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            SizedBox(height: compact ? 14 : 18),
                            _OnboardingPromptRail(
                              compact: compact,
                              title: _composerTitle(strings),
                              subtitle: _composerSubtitle(strings),
                            ),
                            SizedBox(height: compact ? 14 : 18),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(999),
                              child: LinearProgressIndicator(
                                minHeight: compact ? 6 : 8,
                                value: currentStep / progressSteps,
                                valueColor:
                                    const AlwaysStoppedAnimation<Color>(
                                  Color(0xFFE7B4FF),
                                ),
                                backgroundColor: const Color(0xFF2B3348),
                              ),
                            ),
                          ],
                        ),
                      ),
                      SizedBox(height: compact ? 10 : 14),
                      _StageSummaryCard(
                        role: _roleAnswer,
                        goal: _goalAnswer,
                        experienceLevel: _experienceLevel,
                        priorities: _priorities,
                        compact: compact,
                      ),
                      SizedBox(height: compact ? 10 : 14),
                      _StudioSectionCard(
                        padding: EdgeInsets.all(compact ? 14 : 18),
                        radius: compact ? 18 : 22,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Onboarding conversation',
                              style: theme.textTheme.titleLarge?.copyWith(
                                fontWeight: FontWeight.w800,
                                color: const Color(0xFFE7B4FF),
                              ),
                            ),
                            SizedBox(height: compact ? 10 : 14),
                            ..._messages.map(
                              (message) => _OnboardingBubble(
                                message: message,
                                compact: compact,
                              ),
                            ),
                            if (_loading)
                              Padding(
                                padding: const EdgeInsets.only(top: 6),
                                child: Align(
                                  alignment: Alignment.centerLeft,
                                  child: _StudioSectionCard(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 14,
                                      vertical: 12,
                                    ),
                                    radius: 18,
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        const SizedBox(
                                          height: 16,
                                          width: 16,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                          ),
                                        ),
                                        const SizedBox(width: 10),
                                        Text(strings.onboardingPreparingPlan),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                      if (_error != null) ...[
                        SizedBox(height: compact ? 10 : 12),
                        GlassPanel(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 12,
                          ),
                          radius: 16,
                          child: Row(
                            children: [
                              Icon(
                                Icons.error_outline,
                                color: theme.colorScheme.error,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  _error!,
                                  style: TextStyle(
                                    color: theme.colorScheme.error,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                      SizedBox(height: compact ? 10 : 14),
                      _StudioSectionCard(
                        padding: EdgeInsets.all(compact ? 14 : 18),
                        radius: compact ? 18 : 22,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              _composerTitle(strings),
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            if (!compact) ...[
                              const SizedBox(height: 6),
                              Text(
                                _composerSubtitle(strings),
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color:
                                      theme.colorScheme.onSurfaceVariant,
                                ),
                              ),
                              const SizedBox(height: 16),
                            ] else
                              const SizedBox(height: 12),
                            _buildComposer(strings),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildComposer(AppStrings strings) {
    switch (_stage) {
      case _OnboardingStage.role:
        return _PromptComposer(
          controller: _roleController,
          hintText: strings.onboardingRoleHint,
          actionLabel: strings.onboardingContinue,
          onSubmit: _submitRole,
        );
      case _OnboardingStage.goal:
        return _PromptComposer(
          controller: _goalController,
          hintText: strings.onboardingGoalHint,
          actionLabel: strings.onboardingContinue,
          onSubmit: _submitGoal,
        );
      case _OnboardingStage.experience:
        return Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            _ChoiceChipButton(
              label: strings.experienceBeginner,
              onTap: () => _submitExperience('beginner'),
            ),
            _ChoiceChipButton(
              label: strings.experienceIntermediate,
              onTap: () => _submitExperience('intermediate'),
            ),
            _ChoiceChipButton(
              label: strings.experienceAdvanced,
              onTap: () => _submitExperience('advanced'),
            ),
          ],
        );
      case _OnboardingStage.priorities:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: _priorityOptions(strings)
                  .map(
                    (item) => FilterChip(
                      label: Text(item),
                      selected: _priorities.contains(item),
                      onSelected: (_) => _togglePriority(item),
                    ),
                  )
                  .toList(),
            ),
            const SizedBox(height: 14),
            FilledButton.icon(
              onPressed: _priorities.isEmpty || _loading ? null : _generatePlan,
              icon: const Icon(Icons.auto_awesome_outlined),
              label: Text(strings.onboardingGeneratePlan),
            ),
          ],
        );
      case _OnboardingStage.complete:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              strings.onboardingPlanReady,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: 14),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surfaceContainerHighest
                    .withValues(alpha: 0.45),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: Theme.of(context).colorScheme.outlineVariant,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    strings.onboardingProfileSummary,
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 10),
                  _SummaryLine(
                    label: strings.roleLabel,
                    value: _roleAnswer,
                  ),
                  const SizedBox(height: 8),
                  _SummaryLine(
                    label: strings.goalLabel,
                    value: _goalAnswer,
                  ),
                  const SizedBox(height: 8),
                  _SummaryLine(
                    label: strings.prioritiesLabel,
                    value: _priorities.join(', '),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            Align(
              alignment: Alignment.centerRight,
              child: FilledButton(
                onPressed: _loading
                    ? null
                    : () {
                        Navigator.of(context).pop();
                      },
                child: Text(strings.finishSetup),
              ),
            ),
          ],
        );
    }
  }

  String _composerTitle(AppStrings strings) {
    switch (_stage) {
      case _OnboardingStage.role:
        return strings.roleLabel;
      case _OnboardingStage.goal:
        return strings.goalLabel;
      case _OnboardingStage.experience:
        return strings.onboardingExperienceQuestion;
      case _OnboardingStage.priorities:
        return strings.prioritiesLabel;
      case _OnboardingStage.complete:
        return strings.onboardingPlanReady;
    }
  }

  String _composerSubtitle(AppStrings strings) {
    switch (_stage) {
      case _OnboardingStage.role:
        return strings.onboardingRoleHint;
      case _OnboardingStage.goal:
        return strings.onboardingGoalHint;
      case _OnboardingStage.experience:
        return strings.onboardingExperienceQuestion;
      case _OnboardingStage.priorities:
        return strings.onboardingPrioritiesQuestion;
      case _OnboardingStage.complete:
        return strings.onboardingProfileSummary;
    }
  }
}

enum _OnboardingStage { role, goal, experience, priorities, complete }

class _OnboardingMessage {
  const _OnboardingMessage._({
    required this.content,
    required this.isUser,
  });

  final String content;
  final bool isUser;

  factory _OnboardingMessage.user(String content) =>
      _OnboardingMessage._(content: content, isUser: true);

  factory _OnboardingMessage.assistant(String content) =>
      _OnboardingMessage._(content: content, isUser: false);
}

class _PromptComposer extends StatelessWidget {
  const _PromptComposer({
    required this.controller,
    required this.hintText,
    required this.actionLabel,
    required this.onSubmit,
  });

  final TextEditingController controller;
  final String hintText;
  final String actionLabel;
  final VoidCallback onSubmit;

  @override
  Widget build(BuildContext context) {
    final compact = MediaQuery.sizeOf(context).width < 560;
    if (compact) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(
            controller: controller,
            minLines: 1,
            maxLines: 4,
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => onSubmit(),
            decoration: InputDecoration(hintText: hintText),
          ),
          const SizedBox(height: 12),
          FilledButton(
            onPressed: onSubmit,
            child: Text(actionLabel),
          ),
        ],
      );
    }

    return Row(
      children: [
        Expanded(
          child: TextField(
            controller: controller,
            minLines: 1,
            maxLines: 4,
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => onSubmit(),
            decoration: InputDecoration(hintText: hintText),
          ),
        ),
        const SizedBox(width: 10),
        FilledButton(
          onPressed: onSubmit,
          child: Text(actionLabel),
        ),
      ],
    );
  }
}

class _ChoiceChipButton extends StatelessWidget {
  const _ChoiceChipButton({
    required this.label,
    required this.onTap,
  });

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return InkWell(
      borderRadius: BorderRadius.circular(999),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: theme.colorScheme.primary.withValues(alpha: 0.10),
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: theme.colorScheme.primary.withValues(alpha: 0.18),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.arrow_forward, size: 18),
            const SizedBox(width: 8),
            Text(label),
          ],
        ),
      ),
    );
  }
}

class _SummaryLine extends StatelessWidget {
  const _SummaryLine({
    required this.label,
    required this.value,
  });

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return RichText(
      text: TextSpan(
        style: theme.textTheme.bodyMedium?.copyWith(
          color: theme.colorScheme.onSurface,
        ),
        children: [
          TextSpan(
            text: '$label: ',
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
          TextSpan(text: value),
        ],
      ),
    );
  }
}

class _OnboardingBubble extends StatelessWidget {
  const _OnboardingBubble({
    required this.message,
    this.compact = false,
  });

  final _OnboardingMessage message;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isUser = message.isUser;

    return Align(
      alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        constraints: BoxConstraints(maxWidth: compact ? 520 : 620),
        margin: EdgeInsets.only(bottom: compact ? 10 : 12),
        child: _StudioSectionCard(
          radius: compact ? 18 : 22,
          padding: EdgeInsets.symmetric(
            horizontal: compact ? 14 : 16,
            vertical: compact ? 12 : 14,
          ),
          fillGradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: isUser
                ? const [
                    Color(0xFF2B2341),
                    Color(0xFF312B55),
                    Color(0xFF233143),
                  ]
                : const [
                    Color(0xFF1B243B),
                    Color(0xFF22314A),
                    Color(0xFF20283E),
                  ],
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              if (!isUser) ...[
                GradientIconBox(
                  icon: Icons.auto_awesome_rounded,
                  size: compact ? 30 : 34,
                ),
                SizedBox(width: compact ? 8 : 10),
              ],
              Flexible(
                child: SelectableText(
                  message.content,
                  style: compact
                      ? theme.textTheme.bodyMedium
                      : theme.textTheme.bodyLarge,
                ),
              ),
              if (isUser) ...[
                SizedBox(width: compact ? 8 : 10),
                CircleAvatar(
                  radius: compact ? 14 : 16,
                  backgroundColor:
                      theme.colorScheme.primary.withValues(alpha: 0.14),
                  child: Icon(
                    Icons.person_outline,
                    size: compact ? 14 : 16,
                    color: theme.colorScheme.primary,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _StageSummaryCard extends StatelessWidget {
  const _StageSummaryCard({
    required this.role,
    required this.goal,
    required this.experienceLevel,
    required this.priorities,
    this.compact = false,
  });

  final String role;
  final String goal;
  final String? experienceLevel;
  final List<String> priorities;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final theme = Theme.of(context);
    final chips = <Widget>[
      _MiniStatusChip(
        icon: Icons.badge_outlined,
        label: role.isEmpty ? strings.roleLabel : role,
        active: role.isNotEmpty,
      ),
      _MiniStatusChip(
        icon: Icons.flag_outlined,
        label: goal.isEmpty ? strings.goalLabel : goal,
        active: goal.isNotEmpty,
      ),
      _MiniStatusChip(
        icon: Icons.insights_outlined,
        label: experienceLevel ?? strings.onboardingExperienceQuestion,
        active: experienceLevel != null,
      ),
      _MiniStatusChip(
        icon: Icons.tune_outlined,
        label: priorities.isEmpty
            ? strings.prioritiesLabel
            : priorities.join(', '),
        active: priorities.isNotEmpty,
      ),
    ];

    return GlassPanel(
      padding: EdgeInsets.all(compact ? 12 : 14),
      radius: compact ? 16 : 20,
      borderGradient: const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          Color(0xFF52627F),
          Color(0xFF5D88A3),
          Color(0xFF6556A9),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            strings.onboardingProfileSummary,
            style: (compact
                    ? theme.textTheme.labelLarge
                    : theme.textTheme.titleSmall)
                ?.copyWith(
              color: const Color(0xFFF1ECF8),
              fontWeight: FontWeight.w700,
            ),
          ),
          SizedBox(height: compact ? 8 : 10),
          if (compact)
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  for (var i = 0; i < chips.length; i++) ...[
                    chips[i],
                    if (i != chips.length - 1) const SizedBox(width: 8),
                  ],
                ],
              ),
            )
          else
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: chips,
            ),
        ],
      ),
    );
  }
}

class _MiniStatusChip extends StatelessWidget {
  const _MiniStatusChip({
    required this.icon,
    required this.label,
    required this.active,
  });

  final IconData icon;
  final String label;
  final bool active;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final accent = active ? const Color(0xFFE7B4FF) : const Color(0xFFB6B2C5);
    return Container(
      constraints: const BoxConstraints(minHeight: 40, maxWidth: 280),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: active ? const Color(0xFF2A2341) : const Color(0xFF1B2336),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: active ? const Color(0xFF4B416A) : const Color(0xFF35415A),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            icon,
            size: 16,
            color: accent,
          ),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              label,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodySmall?.copyWith(
                color: active ? const Color(0xFFF1E8FF) : const Color(0xFFD4D0DD),
                fontWeight: active ? FontWeight.w600 : FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _StudioSectionCard extends StatelessWidget {
  const _StudioSectionCard({
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.radius = 20,
    this.fillGradient,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;
  final Gradient? fillGradient;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: const Color(0xFF34415C)),
        gradient:
            fillGradient ??
            const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Color(0xFF1A2238),
                Color(0xFF1D2942),
                Color(0xFF23223D),
              ],
            ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.16),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Padding(
        padding: padding,
        child: child,
      ),
    );
  }
}

class _OnboardingPromptRail extends StatelessWidget {
  const _OnboardingPromptRail({
    required this.compact,
    required this.title,
    required this.subtitle,
  });

  final bool compact;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(compact ? 10 : 12),
      decoration: BoxDecoration(
        color: const Color(0xFF1A2338),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFF364058)),
      ),
      child: Row(
        children: [
          Container(
            width: compact ? 46 : 54,
            height: compact ? 46 : 54,
            decoration: BoxDecoration(
              color: const Color(0xFF202941),
              borderRadius: BorderRadius.circular(16),
            ),
            child: const Icon(
              Icons.auto_awesome_outlined,
              color: Color(0xFFE7B4FF),
            ),
          ),
          SizedBox(width: compact ? 10 : 12),
          Expanded(
            child: Container(
              padding: EdgeInsets.symmetric(
                horizontal: compact ? 12 : 14,
                vertical: compact ? 10 : 12,
              ),
              decoration: BoxDecoration(
                color: const Color(0xFF2C3449),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: const Color(0xFF475169)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.labelLarge?.copyWith(
                      color: const Color(0xFFF1E8FF),
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    subtitle,
                    maxLines: compact ? 1 : 2,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: const Color(0xFFB5AEC4),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
