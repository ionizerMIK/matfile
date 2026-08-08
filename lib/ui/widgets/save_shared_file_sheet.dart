import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;
import 'package:provider/provider.dart';
import '../../core/icon_fonts/broken_icons.dart';
import '../../core/utils.dart';
import '../../models/file_item_model.dart';
import '../../providers/file_manager_provider.dart';
import '../../services/root_shizuku_service.dart';
import './file_action_dialogs.dart';
import './conflict_dialog.dart';

class SaveSharedFileBottomSheet extends StatefulWidget {
  final String sharedFilePath;

  const SaveSharedFileBottomSheet({
    super.key,
    required this.sharedFilePath,
  });

  @override
  State<SaveSharedFileBottomSheet> createState() => _SaveSharedFileBottomSheetState();
}

class _SaveSharedFileBottomSheetState extends State<SaveSharedFileBottomSheet> {
  late String _activeRootPath;
  late String _currentPath;
  bool _isLoading = true;
  List<FileItemModel> _folders = [];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final provider = context.read<FileManagerProvider>();
      String initialPath;
      if (provider.storageVolumes.isNotEmpty) {
        initialPath = provider.storageVolumes.first.path;
      } else {
        initialPath = '/storage/emulated/0';
      }
      setState(() {
        _activeRootPath = initialPath;
        _currentPath = initialPath;
      });
      _loadDirectory(initialPath);
    });
  }

  Future<void> _loadDirectory(String path) async {
    setState(() => _isLoading = true);

    try {
      final provider = context.read<FileManagerProvider>();
      final isRestricted = provider.isRestrictedPath(path);

      List<FileItemModel> folders = [];

      if (isRestricted) {
        final items = await RootShizukuService.listFiles(
          path,
          useRoot: provider.useRootMode,
          showHiddenFiles: provider.showHiddenFiles,
        );

        for (var item in items) {
          if (item.isDirectory) {
            folders.add(item);
          }
        }
      } else {
        final dir = Directory(path);
        if (await dir.exists()) {
          final entities = await dir.list().toList();
          final items = await Future.wait(entities.map((e) => FileItemModel.fromEntityAsync(e)));

          for (var item in items) {
            if (item.isDirectory) {
              folders.add(item);
            }
          }
        }
      }

      folders.sort((a, b) => FileUtils.compareNatural(a.name, b.name));

      if (mounted) {
        setState(() {
          _currentPath = path;
          _folders = folders;
          _isLoading = false;
        });
      }
    } catch (e) {
      debugPrint('Error loading directories for saving: $e');
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _goBack() async {
    final provider = context.read<FileManagerProvider>();
    bool isAtRoot = false;
    for (var vol in provider.storageVolumes) {
      if (_currentPath == vol.path) {
        isAtRoot = true;
        break;
      }
    }
    if (_currentPath == '/' || isAtRoot) {
      return;
    }
    final parent = p.dirname(_currentPath);
    await _loadDirectory(parent);
  }

  Future<void> _createFolder() async {
    final newFolderName = await FileActionDialogs.showTextInputDialog(
      context,
      title: 'Create Folder',
      hint: 'Enter folder name',
      actionText: 'Create',
    );
    if (newFolderName != null && newFolderName.isNotEmpty) {
      setState(() => _isLoading = true);
      try {
        final provider = context.read<FileManagerProvider>();
        final isRestricted = provider.isRestrictedPath(_currentPath);
        final targetPath = p.join(_currentPath, newFolderName);
        
        if (isRestricted) {
          await RootShizukuService.createFolder(
            _currentPath, 
            newFolderName, 
            useRoot: provider.useRootMode
          );
        } else {
          await Directory(targetPath).create();
        }
        
        await _loadDirectory(_currentPath);
      } catch (e) {
        debugPrint('Error creating folder in save sheet: $e');
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Error creating folder: $e')),
          );
        }
      } finally {
        if (mounted) {
          setState(() => _isLoading = false);
        }
      }
    }
  }

  void _showStorageVolumeModal(BuildContext context) {
    try {
      HapticFeedback.mediumImpact();
    } catch (_) {}

    final theme = Theme.of(context);
    final provider = context.read<FileManagerProvider>();

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) {
        return Container(
          decoration: BoxDecoration(
            color: theme.colorScheme.surface,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.15),
                blurRadius: 24,
                offset: const Offset(0, -4),
              ),
            ],
          ),
          child: SafeArea(
            child: SingleChildScrollView(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 16),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Container(
                        width: 38,
                        height: 4,
                        margin: const EdgeInsets.only(top: 4, bottom: 16),
                        decoration: BoxDecoration(
                          color: theme.colorScheme.onSurface.withOpacity(0.15),
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 8),
                      child: Text(
                        'Select Storage Drive',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                          fontSize: 18,
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    ...provider.storageVolumes.map((vol) {
                      final isSelected = _activeRootPath == vol.path;
                      return Card(
                        margin: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
                        color: isSelected ? theme.colorScheme.primaryContainer.withOpacity(0.4) : theme.colorScheme.surfaceVariant.withOpacity(0.3),
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                          side: BorderSide(
                            color: isSelected ? theme.colorScheme.primary : Colors.transparent,
                            width: 1.5,
                          ),
                        ),
                        child: ListTile(
                          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                          leading: Container(
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(
                              color: isSelected ? theme.colorScheme.primary : theme.colorScheme.primary.withOpacity(0.08),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Icon(
                              vol.isInternal ? Broken.folder_open : Icons.sd_storage_rounded,
                              color: isSelected ? theme.colorScheme.onPrimary : theme.colorScheme.primary,
                              size: 24,
                            ),
                          ),
                          title: Text(
                            vol.name,
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 15,
                              color: theme.colorScheme.onSurface,
                            ),
                          ),
                          subtitle: Text(
                            vol.path,
                            style: TextStyle(
                              fontSize: 12,
                              color: theme.colorScheme.onSurface.withOpacity(0.5),
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          trailing: isSelected 
                              ? Icon(Icons.check_circle, color: theme.colorScheme.primary, size: 24)
                              : null,
                          onTap: () {
                            Navigator.pop(ctx);
                            setState(() {
                              _activeRootPath = vol.path;
                            });
                            _loadDirectory(vol.path);
                          },
                        ),
                      );
                    }),
                    Card(
                      margin: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
                      color: _activeRootPath == '/' ? theme.colorScheme.primaryContainer.withOpacity(0.4) : theme.colorScheme.surfaceVariant.withOpacity(0.3),
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                        side: BorderSide(
                          color: _activeRootPath == '/' ? theme.colorScheme.primary : Colors.transparent,
                          width: 1.5,
                        ),
                      ),
                      child: ListTile(
                        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                        leading: Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: _activeRootPath == '/' ? theme.colorScheme.primary : theme.colorScheme.primary.withOpacity(0.08),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Icon(
                            Broken.cpu,
                            color: _activeRootPath == '/' ? theme.colorScheme.onPrimary : theme.colorScheme.primary,
                            size: 24,
                          ),
                        ),
                        title: Text(
                          'System Root',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 15,
                            color: theme.colorScheme.onSurface,
                          ),
                        ),
                        subtitle: Text(
                          '/',
                          style: TextStyle(
                            fontSize: 12,
                            color: theme.colorScheme.onSurface.withOpacity(0.5),
                          ),
                        ),
                        trailing: _activeRootPath == '/' 
                            ? Icon(Icons.check_circle, color: theme.colorScheme.primary, size: 24)
                            : null,
                        onTap: () {
                          Navigator.pop(ctx);
                          setState(() {
                            _activeRootPath = '/';
                          });
                          _loadDirectory('/');
                        },
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Future<void> _saveFile() async {
    final provider = context.read<FileManagerProvider>();
    final sourceFile = File(widget.sharedFilePath);
    if (!sourceFile.existsSync()) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Shared file does not exist.')),
      );
      return;
    }

    final fileName = p.basename(widget.sharedFilePath);
    final destPath = p.join(_currentPath, fileName);
    final destFile = File(destPath);

    setState(() => _isLoading = true);

    try {
      String targetPath = destPath;

      if (destFile.existsSync()) {
        final response = await ConflictDialog.show(
          context,
          fileName: fileName,
          sourceFile: sourceFile,
          destFile: destFile,
        );

        if (response == null || response.result == ConflictResult.cancel || response.result == ConflictResult.skip) {
          setState(() => _isLoading = false);
          return;
        }

        if (response.result == ConflictResult.overwrite) {
          targetPath = destPath;
        } else if (response.result == ConflictResult.keepBoth) {
          targetPath = _getLocalUniquePath(destPath);
        } else if (response.result == ConflictResult.rename) {
          final customName = response.customName ?? fileName;
          targetPath = _getLocalUniquePath(p.join(_currentPath, customName));
        }
      }

      final isRestricted = provider.isRestrictedPath(_currentPath);
      if (isRestricted) {
        await RootShizukuService.copyItem(
          sourceFile.path,
          targetPath,
          useRoot: provider.useRootMode,
        );
      } else {
        await sourceFile.copy(targetPath);
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Saved "${p.basename(targetPath)}" successfully!')),
        );
        Navigator.pop(context, true);
      }
    } catch (e) {
      debugPrint('Error saving shared file: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error saving file: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  String _getLocalUniquePath(String destPath) {
    if (!File(destPath).existsSync()) return destPath;
    int counter = 1;
    String parent = p.dirname(destPath);
    String ext = p.extension(destPath);
    String base = p.basenameWithoutExtension(destPath);
    while (true) {
      final candidate = p.join(parent, '$base ($counter)$ext');
      if (!File(candidate).existsSync()) {
        return candidate;
      }
      counter++;
    }
  }

  Widget _buildBreadcrumbs(BuildContext context) {
    final theme = Theme.of(context);
    final provider = context.read<FileManagerProvider>();

    String displayPath = _currentPath;
    String volumeName = 'Root';
    String volumePath = '/';

    for (var vol in provider.storageVolumes) {
      if (_currentPath.startsWith(vol.path)) {
        volumeName = vol.name;
        volumePath = vol.path;
        displayPath = _currentPath.substring(vol.path.length);
        if (displayPath.startsWith('/')) displayPath = displayPath.substring(1);
        break;
      }
    }

    final List<String> segments = displayPath.isEmpty ? [] : displayPath.split('/');
    final List<Widget> items = [];

    items.add(
      InkWell(
        onTap: () => _loadDirectory(volumePath),
        borderRadius: BorderRadius.circular(8),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
          child: Text(
            volumeName,
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: segments.isEmpty ? theme.colorScheme.primary : theme.colorScheme.onSurface.withOpacity(0.7),
            ),
          ),
        ),
      ),
    );

    String accumulatedPath = volumePath;
    for (int i = 0; i < segments.length; i++) {
      if (segments[i].isEmpty) continue;
      items.add(
        Icon(
          Icons.chevron_right_rounded,
          size: 16,
          color: theme.colorScheme.onSurface.withOpacity(0.4),
        ),
      );
      accumulatedPath = p.join(accumulatedPath, segments[i]);
      final isLast = i == segments.length - 1;
      final currentSegmentPath = accumulatedPath;

      items.add(
        InkWell(
          onTap: () => _loadDirectory(currentSegmentPath),
          borderRadius: BorderRadius.circular(8),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
            child: Text(
              segments[i],
              style: TextStyle(
                fontWeight: isLast ? FontWeight.bold : FontWeight.normal,
                color: isLast ? theme.colorScheme.primary : theme.colorScheme.onSurface.withOpacity(0.7),
              ),
            ),
          ),
        ),
      );
    }

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      physics: const BouncingScrollPhysics(),
      child: Row(children: items),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final provider = context.read<FileManagerProvider>();

    final filename = p.basename(widget.sharedFilePath);
    final file = File(widget.sharedFilePath);
    int sizeBytes = 0;
    try {
      sizeBytes = file.existsSync() ? file.lengthSync() : 0;
    } catch (_) {}
    final sizeString = FileUtils.formatBytes(sizeBytes, 2);
    final fileIcon = FileUtils.getIconForFile(widget.sharedFilePath);
    final iconColor = FileUtils.getColorForFile(widget.sharedFilePath, context);

    bool isAtRoot = false;
    for (var vol in provider.storageVolumes) {
      if (_currentPath == vol.path) {
        isAtRoot = true;
        break;
      }
    }
    final canGoBack = _currentPath != '/' && !isAtRoot;

    return Container(
      height: MediaQuery.of(context).size.height * 0.8,
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        children: [
          // Drag handle
          Center(
            child: Container(
              width: 40,
              height: 4,
              margin: const EdgeInsets.only(top: 12, bottom: 8),
              decoration: BoxDecoration(
                color: theme.colorScheme.onSurface.withOpacity(0.2),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          
          // Header title
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    'Save Shared File',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                      fontSize: 18,
                    ),
                  ),
                ),
                IconButton(
                  icon: const Icon(Broken.folder_add),
                  tooltip: 'Create Folder',
                  onPressed: _createFolder,
                ),
                IconButton(
                  icon: const Icon(Icons.sd_storage_rounded),
                  tooltip: 'Select Storage',
                  onPressed: () => _showStorageVolumeModal(context),
                ),
              ],
            ),
          ),

          // File Info Card
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: theme.colorScheme.surfaceVariant.withOpacity(0.3),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: theme.colorScheme.outline.withOpacity(0.1),
                ),
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: iconColor.withOpacity(0.12),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      fileIcon,
                      color: iconColor,
                      size: 28,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          filename,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                            fontSize: 15,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          sizeString,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurface.withOpacity(0.6),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 12),

          // Breadcrumbs Bar
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: theme.colorScheme.surfaceVariant.withOpacity(0.15),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  if (canGoBack) ...[
                    IconButton(
                      icon: const Icon(Broken.arrow_left_2, size: 20),
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(),
                      onPressed: _goBack,
                    ),
                    const SizedBox(width: 8),
                  ],
                  Expanded(child: _buildBreadcrumbs(context)),
                ],
              ),
            ),
          ),

          const Divider(height: 24, thickness: 0.5),

          // Directory Folder List
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _folders.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Broken.folder_open,
                              size: 48,
                              color: theme.colorScheme.onSurface.withOpacity(0.3),
                            ),
                            const SizedBox(height: 12),
                            Text(
                              'No sub-folders here',
                              style: TextStyle(
                                color: theme.colorScheme.onSurface.withOpacity(0.5),
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      )
                    : ListView.builder(
                        physics: const BouncingScrollPhysics(),
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        itemCount: _folders.length,
                        itemBuilder: (context, index) {
                          final item = _folders[index];
                          final fIcon = FileUtils.getFolderIcon(provider.folderIconOption);
                          final fColor = theme.colorScheme.primary;

                          return Card(
                            margin: const EdgeInsets.symmetric(vertical: 4),
                            color: theme.colorScheme.surfaceVariant.withOpacity(0.15),
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                              side: BorderSide(
                                color: theme.dividerColor.withOpacity(0.05),
                              ),
                            ),
                            child: InkWell(
                              onTap: () => _loadDirectory(item.path),
                              borderRadius: BorderRadius.circular(12),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                                child: Row(
                                  children: [
                                    Container(
                                      width: 40,
                                      height: 40,
                                      decoration: BoxDecoration(
                                        color: fColor.withOpacity(0.1),
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                      child: Icon(
                                        fIcon,
                                        color: fColor,
                                        size: 24,
                                      ),
                                    ),
                                    const SizedBox(width: 16),
                                    Expanded(
                                      child: Text(
                                        item.name,
                                        style: theme.textTheme.titleMedium?.copyWith(
                                          fontWeight: FontWeight.w600,
                                          fontSize: 15,
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                    Icon(
                                      Icons.chevron_right_rounded,
                                      color: theme.colorScheme.onSurface.withOpacity(0.4),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          );
                        },
                      ),
          ),

          // Footer action buttons
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            decoration: BoxDecoration(
              color: theme.colorScheme.surface,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.05),
                  blurRadius: 10,
                  offset: const Offset(0, -5),
                ),
              ],
            ),
            child: SafeArea(
              top: false,
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      onPressed: () => Navigator.pop(context),
                      child: const Text('Cancel'),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: theme.colorScheme.primary,
                        foregroundColor: theme.colorScheme.onPrimary,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                        elevation: 0,
                      ),
                      onPressed: _isLoading ? null : _saveFile,
                      child: const Text(
                        'Save Here',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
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
