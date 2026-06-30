import 'package:flutter/material.dart';

import '../localization/app_strings.dart';
import '../net/api_client.dart';
import '../net/email_api.dart';
import '../storage/onboarding_store.dart';
import 'email_thread_plus_screen.dart';

enum _Mailbox {
  inbox,
  sent,
  drafts,
  starred,
  spam,
  trash,
  all,
}

extension _MailboxInfo on _Mailbox {
  String label(BuildContext context) {
    final isHindi = AppStrings.of(context).locale.languageCode == 'hi';
    switch (this) {
      case _Mailbox.inbox:
        return isHindi ? 'इनबॉक्स' : 'Inbox';
      case _Mailbox.sent:
        return isHindi ? 'भेजे गए' : 'Sent';
      case _Mailbox.drafts:
        return isHindi ? 'ड्राफ्ट्स' : 'Drafts';
      case _Mailbox.starred:
        return isHindi ? 'स्टार्ड' : 'Starred';
      case _Mailbox.spam:
        return isHindi ? 'स्पैम' : 'Spam';
      case _Mailbox.trash:
        return isHindi ? 'ट्रैश' : 'Trash';
      case _Mailbox.all:
        return isHindi ? 'सारा मेल' : 'All mail';
    }
  }

  IconData get icon {
    switch (this) {
      case _Mailbox.inbox:
        return Icons.inbox_outlined;
      case _Mailbox.sent:
        return Icons.send_outlined;
      case _Mailbox.drafts:
        return Icons.drafts_outlined;
      case _Mailbox.starred:
        return Icons.star_border;
      case _Mailbox.spam:
        return Icons.report_gmailerrorred_outlined;
      case _Mailbox.trash:
        return Icons.delete_outline;
      case _Mailbox.all:
        return Icons.all_inbox_outlined;
    }
  }

  String get gmailQuery {
    switch (this) {
      case _Mailbox.inbox:
        return 'in:inbox';
      case _Mailbox.sent:
        return 'in:sent';
      case _Mailbox.starred:
        return 'is:starred';
      case _Mailbox.spam:
        return 'in:spam';
      case _Mailbox.trash:
        return 'in:trash';
      case _Mailbox.all:
      case _Mailbox.drafts:
        return '';
    }
  }
}

class EmailHubScreen extends StatefulWidget {
  const EmailHubScreen({
    super.key,
    this.autoOpenComposer = false,
    this.initialComposeContext,
  });

  final bool autoOpenComposer;
  final String? initialComposeContext;

  @override
  State<EmailHubScreen> createState() => _EmailHubScreenState();
}

class _EmailHubScreenState extends State<EmailHubScreen> {
  final _emailApi = EmailApi();
  final _onboardingStore = OnboardingStore();
  final _search = TextEditingController();

  bool _loading = true;
  bool _loadingMore = false;
  String? _error;
  GmailStatus? _status;
  List<EmailThreadSummary> _threads = const [];
  List<EmailDraftSummary> _drafts = const [];
  String? _nextPageToken;
  String _query = '';
  _Mailbox _mailbox = _Mailbox.inbox;
  bool _smartInbox = true;
  bool _composerShown = false;
  OnboardingProfile? _onboardingProfile;

  @override
  void initState() {
    super.initState();
    _loadOnboardingProfile();
    _load();
  }

