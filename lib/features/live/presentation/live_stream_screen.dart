import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/providers/firebase_providers.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_widgets.dart';

class LiveStreamScreen extends ConsumerWidget {
  const LiveStreamScreen({this.teacherMode = false, super.key});

  final bool teacherMode;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final firestore = ref.watch(firestoreProvider);
    final uid = ref.watch(firebaseAuthProvider).currentUser?.uid;
    var streamQuery = firestore
        .collection('live_streams')
        .where('isLive', isEqualTo: true);
    if (teacherMode && uid != null) {
      streamQuery = firestore
          .collection('live_streams')
          .where('teacherId', isEqualTo: uid);
    }
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(teacherMode ? 'Manage live streams' : 'Live streams'),
      ),
      floatingActionButton: teacherMode
          ? FloatingActionButton.extended(
              onPressed: () => _createStream(context, ref),
              icon: const Icon(Icons.add_rounded),
              label: const Text('Add stream'),
            )
          : null,
      body: ResponsiveContent(
        child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: streamQuery.snapshots(),
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return const EmptyStateView(
                icon: Icons.wifi_off_rounded,
                title: 'Streams unavailable',
                message: 'Live streams could not be loaded.',
              );
            }
            if (!snapshot.hasData) {
              return const Center(child: CircularProgressIndicator());
            }
            if (snapshot.data!.docs.isEmpty) {
              return EmptyStateView(
                icon: Icons.live_tv_rounded,
                title: teacherMode
                    ? 'No live streams yet'
                    : 'No live streams right now',
                message: teacherMode
                    ? 'Create a live stream announcement for your students.'
                    : 'Check back soon when a teacher starts a live class.',
                action: teacherMode
                    ? GradientPillButton(
                        label: 'Add stream',
                        leadingIcon: Icons.add_rounded,
                        height: 46,
                        onPressed: () => _createStream(context, ref),
                      )
                    : null,
              );
            }
            return ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
              itemCount: snapshot.data!.docs.length,
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (context, index) {
                final document = snapshot.data!.docs[index];
                final data = document.data();
                final title = data['title'] as String? ?? 'Live class';
                final url = data['youtubeUrl'] as String? ?? '';
                final isLive = data['isLive'] as bool? ?? false;

                return ModernPanelCard(
                  onTap: !isLive || url.isEmpty
                      ? null
                      : () async {
                          final uri = Uri.tryParse(url);
                          if (uri != null) {
                            await launchUrl(
                              uri,
                              mode: LaunchMode.externalApplication,
                            );
                          }
                        },
                  padding: EdgeInsets.fromLTRB(
                    14,
                    14,
                    teacherMode ? 6 : 14,
                    14,
                  ),
                  child: Row(
                    children: [
                      GradientIconBadge(
                        icon: isLive
                            ? Icons.live_tv_rounded
                            : Icons.schedule_rounded,
                        colors: isLive
                            ? const [Color(0xFFE11D48), Color(0xFFF43F5E)]
                            : const [Color(0xFF64748B), Color(0xFF94A3B8)],
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            StatusPill(
                              label: isLive ? 'LIVE NOW' : 'Offline',
                              icon: isLive ? Icons.circle : Icons.pause_rounded,
                              backgroundColor: isLive
                                  ? AppColors.liveRedBg
                                  : const Color(0xFFECEFF6),
                              foregroundColor: isLive
                                  ? AppColors.liveRed
                                  : AppColors.mutedInk,
                            ),
                            const SizedBox(height: 6),
                            Text(
                              title,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: AppColors.headingInk,
                                fontSize: 15.5,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              teacherMode
                                  ? (isLive
                                        ? 'Tap to open YouTube Live'
                                        : 'Scheduled / offline')
                                  : 'Tap to open YouTube Live',
                              style: const TextStyle(
                                color: AppColors.mutedInk,
                                fontSize: 12.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (teacherMode)
                        PopupMenuButton<String>(
                          onSelected: (action) async {
                            if (action == 'toggle') {
                              await document.reference.update({
                                'isLive': !isLive,
                                'updatedAt': FieldValue.serverTimestamp(),
                              });
                            } else if (action == 'edit') {
                              await _editStream(context, ref, document);
                            } else if (action == 'delete') {
                              await _deleteStream(context, document);
                            }
                          },
                          itemBuilder: (_) => [
                            PopupMenuItem(
                              value: 'toggle',
                              child: Text(isLive ? 'Set offline' : 'Set live'),
                            ),
                            const PopupMenuItem(
                              value: 'edit',
                              child: Text('Edit'),
                            ),
                            const PopupMenuItem(
                              value: 'delete',
                              child: Text('Delete'),
                            ),
                          ],
                        )
                      else
                        const SoftIconBadge(
                          icon: Icons.open_in_new_rounded,
                          size: 36,
                          iconSize: 18,
                          radius: 11,
                          backgroundColor: AppColors.liveRedBg,
                          iconColor: AppColors.liveRed,
                        ),
                    ],
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }

  Future<void> _createStream(BuildContext context, WidgetRef ref) async {
    final draft = await showDialog<_LiveStreamDraft>(
      context: context,
      builder: (_) => const _LiveStreamEditorDialog(),
    );
    if (draft == null) return;
    final uid = ref.read(firebaseAuthProvider).currentUser?.uid;
    if (uid == null) return;
    await ref.read(firestoreProvider).collection('live_streams').add({
      'teacherId': uid,
      'title': draft.title,
      'youtubeUrl': draft.youtubeUrl,
      'isLive': draft.isLive,
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> _editStream(
    BuildContext context,
    WidgetRef ref,
    QueryDocumentSnapshot<Map<String, dynamic>> document,
  ) async {
    final data = document.data();
    final draft = await showDialog<_LiveStreamDraft>(
      context: context,
      builder: (_) => _LiveStreamEditorDialog(
        title: data['title'] as String?,
        youtubeUrl: data['youtubeUrl'] as String?,
        isLive: data['isLive'] as bool? ?? false,
      ),
    );
    if (draft == null) return;
    await document.reference.update({
      'title': draft.title,
      'youtubeUrl': draft.youtubeUrl,
      'isLive': draft.isLive,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> _deleteStream(
    BuildContext context,
    QueryDocumentSnapshot<Map<String, dynamic>> document,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Delete live stream?'),
        content: const Text('This stream announcement will be removed.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed == true) await document.reference.delete();
  }
}

class _LiveStreamDraft {
  const _LiveStreamDraft({
    required this.title,
    required this.youtubeUrl,
    required this.isLive,
  });

  final String title;
  final String youtubeUrl;
  final bool isLive;
}

class _LiveStreamEditorDialog extends StatefulWidget {
  const _LiveStreamEditorDialog({
    this.title,
    this.youtubeUrl,
    this.isLive = false,
  });

  final String? title;
  final String? youtubeUrl;
  final bool isLive;

  @override
  State<_LiveStreamEditorDialog> createState() =>
      _LiveStreamEditorDialogState();
}

class _LiveStreamEditorDialogState extends State<_LiveStreamEditorDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _title;
  late final TextEditingController _youtubeUrl;
  late bool _isLive;

  @override
  void initState() {
    super.initState();
    _title = TextEditingController(text: widget.title ?? '');
    _youtubeUrl = TextEditingController(text: widget.youtubeUrl ?? '');
    _isLive = widget.isLive;
  }

  @override
  void dispose() {
    _title.dispose();
    _youtubeUrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Live stream'),
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextFormField(
              controller: _title,
              decoration: const InputDecoration(labelText: 'Title'),
              validator: (value) =>
                  value == null || value.trim().isEmpty ? 'Required' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _youtubeUrl,
              decoration: const InputDecoration(labelText: 'YouTube Live URL'),
              keyboardType: TextInputType.url,
              validator: (value) {
                final uri = Uri.tryParse(value?.trim() ?? '');
                return uri == null ||
                        !uri.hasAuthority ||
                        (uri.scheme != 'https' && uri.scheme != 'http')
                    ? 'Enter a valid http(s) URL'
                    : null;
              },
            ),
            const SizedBox(height: 8),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Live now'),
              value: _isLive,
              onChanged: (value) => setState(() => _isLive = value),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(onPressed: _submit, child: const Text('Save')),
      ],
    );
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    Navigator.pop(
      context,
      _LiveStreamDraft(
        title: _title.text.trim(),
        youtubeUrl: _youtubeUrl.text.trim(),
        isLive: _isLive,
      ),
    );
  }
}
