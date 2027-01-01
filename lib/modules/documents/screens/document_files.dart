import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/files/file_tools.dart';
import '../../../core/format/dates.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/widgets/async_page.dart';
import '../../../core/widgets/common.dart';
import '../../../core/widgets/filters.dart';
import '../../../core/widgets/state_views.dart';
import '../data/document.dart';
import '../data/document_repository.dart';
import '../providers/document_providers.dart';

/// The files of a document. Only people who may edit it can add or remove.
class DocumentFiles extends ConsumerStatefulWidget {
  const DocumentFiles(this.document, {required this.canEdit, super.key});

  final DocumentRef document;
  final bool canEdit;

  @override
  ConsumerState<DocumentFiles> createState() => _DocumentFilesState();
}

enum _Source { camera, files }

class _DocumentFilesState extends ConsumerState<DocumentFiles>
    with AutomaticKeepAliveClientMixin {
  /// What is going on now, such as "Adding bill.pdf". One thing at a time.
  String? _busy;

  // Leaving the tab must not hide an upload that is still running.
  @override
  bool get wantKeepAlive => _busy != null;

  DocumentRepository get _repository => ref.read(documentRepositoryProvider);
  FileTools get _tools => ref.read(fileToolsProvider);

  Future<void> _do(String what, Future<String?> Function() work) async {
    if (_busy != null) return;
    setState(() => _busy = what);
    updateKeepAlive();
    String? message;
    try {
      message = await work();
    } on PlatformException catch (error) {
      message = error.code.contains('access_denied')
          ? 'Clayox may not use the camera. You can allow it in the settings '
                'of your phone.'
          : 'Your phone could not do this. Please try again.';
    } on Object catch (error) {
      final problem = ApiException.from(error);
      message = [problem.message, ...problem.fields.values].join(' ');
    }
    if (!mounted) return;
    setState(() => _busy = null);
    updateKeepAlive();
    if (message != null) showMessage(context, message);
  }

  Future<void> _add() async {
    final source = await pickFixed(
      context,
      title: 'Add a file',
      options: const {
        _Source.camera: 'Take a photo',
        _Source.files: 'Choose a file',
      },
    );
    if (source == null || !mounted) return;
    await _do('Adding the file', () async {
      final file = source == _Source.camera
          ? await _tools.takePhoto()
          : await _tools.chooseFile();
      if (file == null) return null;
      await _repository.addAttachment(widget.document, file.path, file.name);
      ref.read(documentChangesProvider.notifier).changed();
      return '${file.name} added.';
    });
  }

  Future<void> _open(Attachment file) => _do('Opening ${file.name}', () async {
    final bytes = await _repository.download(widget.document, file);
    if (!mounted) return null;
    if (file.isImage) {
      await Navigator.of(context, rootNavigator: true).push(
        MaterialPageRoute<void>(builder: (_) => _ImageScreen(file.name, bytes)),
      );
      return null;
    }
    return await _tools.open(bytes, file.name)
        ? null
        : 'No app on this phone can open this file. You can save it instead.';
  });

  Future<void> _save(Attachment file) => _do('Saving ${file.name}', () async {
    final bytes = await _repository.download(widget.document, file);
    return await _tools.save(bytes, file.name) ? '${file.name} saved.' : null;
  });

  Future<void> _remove(Attachment file) async {
    final sure = await confirm(
      context,
      title: 'Remove ${file.name}?',
      message:
          'Nobody can open it here any more. The history keeps a note that it '
          'was there.',
      action: 'Remove',
    );
    if (!sure || !mounted) return;
    await _do('Removing ${file.name}', () async {
      await _repository.removeAttachment(widget.document, file);
      ref.read(documentChangesProvider.notifier).changed();
      return 'File removed.';
    });
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final provider = attachmentsProvider(widget.document);
    return AsyncPage(
      value: ref.watch(provider),
      onRefresh: () => ref.refresh(provider.future),
      slivers: (files) => [
        SliverList.list(
          children: [
            if (_busy case final busy?) ...[
              Text('$busy …'),
              const SizedBox(height: 8),
              LinearProgressIndicator(semanticsLabel: busy),
              const SizedBox(height: 16),
            ],
            if (widget.canEdit) ...[
              OutlinedButton.icon(
                icon: const Icon(Icons.attach_file),
                label: const Text('Add a file'),
                onPressed: _busy == null ? _add : null,
              ),
              const SizedBox(height: 16),
            ],
            for (final file in files)
              Card(
                margin: const EdgeInsets.only(bottom: 8),
                child: ListTile(
                  leading: Icon(
                    file.isImage
                        ? Icons.image_outlined
                        : Icons.description_outlined,
                  ),
                  title: Text(file.name),
                  subtitle: Text(
                    '${file.sizeText} · ${file.addedBy} · '
                    '${formatDateTime(file.addedAt)}',
                  ),
                  enabled: _busy == null,
                  onTap: () => _open(file),
                  trailing: PopupMenuButton<VoidCallback>(
                    tooltip: 'More for ${file.name}',
                    enabled: _busy == null,
                    onSelected: (act) => act(),
                    itemBuilder: (_) => [
                      PopupMenuItem(
                        value: () => _save(file),
                        child: const Text('Save to this phone'),
                      ),
                      if (widget.canEdit)
                        PopupMenuItem(
                          value: () => _remove(file),
                          child: const Text('Remove'),
                        ),
                    ],
                  ),
                ),
              ),
          ],
        ),
        if (files.isEmpty)
          const SliverFillRemaining(
            hasScrollBody: false,
            child: MessageView(icon: Icons.attach_file, title: 'No files'),
          ),
      ],
    );
  }
}

class _ImageScreen extends StatelessWidget {
  const _ImageScreen(this.name, this.bytes);

  final String name;
  final Uint8List bytes;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(name)),
    body: SafeArea(
      child: InteractiveViewer(
        maxScale: 6,
        child: Center(
          child: Image.memory(
            bytes,
            semanticLabel: name,
            errorBuilder: (_, _, _) => const MessageView(
              icon: Icons.broken_image_outlined,
              title: 'This picture cannot be shown',
            ),
          ),
        ),
      ),
    ),
  );
}