  Future<void> _loadOnboardingProfile() async {
    final profile = await _onboardingStore.loadProfile();
    if (!mounted) return;
    setState(() => _onboardingProfile = profile);
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _load({bool reset = true}) async {
    setState(() {
      if (reset) {
        _loading = true;
        _error = null;
      } else {
        _loadingMore = true;
      }
    });
    try {
      final status = await _emailApi.getStatus();
      final page = status.connected && _mailbox != _Mailbox.drafts
          ? await _emailApi.listThreads(
              query: _combinedQuery,
              pageToken: reset ? null : _nextPageToken,
              triage: _smartInbox && _mailbox == _Mailbox.inbox,
            )
          : EmailThreadsPage(
              threads: const [],
              nextPageToken: null,
              resultSizeEstimate: 0,
            );
      final drafts = status.connected && (reset || _mailbox == _Mailbox.drafts)
          ? await _emailApi.listDrafts()
          : _drafts;
      if (!mounted) return;
      setState(() {
        _status = status;
        _threads = reset ? page.threads : [..._threads, ...page.threads];
        _drafts = drafts;
        _nextPageToken = page.nextPageToken;
      });
      if (reset &&
          !_composerShown &&
          widget.autoOpenComposer &&
          status.connected &&
          mounted) {
        _composerShown = true;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _showComposeDialog();
        });
      }
    } on ApiException catch (e) {
      setState(() => _error = e.message);
    } catch (_) {
      setState(() => _error = AppStrings.of(context).failedLoadEmailAssistant);
    } finally {
      if (mounted) {
        setState(() {
          _loading = false;
          _loadingMore = false;
        });
      }
    }
  }

  String get _combinedQuery {
    return [_mailbox.gmailQuery, _query].where((part) => part.trim().isNotEmpty).join(' ');
  }

  List<EmailDraftSummary> get _visibleDrafts {
    final term = _query.toLowerCase().trim();
    if (term.isEmpty) return _drafts;
    return _drafts.where((draft) {
      final text = '${draft.subject} ${draft.to} ${draft.snippet} ${draft.body}'.toLowerCase();
      return text.contains(term);
    }).toList();
  }

  void _selectMailbox(_Mailbox mailbox) {
    if (_mailbox == mailbox) return;
    setState(() {
      _mailbox = mailbox;
      _query = '';
      _search.clear();
      _nextPageToken = null;
      _threads = const [];
    });
    _load();
  }

  void _toggleSmartInbox(bool value) {
    if (_smartInbox == value) return;
    setState(() {
      _smartInbox = value;
      _nextPageToken = null;
      _threads = const [];
    });
    _load();
  }

  void _runSearch() {
    setState(() {
      _query = _search.text.trim();
      _nextPageToken = null;
    });
    _load();
  }

  Future<void> _toggleStar(EmailThreadSummary thread) async {
    try {
      final updated = await _emailApi.updateThreadState(
        thread.id,
        starred: !thread.isStarred,
      );
      if (!mounted) return;
      setState(() {
        _threads = _threads
            .map(
              (item) => item.id == thread.id
                  ? EmailThreadSummary(
                      id: updated.id,
                      subject: updated.subject,
                      snippet: item.snippet,
                      participants: item.participants,
                      messageCount: item.messageCount,
                      isStarred: updated.isStarred,
                      isInTrash: updated.isInTrash,
                      isUnread: item.isUnread,
                      triagePriority: item.triagePriority,
                      triageReason: item.triageReason,
                      triageScore: item.triageScore,
                      lastMessageAt: item.lastMessageAt,
                    )
                  : item,
            )
            .toList();
      });
      if (_mailbox == _Mailbox.starred && !updated.isStarred) {
        _load();
      }
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  Future<void> _toggleTrash(EmailThreadSummary thread) async {
    try {
      final updated = await _emailApi.updateThreadState(
        thread.id,
        trashed: !thread.isInTrash,
      );
      if (!mounted) return;
      if ((_mailbox == _Mailbox.inbox ||
              _mailbox == _Mailbox.sent ||
              _mailbox == _Mailbox.starred ||
              _mailbox == _Mailbox.spam ||
              _mailbox == _Mailbox.all) &&
          updated.isInTrash) {
        _load();
        return;
      }
      if (_mailbox == _Mailbox.trash && !updated.isInTrash) {
        _load();
        return;
      }
      setState(() {
        _threads = _threads
            .map(
              (item) => item.id == thread.id
                  ? EmailThreadSummary(
                      id: updated.id,
                      subject: updated.subject,
                      snippet: item.snippet,
                      participants: item.participants,
                      messageCount: item.messageCount,
                      isStarred: updated.isStarred,
                      isInTrash: updated.isInTrash,
                      isUnread: item.isUnread,
                      triagePriority: item.triagePriority,
                      triageReason: item.triageReason,
                      triageScore: item.triageScore,
                      lastMessageAt: item.lastMessageAt,
                    )
                  : item,
            )
            .toList();
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  Future<void> _showConnectDialog() async {
    final strings = AppStrings.of(context);
    try {
      final url = await _emailApi.getConnectUrl();
      if (!mounted) return;
      await showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(strings.connectGmail),
          content: SingleChildScrollView(
            child: SelectableText(
              '${strings.openUrlCompleteConsent}\n\n$url',
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text(strings.close),
            ),
          ],
        ),
      );
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(strings.failedCreateGmailLink)),
      );
    }
  }

  Future<void> _disconnect() async {
    final strings = AppStrings.of(context);
    try {
      await _emailApi.disconnect();
      if (!mounted) return;
      setState(() {
        _status = GmailStatus(connected: false);
        _threads = const [];
        _drafts = const [];
        _nextPageToken = null;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(strings.failedDisconnectGmail)),
      );
    }
  }

  Future<void> _showComposeDialog() async {
    final strings = AppStrings.of(context);
    final toController = TextEditingController();
    final subjectController = TextEditingController();
    final contextController = TextEditingController(
      text: widget.initialComposeContext ?? '',
    );
    final bodyController = TextEditingController();
    String? error;
    var generating = false;
    var saving = false;
    var sending = false;

    await showDialog<void>(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            Future<void> generate() async {
              if (contextController.text.trim().isEmpty) {
                setModalState(() => error = strings.describeEmailPrompt);
                return;
              }
              setModalState(() {
                generating = true;
                error = null;
              });
              try {
                final result = await _emailApi.generateComposeDraft(
                  to: toController.text.trim(),
                  subject: subjectController.text.trim(),
                  context: contextController.text.trim(),
                  onboardingProfile: _onboardingProfile,
                );
                bodyController.text = result.body;
              } on ApiException catch (e) {
                setModalState(() => error = e.message);
              } catch (_) {
                setModalState(() => error = strings.failedGenerateDraft);
              } finally {
                setModalState(() => generating = false);
              }
            }

            Future<void> saveDraft() async {
              if (bodyController.text.trim().isEmpty) {
                setModalState(() => error = strings.generateOrTypeEmailFirst);
                return;
              }
              setModalState(() {
                saving = true;
                error = null;
              });
              try {
                await _emailApi.saveDraft(
                  to: toController.text.trim(),
                  subject: subjectController.text.trim(),
                  body: bodyController.text.trim(),
                );
                if (!context.mounted) return;
                ScaffoldMessenger.of(context)
                    .showSnackBar(SnackBar(content: Text(strings.draftSavedToGmail)));
                if (mounted) _load();
              } on ApiException catch (e) {
                setModalState(() => error = e.message);
              } catch (_) {
                setModalState(() => error = strings.failedSaveDraft);
              } finally {
                setModalState(() => saving = false);
              }
            }

            Future<void> sendEmail() async {
              if (bodyController.text.trim().isEmpty) {
                setModalState(() => error = strings.generateOrTypeEmailFirst);
                return;
              }
              setModalState(() {
                sending = true;
                error = null;
              });
              try {
                await _emailApi.sendEmail(
                  to: toController.text.trim(),
                  subject: subjectController.text.trim(),
                  body: bodyController.text.trim(),
                );
                if (!context.mounted) return;
                Navigator.of(context).pop();
                ScaffoldMessenger.of(this.context)
                    .showSnackBar(SnackBar(content: Text(strings.emailSent)));
              } on ApiException catch (e) {
                setModalState(() => error = e.message);
              } catch (_) {
                setModalState(() => error = strings.failedSendEmail);
              } finally {
                setModalState(() => sending = false);
              }
            }

            return AlertDialog(
              title: Text(strings.composeEmail),
              content: SizedBox(
                width: 720,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        strings.composeEmailSubtitle,
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                      const SizedBox(height: 16),
                    TextField(
                      controller: toController,
                      decoration: InputDecoration(
                        labelText: strings.toLabel,
                        hintText: 'alice@example.com, bob@example.com',
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: subjectController,
                      decoration: InputDecoration(
                        labelText: AppStrings.of(context).locale.languageCode == 'hi'
                            ? 'विषय'
                            : 'Subject',
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: contextController,
                      minLines: 4,
                      maxLines: 6,
                      decoration: InputDecoration(
                        labelText: strings.brief,
                        hintText: AppStrings.of(context).locale.languageCode == 'hi'
                            ? 'उद्देश्य, टोन और मुख्य बिंदु बताएं।'
                            : 'Describe the purpose, tone, and key points.',
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: bodyController,
                      minLines: 8,
                      maxLines: 12,
                      decoration: InputDecoration(labelText: strings.draftBody),
                    ),
                    if (error != null) ...[
                      const SizedBox(height: 12),
                      Text(
                        error!,
                        style: TextStyle(color: Theme.of(context).colorScheme.error),
                      ),
                    ],
                  ],
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: generating || saving || sending ? null : () => Navigator.of(context).pop(),
                  child: Text(strings.close),
                ),
                TextButton(
                  onPressed: saving || generating || sending ? null : saveDraft,
                  child: Text(saving ? strings.saving : strings.saveDraft),
                ),
                TextButton(
                  onPressed: sending || generating || saving ? null : sendEmail,
                  child: Text(sending ? strings.sending : strings.send),
                ),
                FilledButton.icon(
                  onPressed: generating || saving || sending ? null : generate,
                  icon: const Icon(Icons.auto_awesome),
                  label: Text(generating ? strings.generating : strings.generate),
                ),
              ],
            );
          },
        );
      },
    );
  }

  String _formatTimestamp(DateTime? value) {
    if (value == null) return '';
    final local = value.toLocal();
    final now = DateTime.now();
    final isToday =
        local.year == now.year && local.month == now.month && local.day == now.day;
    if (isToday) {
      final hour = local.hour == 0 ? 12 : (local.hour > 12 ? local.hour - 12 : local.hour);
      final minute = local.minute.toString().padLeft(2, '0');
      final suffix = local.hour >= 12 ? 'PM' : 'AM';
      return '$hour:$minute $suffix';
    }
    return '${local.day}/${local.month}/${local.year}';
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final isWide = width >= 900;
    final maxW = isWide ? 1180.0 : double.infinity;
    final connected = _status?.connected == true;
    final theme = Theme.of(context);
    final strings = AppStrings.of(context);
    final drafts = _visibleDrafts;
    final visibleCount = _mailbox == _Mailbox.drafts ? drafts.length : _threads.length;

    return Theme(
      data: theme.copyWith(
        scaffoldBackgroundColor: const Color(0xFFF6F8FC),
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFFF6F8FC),
          foregroundColor: Color(0xFF111827),
          elevation: 0,
          centerTitle: false,
        ),
        cardTheme: CardThemeData(
          elevation: 0,
          color: Colors.white,
          margin: EdgeInsets.zero,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: const BorderSide(color: Color(0xFFD9E2EF)),
          ),
        ),
        textTheme: theme.textTheme.apply(
          bodyColor: const Color(0xFF111827),
          displayColor: const Color(0xFF111827),
        ),
        inputDecorationTheme: const InputDecorationTheme(
          filled: true,
          fillColor: Colors.white,
          hintStyle: TextStyle(color: Color(0xFF475569), fontSize: 16),
          prefixIconColor: Color(0xFF334155),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.all(Radius.circular(12)),
            borderSide: BorderSide(color: Color(0xFFCBD5E1)),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.all(Radius.circular(12)),
            borderSide: BorderSide(color: Color(0xFFCBD5E1)),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.all(Radius.circular(12)),
            borderSide: BorderSide(color: Color(0xFF2563EB), width: 1.5),
          ),
        ),
      ),
      child: Scaffold(
        appBar: AppBar(
          title: Text(
            strings.mail,
            style: theme.textTheme.titleLarge?.copyWith(
              color: const Color(0xFF111827),
              fontWeight: FontWeight.w800,
            ),
          ),
          actions: [
            IconButton(
              tooltip: strings.refresh,
              onPressed: _loading ? null : _load,
              icon: const Icon(Icons.refresh),
            ),
            const SizedBox(width: 8),
          ],
        ),
        floatingActionButton: connected
            ? FloatingActionButton.extended(
                backgroundColor: const Color(0xFF2563EB),
                foregroundColor: Colors.white,
                onPressed: _showComposeDialog,
                icon: const Icon(Icons.edit_outlined),
                label: Text(strings.compose),
              )
            : null,
        body: Center(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: maxW),
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _error != null
                    ? _ErrorPanel(message: _error!, onRetry: _load)
                    : Padding(
                        padding: EdgeInsets.fromLTRB(isWide ? 20 : 12, 12, isWide ? 20 : 12, 0),
                        child: isWide
                            ? Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  SizedBox(
                                    width: 232,
                                    child: _MailboxNavigation(
                                      selected: _mailbox,
                                      draftCount: _drafts.length,
                                      vertical: true,
                                      onSelect: _selectMailbox,
                                    ),
                                  ),
                                  const SizedBox(width: 16),
                                  Expanded(
                                  child: _MailboxList(
                                      connected: connected,
                                      mailbox: _mailbox,
                                      visibleCount: visibleCount,
                                      accountEmail: _status?.email,
                                      query: _query,
                                      searchController: _search,
                                      drafts: drafts,
                                      threads: _threads,
                                      nextPageToken: _nextPageToken,
                                      loadingMore: _loadingMore,
                                      formatTimestamp: _formatTimestamp,
                                      onConnect: _showConnectDialog,
                                      onDisconnect: _disconnect,
                                      onSearch: _runSearch,
                                      onRefresh: _load,
                                      onLoadMore: () => _load(reset: false),
                                      smartInboxEnabled:
                                          _smartInbox && _mailbox == _Mailbox.inbox,
                                      showSmartInboxToggle:
                                          _mailbox == _Mailbox.inbox,
                                      onToggleSmartInbox: _toggleSmartInbox,
                                      onToggleStar: _toggleStar,
                                      onToggleTrash: _toggleTrash,
                                      onOpenThread: (thread) {
                                        Navigator.of(context).push(
                                          MaterialPageRoute(
                                            builder: (_) => EmailThreadPlusScreen(threadId: thread.id),
                                          ),
                                        );
                                      },
                                    ),
                                  ),
                                ],
                              )
                            : Column(
                                children: [
                                  _MailboxNavigation(
                                    selected: _mailbox,
                                    draftCount: _drafts.length,
                                    vertical: false,
                                    onSelect: _selectMailbox,
                                  ),
                                  const SizedBox(height: 12),
                                  Expanded(
                                    child: _MailboxList(
                                      connected: connected,
                                      mailbox: _mailbox,
                                      visibleCount: visibleCount,
                                      accountEmail: _status?.email,
                                      query: _query,
                                      searchController: _search,
                                      drafts: drafts,
                                      threads: _threads,
                                      nextPageToken: _nextPageToken,
                                      loadingMore: _loadingMore,
                                      formatTimestamp: _formatTimestamp,
                                      onConnect: _showConnectDialog,
                                      onDisconnect: _disconnect,
                                      onSearch: _runSearch,
                                      onRefresh: _load,
                                      onLoadMore: () => _load(reset: false),
                                      smartInboxEnabled:
                                          _smartInbox && _mailbox == _Mailbox.inbox,
                                      showSmartInboxToggle:
                                          _mailbox == _Mailbox.inbox,
                                      onToggleSmartInbox: _toggleSmartInbox,
                                      onToggleStar: _toggleStar,
                                      onToggleTrash: _toggleTrash,
                                      onOpenThread: (thread) {
                                        Navigator.of(context).push(
                                          MaterialPageRoute(
                                            builder: (_) => EmailThreadPlusScreen(threadId: thread.id),
                                          ),
                                        );
                                      },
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
}

class _MailboxNavigation extends StatelessWidget {
  const _MailboxNavigation({
    required this.selected,
    required this.draftCount,
    required this.vertical,
    required this.onSelect,
  });

  static const _items = [
    _Mailbox.inbox,
    _Mailbox.starred,
    _Mailbox.sent,
    _Mailbox.drafts,
    _Mailbox.spam,
    _Mailbox.trash,
    _Mailbox.all,
  ];

  final _Mailbox selected;
  final int draftCount;
  final bool vertical;
  final ValueChanged<_Mailbox> onSelect;

  @override
  Widget build(BuildContext context) {
    final children = _items.map((mailbox) {
      final isSelected = mailbox == selected;
      final trailing = mailbox == _Mailbox.drafts && draftCount > 0 ? draftCount.toString() : null;

      return _MailboxButton(
        mailbox: mailbox,
        selected: isSelected,
        trailing: trailing,
        onTap: () => onSelect(mailbox),
      );
    }).toList();

    if (!vertical) {
      return SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(children: children),
      );
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: children,
        ),
      ),
    );
  }
}

