import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/icon_fonts/broken_icons.dart';
import '../../models/clipboard_entry.dart';
import '../../providers/file_manager_provider.dart';
import 'file_operation_progress_dialog.dart';

class ClipboardStackSheet extends StatelessWidget {
  const ClipboardStackSheet({super.key});

  static Future<void> show(BuildContext context) {
    return showModalBottomSheet<void>(
      context: context,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      isScrollControlled: true,
      builder: (context) => const ClipboardStackSheet(),
    );
  }

  Future<void> _pasteAll(BuildContext context, FileManagerProvider provider) async {
    final count = provider.clipboardStackCount;
    if (count == 0) return;
    FileOperationProgressDialog.show(context, provider);
    await provider.pasteAll(context);
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Pasted all $count clipboard entr${count == 1 ? 'y' : 'ies'}'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final provider = context.watch<FileManagerProvider>();
    final entries = provider.clipboardStack;

    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.72,
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: colorScheme.primaryContainer,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Icon(
                      Broken.clipboard,
                      color: colorScheme.onPrimaryContainer,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Clipboard Stack',
                          style: theme.textTheme.titleLarge
                              ?.copyWith(fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          entries.isEmpty
                              ? 'Nothing waiting — copy or cut files to add'
                              : '${entries.length} entr${entries.length == 1 ? 'y' : 'ies'} · tap one to make it active',
                          style: theme.textTheme.bodySmall
                              ?.copyWith(color: colorScheme.onSurfaceVariant),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Flexible(
                child: entries.isEmpty
                    ? Padding(
                        padding: const EdgeInsets.symmetric(vertical: 32),
                        child: Center(
                          child: Column(
                            children: [
                              Icon(
                                Broken.clipboard_close,
                                size: 44,
                                color: colorScheme.onSurfaceVariant
                                    .withOpacity(0.4),
                              ),
                              const SizedBox(height: 10),
                              Text(
                                'Clipboard stack is empty',
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  color: colorScheme.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ),
                      )
                    : ListView.separated(
                        shrinkWrap: true,
                        itemCount: entries.length,
                        separatorBuilder: (context, index) =>
                            const SizedBox(height: 8),
                        itemBuilder: (context, index) {
                          final entry = entries[index];
                          return _ClipboardEntryTile(
                            entry: entry,
                            isActive: index == 0,
                          );
                        },
                      ),
              ),
              if (entries.isNotEmpty) ...[
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: () => _pasteAll(context, provider),
                        icon: const Icon(Broken.clipboard_export, size: 18),
                        label: Text('Paste All (${entries.length})'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    OutlinedButton.icon(
                      onPressed: () => provider.clearAllClipboard(),
                      icon: const Icon(Broken.trash, size: 18),
                      label: const Text('Clear All'),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _ClipboardEntryTile extends StatelessWidget {
  final ClipboardEntry entry;
  final bool isActive;

  const _ClipboardEntryTile({
    required this.entry,
    required this.isActive,
  });

  IconData get _icon {
    if (entry.isRemote) return Broken.cloud;
    if (entry.sourceArchive != null) return Broken.archive;
    return entry.isCut ? Broken.scissor : Broken.document_copy;
  }

  Color _iconColor(ColorScheme colorScheme) {
    if (entry.isRemote) return Colors.blueAccent;
    if (entry.sourceArchive != null) return Colors.brown;
    return entry.isCut ? Colors.orangeAccent : colorScheme.primary;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final provider = context.read<FileManagerProvider>();

    return Material(
      color: isActive
          ? colorScheme.secondaryContainer.withOpacity(0.45)
          : Colors.transparent,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () => provider.setActiveClipboardEntry(entry),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(10, 10, 4, 10),
          child: Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: _iconColor(colorScheme).withOpacity(isActive ? 0.2 : 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  _icon,
                  color: _iconColor(colorScheme),
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            entry.title,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.titleSmall
                                ?.copyWith(fontWeight: FontWeight.w600),
                          ),
                        ),
                        if (isActive) ...[
                          const SizedBox(width: 6),
                          Icon(
                            Broken.verify,
                            size: 16,
                            color: colorScheme.primary,
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${entry.isCut ? 'Cut' : 'Copy'} · ${entry.itemCount} '
                      'item${entry.itemCount == 1 ? '' : 's'}',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: entry.isCut
                            ? Colors.orangeAccent
                            : colorScheme.onSurfaceVariant,
                        fontWeight:
                            entry.isCut ? FontWeight.w600 : FontWeight.w400,
                      ),
                    ),
                    Text(
                      entry.sourceDescription,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall
                          ?.copyWith(color: colorScheme.onSurfaceVariant),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Paste here',
                icon: Icon(
                  Broken.clipboard_import,
                  color: colorScheme.primary,
                ),
                onPressed: () async {
                  provider.setActiveClipboardEntry(entry);
                  FileOperationProgressDialog.show(context, provider);
                  await provider.pasteFile(context, clearAfterPaste: true);
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('Pasted "${entry.title}"'),
                        behavior: SnackBarBehavior.floating,
                      ),
                    );
                  }
                },
              ),
              IconButton(
                tooltip: 'Remove',
                icon: Icon(
                  Broken.close_circle,
                  color: colorScheme.onSurfaceVariant,
                ),
                onPressed: () => provider.removeClipboardEntry(entry),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
