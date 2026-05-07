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

    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: Text(strings.conversationalOnboarding),
        actions: [
          TextButton(
            onPressed: _loading ? null : _skip,
            child: Text(strings.skipForNow),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: PremiumBackground(
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: maxWidth),
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                    child: GlassPanel(
                      padding: const EdgeInsets.all(22),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const GradientIconBox(
                            icon: Icons.support_agent_outlined,
                            size: 52,
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  strings.onboardingTitle,
                                  style: theme.textTheme.titleLarge?.copyWith(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  strings.onboardingSubtitle,
                                  style: theme.textTheme.bodyMedium?.copyWith(
                                    color: theme.colorScheme.onSurfaceVariant,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  Expanded(
                    child: ListView.builder(
                      controller: _scrollController,
                      padding: const EdgeInsets.all(16),
                      itemCount: _messages.length + (_loading ? 1 : 0),
                      itemBuilder: (context, index) {
                        if (_loading && index == _messages.length) {
                          return Padding(
                            padding: const EdgeInsets.only(top: 10),
                            child: Align(
                              alignment: Alignment.centerLeft,
                              child: Chip(
                                avatar: const SizedBox(
                                  height: 16,
                                  width: 16,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                ),
                                label: Text(strings.onboardingPreparingPlan),
                              ),
                            ),
                          );
                        }

                        final message = _messages[index];
                        final isUser = message.isUser;
                        return Align(
                          alignment: isUser
                              ? Alignment.centerRight
                              : Alignment.centerLeft,
                          child: Container(
                            margin: const EdgeInsets.only(bottom: 12),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 12,
                            ),
                            constraints: const BoxConstraints(maxWidth: 560),
                            decoration: BoxDecoration(
                              color: isUser
                                  ? theme.colorScheme.primaryContainer
                                  : theme.colorScheme.secondaryContainer,
                              borderRadius: BorderRadius.only(
                                topLeft: const Radius.circular(16),
                                topRight: const Radius.circular(16),
                                bottomLeft: Radius.circular(isUser ? 16 : 4),
                                bottomRight: Radius.circular(isUser ? 4 : 16),
                              ),
                            ),
                            child: SelectableText(
                              message.content,
                              style: theme.textTheme.bodyLarge,
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                  if (_error != null)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                      child: Text(
                        _error!,
                        style: TextStyle(color: theme.colorScheme.error),
                      ),
                    ),
                  SafeArea(
                    top: false,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(12, 6, 12, 12),
                      child: GlassPanel(
                        padding: const EdgeInsets.all(16),
                        child: _buildComposer(strings),
                      ),
                    ),
                  ),
                ],
              ),
            ),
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
    return ActionChip(
      label: Text(label),
      onPressed: onTap,
      avatar: const Icon(Icons.arrow_forward, size: 18),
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