class _MailboxButton extends StatelessWidget {
  const _MailboxButton({
    required this.mailbox,
    required this.selected,
    required this.onTap,
    this.trailing,
  });

  final _Mailbox mailbox;
  final bool selected;
  final VoidCallback onTap;
  final String? trailing;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final background = selected ? const Color(0xFFD3E3FD) : Colors.transparent;
    final foreground = selected ? const Color(0xFF0B57D0) : const Color(0xFF1F2937);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      child: Material(
        color: background,
        borderRadius: BorderRadius.circular(999),
        child: InkWell(
          borderRadius: BorderRadius.circular(999),
          onTap: onTap,
          child: Container(
            constraints: const BoxConstraints(minHeight: 44),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(mailbox.icon, color: foreground, size: 22),
                const SizedBox(width: 12),
                Text(
                  mailbox.label(context),
                  style: theme.textTheme.bodyLarge?.copyWith(
                    color: foreground,
                    fontWeight: selected ? FontWeight.w800 : FontWeight.w700,
                  ),
                ),
                if (trailing != null) ...[
                  const SizedBox(width: 12),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: selected ? const Color(0xFF0B57D0) : const Color(0xFFE2E8F0),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      trailing!,
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: selected ? Colors.white : const Color(0xFF111827),
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _MailboxList extends StatelessWidget {
  const _MailboxList({
    required this.connected,
    required this.mailbox,
    required this.visibleCount,
    required this.query,
    required this.searchController,
    required this.drafts,
    required this.threads,
    required this.loadingMore,
    required this.formatTimestamp,
    required this.onConnect,
    required this.onDisconnect,
    required this.onSearch,
    required this.onRefresh,
    required this.onLoadMore,
    required this.smartInboxEnabled,
    required this.showSmartInboxToggle,
    required this.onToggleSmartInbox,
    required this.onToggleStar,
    required this.onToggleTrash,
    required this.onOpenThread,
    this.accountEmail,
    this.nextPageToken,
  });

  final bool connected;
  final _Mailbox mailbox;
  final int visibleCount;
  final String? accountEmail;
  final String query;
  final TextEditingController searchController;
  final List<EmailDraftSummary> drafts;
  final List<EmailThreadSummary> threads;
  final String? nextPageToken;
  final bool loadingMore;
  final String Function(DateTime?) formatTimestamp;
  final VoidCallback onConnect;
  final VoidCallback onDisconnect;
  final VoidCallback onSearch;
  final VoidCallback onRefresh;
  final VoidCallback onLoadMore;
  final bool smartInboxEnabled;
  final bool showSmartInboxToggle;
  final ValueChanged<bool> onToggleSmartInbox;
  final ValueChanged<EmailThreadSummary> onToggleStar;
  final ValueChanged<EmailThreadSummary> onToggleTrash;
  final ValueChanged<EmailThreadSummary> onOpenThread;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDrafts = mailbox == _Mailbox.drafts;

    return ListView(
      padding: const EdgeInsets.only(bottom: 96),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        color: const Color(0xFFD3E3FD),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Icon(mailbox.icon, color: const Color(0xFF0B57D0)),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            mailbox.label(context),
                            style: theme.textTheme.headlineSmall?.copyWith(
                              color: const Color(0xFF111827),
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            connected
                                ? (accountEmail ?? AppStrings.of(context).gmailConnected)
                                : AppStrings.of(context).connectGmailToLoadMail,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.bodyLarge?.copyWith(
                              color: const Color(0xFF334155),
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Text(
                      '$visibleCount',
                      style: theme.textTheme.titleLarge?.copyWith(
                        color: const Color(0xFF111827),
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: searchController,
                  enabled: connected,
                  textInputAction: TextInputAction.search,
                  onSubmitted: (_) => onSearch(),
                  decoration: InputDecoration(
                    hintText:
                        '${AppStrings.of(context).searchMailbox} ${mailbox.label(context)}',
                    prefixIcon: const Icon(Icons.search),
                    suffixIcon: query.isEmpty
                        ? null
                        : IconButton(
                            tooltip: AppStrings.of(context).clear,
                            onPressed: () {
                              searchController.clear();
                              onSearch();
                            },
                            icon: const Icon(Icons.close),
                          ),
                  ),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    FilledButton.icon(
                      onPressed: connected ? onRefresh : onConnect,
                      icon: Icon(connected ? Icons.refresh : Icons.link),
                      label: Text(
                        connected
                            ? AppStrings.of(context).refresh
                            : AppStrings.of(context).connectGmail,
                      ),
                    ),
                    if (connected)
                      OutlinedButton.icon(
                        onPressed: onDisconnect,
                        icon: const Icon(Icons.link_off),
                        label: Text(AppStrings.of(context).disconnect),
                      ),
                    if (connected && showSmartInboxToggle)
                      FilterChip(
                        selected: smartInboxEnabled,
                        onSelected: onToggleSmartInbox,
                        label: const Text('Smart Inbox'),
                        avatar: const Icon(Icons.auto_awesome, size: 18),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        if (!connected)
          _EmptyMailboxCard(
            icon: Icons.mail_outline,
            title: AppStrings.of(context).connectGmailToOpenMailbox,
            message: AppStrings.of(context).mailboxConnectionSubtitle,
          )
        else if (isDrafts && drafts.isEmpty)
          _EmptyMailboxCard(
            icon: Icons.drafts_outlined,
            title: AppStrings.of(context).noDraftsFound,
            message: query.isEmpty
                ? AppStrings.of(context).savedDraftsAppearHere
                : AppStrings.of(context).noDraftMatchesSearch,
          )
        else if (!isDrafts && threads.isEmpty)
          _EmptyMailboxCard(
            icon: Icons.search_off_outlined,
            title: AppStrings.of(context).noMailFound,
            message: query.isEmpty
                ? AppStrings.of(context).mailFolderEmpty
                : '${AppStrings.of(context).noThreadMatchesSearch} ${mailbox.label(context)}.',
          )
        else if (isDrafts)
          ...drafts.map(
            (draft) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: _DraftCard(draft: draft),
            ),
          )
        else
          ...threads.map(
            (thread) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: _ThreadCard(
                thread: thread,
                timestamp: formatTimestamp(thread.lastMessageAt),
                smartInboxEnabled: smartInboxEnabled,
                onToggleStar: () => onToggleStar(thread),
                onToggleTrash: () => onToggleTrash(thread),
                onTap: () => onOpenThread(thread),
              ),
            ),
          ),
        if (connected && !isDrafts && nextPageToken != null) ...[
          const SizedBox(height: 8),
          Center(
            child: OutlinedButton.icon(
              onPressed: loadingMore ? null : onLoadMore,
              icon: const Icon(Icons.expand_more),
              label: Text(
                loadingMore
                    ? AppStrings.of(context).loadingText
                    : AppStrings.of(context).loadMore,
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class _EmptyMailboxCard extends StatelessWidget {
  const _EmptyMailboxCard({
    required this.icon,
    required this.title,
    required this.message,
  });

  final IconData icon;
  final String title;
  final String message;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          children: [
            Icon(icon, size: 44, color: const Color(0xFF0B57D0)),
            const SizedBox(height: 14),
            Text(
              title,
              textAlign: TextAlign.center,
              style: theme.textTheme.titleMedium?.copyWith(
                color: const Color(0xFF111827),
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              message,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyLarge?.copyWith(
                color: const Color(0xFF334155),
                height: 1.45,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ErrorPanel extends StatelessWidget {
  const _ErrorPanel({
    required this.message,
    required this.onRetry,
  });

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Card(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.error_outline, size: 40, color: Color(0xFFB42318)),
                const SizedBox(height: 12),
                Text(
                  message,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyLarge?.copyWith(color: const Color(0xFF111827)),
                ),
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: onRetry,
                  child: Text(AppStrings.of(context).tryAgain),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ThreadCard extends StatelessWidget {
  const _ThreadCard({
    required this.thread,
    required this.timestamp,
    required this.smartInboxEnabled,
    required this.onToggleStar,
    required this.onToggleTrash,
    required this.onTap,
  });

  final EmailThreadSummary thread;
  final String timestamp;
  final bool smartInboxEnabled;
  final VoidCallback onToggleStar;
  final VoidCallback onToggleTrash;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final participants = thread.participants.join(', ');
    final priority = thread.triagePriority;
    final showPriority =
        smartInboxEnabled && priority != null && priority.trim().isNotEmpty;

    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: const Color(0xFFDBEAFE),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: const Icon(Icons.mail_outline, color: Color(0xFF1D4ED8)),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          thread.subject,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.titleMedium?.copyWith(
                            color: const Color(0xFF111827),
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          participants.isEmpty
                              ? AppStrings.of(context).noParticipants
                              : participants,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: const Color(0xFF1F2937),
                            fontSize: 16,
                          ),
                        ),
                        if (showPriority) ...[
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              _PriorityBadge(priority: priority!),
                              if ((thread.triageReason ?? '').isNotEmpty)
                                Text(
                                  thread.triageReason!,
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: const Color(0xFF475569),
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      if (timestamp.isNotEmpty)
                        Text(
                          timestamp,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: const Color(0xFF334155),
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF1F5F9),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          '${thread.messageCount} ${AppStrings.of(context).messagesShort}',
                          style: theme.textTheme.labelLarge?.copyWith(
                            color: const Color(0xFF111827),
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            tooltip: thread.isStarred ? 'Unstar' : 'Star',
                            onPressed: onToggleStar,
                            icon: Icon(
                              thread.isStarred ? Icons.star : Icons.star_border,
                              color: thread.isStarred
                                  ? const Color(0xFFEAB308)
                                  : const Color(0xFF64748B),
                            ),
                          ),
                          IconButton(
                            tooltip: thread.isInTrash ? 'Restore' : 'Move to trash',
                            onPressed: onToggleTrash,
                            icon: Icon(
                              thread.isInTrash ? Icons.restore_from_trash_outlined : Icons.delete_outline,
                              color: thread.isInTrash
                                  ? const Color(0xFF2563EB)
                                  : const Color(0xFFB91C1C),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Text(
                thread.snippet,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodyLarge?.copyWith(
                  color: const Color(0xFF111827),
                  height: 1.45,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PriorityBadge extends StatelessWidget {
  const _PriorityBadge({required this.priority});

  final String priority;

  @override
  Widget build(BuildContext context) {
    final normalized = priority.toLowerCase();
    final color = switch (normalized) {
      'high' => const Color(0xFFDC2626),
      'medium' => const Color(0xFFD97706),
      _ => const Color(0xFF2563EB),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        'Priority ${normalized[0].toUpperCase()}${normalized.substring(1)}',
        style: TextStyle(
          color: color,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}

class _DraftCard extends StatelessWidget {
  const _DraftCard({required this.draft});

  final EmailDraftSummary draft;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final preview = draft.body.trim().isNotEmpty ? draft.body.trim() : draft.snippet;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFF7ED),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: const Icon(Icons.edit_note_outlined, color: Color(0xFFC2410C)),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        draft.subject,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleMedium?.copyWith(
                          color: const Color(0xFF111827),
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        draft.to.isEmpty
                            ? AppStrings.of(context).noRecipientYet
                            : '${AppStrings.of(context).toLabel}: ${draft.to}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: const Color(0xFF1F2937),
                          fontSize: 16,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFEDD5),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    AppStrings.of(context).draft,
                    style: theme.textTheme.labelLarge?.copyWith(
                      color: const Color(0xFF7C2D12),
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
            if (preview.isNotEmpty) ...[
              const SizedBox(height: 14),
              Text(
                preview,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodyLarge?.copyWith(
                  color: const Color(0xFF111827),
                  height: 1.45,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
