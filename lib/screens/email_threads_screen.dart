import 'package:flutter/material.dart';

import '../net/api_client.dart';
import '../net/email_api.dart';
import '../ui/responsive.dart';
import 'email_thread_screen.dart';

class EmailThreadsScreen extends StatefulWidget {
  const EmailThreadsScreen({super.key});

  @override
  State<EmailThreadsScreen> createState() => _EmailThreadsScreenState();
}

class _EmailThreadsScreenState extends State<EmailThreadsScreen> {
  final _emailApi = EmailApi();

  bool _loading = true;
  String? _error;
  GmailStatus? _status;
  List<EmailThreadSummary> _threads = const [];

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
      final status = await _emailApi.getStatus();
      final page = status.connected
          ? await _emailApi.listThreads()
          : EmailThreadsPage(
              threads: const [],
              nextPageToken: null,
              resultSizeEstimate: 0,
            );
      if (!mounted) return;
      setState(() {
        _status = status;
        _threads = page.threads;
      });
    } on ApiException catch (e) {
      setState(() => _error = e.message);
    } catch (_) {
      setState(() => _error = 'Failed to load email assistant');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _showConnectDialog() async {
    try {
      final url = await _emailApi.getConnectUrl();
      if (!mounted) return;
      await showDialog<void>(
        context: context,
        builder: (context) {
          return AlertDialog(
            title: const Text('Connect Gmail'),
            content: SingleChildScrollView(
              child: SelectableText(
                'Open this URL in a browser, complete Gmail consent, then come back and tap Refresh.\n\n$url',
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Close'),
              ),
            ],
          );
        },
      );
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Failed to create Gmail connect link')));
    }
  }

  Future<void> _showComposeDialog() async {
    final subjectController = TextEditingController();
    final contextController = TextEditingController();
    EmailDraft? draft;
    String? error;
    var generating = false;

    await showDialog<void>(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            Future<void> generate() async {
              if (contextController.text.trim().isEmpty) {
                setModalState(() => error = 'Please describe the email you want to write');
                return;
              }
              setModalState(() {
                generating = true;
                error = null;
              });
              try {
                final result = await _emailApi.generateComposeDraft(
                  subject: subjectController.text.trim(),
                  context: contextController.text.trim(),
                );
                setModalState(() => draft = result);
              } on ApiException catch (e) {
                setModalState(() => error = e.message);
              } catch (_) {
                setModalState(() => error = 'Failed to generate draft');
              } finally {
                setModalState(() => generating = false);
              }
            }

            return AlertDialog(
              title: const Text('AI Compose'),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: subjectController,
                      decoration: const InputDecoration(
                        labelText: 'Subject',
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: contextController,
                      minLines: 4,
                      maxLines: 6,
                      decoration: const InputDecoration(
                        labelText: 'What should this email say?',
                      ),
                    ),
                    if (error != null) ...[
                      const SizedBox(height: 12),
                      Text(
                        error!,
                        style: TextStyle(color: Theme.of(context).colorScheme.error),
                      ),
                    ],
                    if (draft != null) ...[
                      const SizedBox(height: 12),
                      SelectableText(draft!.body),
                    ],
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: generating ? null : () => Navigator.of(context).pop(),
                  child: const Text('Close'),
                ),
                FilledButton(
                  onPressed: generating ? null : generate,
                  child: generating
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Text('Generate'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final maxW = Responsive.maxContentWidth(context);
    final connected = _status?.connected == true;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Email Assistant'),
        actions: [
          IconButton(
            onPressed: _loading ? null : _load,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      floatingActionButton: connected
          ? FloatingActionButton.extended(
              onPressed: _showComposeDialog,
              icon: const Icon(Icons.edit_outlined),
              label: const Text('Compose'),
            )
          : null,
      body: Center(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: maxW),
          child: _loading
              ? const Center(child: CircularProgressIndicator())
              : _error != null
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(_error!, textAlign: TextAlign.center),
                            const SizedBox(height: 12),
                            FilledButton(onPressed: _load, child: const Text('Try again')),
                          ],
                        ),
                      ),
                    )
                  : Column(
                      children: [
                        Padding(
                          padding: const EdgeInsets.all(12),
                          child: Card(
                            child: Padding(
                              padding: const EdgeInsets.all(16),
                              child: Row(
                                children: [
                                  CircleAvatar(
                                    child: Icon(connected ? Icons.mark_email_read : Icons.mail_outline),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          connected ? 'Gmail connected' : 'Connect Gmail to start',
                                          style: Theme.of(context).textTheme.titleMedium,
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          connected
                                              ? (_status?.email ?? 'Connected account')
                                              : 'This version reads Gmail threads and generates AI email drafts.',
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  FilledButton(
                                    onPressed: _showConnectDialog,
                                    child: Text(connected ? 'Reconnect' : 'Connect'),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        Expanded(
                          child: !connected
                              ? const Center(
                                  child: Padding(
                                    padding: EdgeInsets.all(24),
                                    child: Text(
                                      'After connecting Gmail, your recent threads will appear here.',
                                      textAlign: TextAlign.center,
                                    ),
                                  ),
                                )
                              : ListView.separated(
                                  padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                                  itemCount: _threads.length,
                                  separatorBuilder: (_, __) => const SizedBox(height: 10),
                                  itemBuilder: (context, index) {
                                    final thread = _threads[index];
                                    return Card(
                                      child: ListTile(
                                        contentPadding: const EdgeInsets.symmetric(
                                          horizontal: 16,
                                          vertical: 10,
                                        ),
                                        title: Text(thread.subject),
                                        subtitle: Text(
                                          '${thread.participants.join(' - ')}\n${thread.snippet}',
                                          maxLines: 3,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                        trailing: Column(
                                          mainAxisAlignment: MainAxisAlignment.center,
                                          crossAxisAlignment: CrossAxisAlignment.end,
                                          children: [
                                            Text('${thread.messageCount} msgs'),
                                            if (thread.lastMessageAt != null)
                                              Text(
                                                thread.lastMessageAt!.toLocal().toString().split('.').first,
                                                style: Theme.of(context).textTheme.bodySmall,
                                              ),
                                          ],
                                        ),
                                        onTap: () {
                                          Navigator.of(context).push(
                                            MaterialPageRoute(
                                              builder: (_) => EmailThreadScreen(threadId: thread.id),
                                            ),
                                          );
                                        },
                                      ),
                                    );
                                  },
                                ),
                        ),
                      ],
                    ),
        ),
      ),
    );
  }
}
