import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter_avif/flutter_avif.dart';
import 'nfile_icon.dart';
import '../../models/file_item_model.dart';
import '../../core/utils.dart';
import '../../core/icon_fonts/broken_icons.dart';
import '../../services/pin_service.dart';
import '../../services/app_manager_service.dart';
import '../../providers/media_provider.dart';
import '../../providers/file_manager_provider.dart';
import 'package:flutter_slidable/flutter_slidable.dart';

class FileItem extends StatefulWidget {
  final FileItemModel file;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;
  final VoidCallback? onIconTap;
  final Function(String) onAction;
  final bool isSelected;
  final double iconScale;
  final double itemPaddingMultiplier;
  final bool showShowInLocationOption;

  const FileItem({
    super.key,
    required this.file,
    required this.onTap,
    this.onLongPress,
    this.onIconTap,
    required this.onAction,
    this.isSelected = false,
    this.iconScale = 1.0,
    this.itemPaddingMultiplier = 1.0,
    this.showShowInLocationOption = false,
  });

  @override
  State<FileItem> createState() => _FileItemState();
}

class _FileItemState extends State<FileItem> with SingleTickerProviderStateMixin {
  late final SlidableController _slidableController;
  final ValueNotifier<int> _selectedActionIndex = ValueNotifier<int>(-1);

  @override
  void initState() {
    super.initState();
    _slidableController = SlidableController(this);
    _slidableController.animation.addListener(_onSlidableAnimationChanged);
  }

  @override
  void dispose() {
    _slidableController.animation.removeListener(_onSlidableAnimationChanged);
    _slidableController.dispose();
    _selectedActionIndex.dispose();
    super.dispose();
  }

  void _onSlidableAnimationChanged() {
    final ratio = _slidableController.animation.value.abs();
    final type = _slidableController.actionPaneType.value;
    if (type == ActionPaneType.none || ratio < 0.15) {
      if (_selectedActionIndex.value != -1) {
        _selectedActionIndex.value = -1;
      }
    } else {
      int index = -1;
      if (type == ActionPaneType.start) {
        if (ratio >= 0.15 && ratio < 0.28) {
          index = 0;
        } else if (ratio >= 0.28 && ratio < 0.41) {
          index = 1;
        } else if (ratio >= 0.41) {
          index = 2;
        }
      } else if (type == ActionPaneType.end) {
        if (ratio >= 0.15 && ratio < 0.28) {
          index = 2;
        } else if (ratio >= 0.28 && ratio < 0.41) {
          index = 1;
        } else if (ratio >= 0.41) {
          index = 0;
        }
      }
      if (_selectedActionIndex.value != index) {
        _selectedActionIndex.value = index;
      }
    }
  }

  void _handlePointerUpOrCancel() {
    final enableSwipeToExecute = context.read<FileManagerProvider>().enableSwipeToExecute;
    if (!enableSwipeToExecute) return;

    final selectedIndex = _selectedActionIndex.value;
    final type = _slidableController.actionPaneType.value;

    if (selectedIndex != -1 && type != ActionPaneType.none) {
      String action = '';
      if (type == ActionPaneType.start) {
        if (selectedIndex == 0) action = 'copy';
        else if (selectedIndex == 1) action = 'cut';
        else if (selectedIndex == 2) action = 'share';
      } else if (type == ActionPaneType.end) {
        if (selectedIndex == 0) action = 'rename';
        else if (selectedIndex == 1) {
          final isArchive = FileUtils.isArchive(widget.file.path);
          action = isArchive ? 'extract' : 'archive';
        }
        else if (selectedIndex == 2) action = 'delete';
      }

      if (action.isNotEmpty) {
        widget.onAction(action);
      }

      _slidableController.close();
      _selectedActionIndex.value = -1;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final iconColor = FileUtils.getColorForFile(widget.file.path, context);
    final isArchive = FileUtils.isArchive(widget.file.path);
    final isHighlighted = context.select<FileManagerProvider, bool>(
      (p) => p.forceHighlightedPaths.contains(widget.file.path) || (p.enableFolderHighlight && p.highlightedPaths.contains(widget.file.path)),
    );

    final cardMargin = EdgeInsets.symmetric(
      horizontal: (16 * widget.itemPaddingMultiplier).clamp(4.0, 32.0),
      vertical: (4 * widget.itemPaddingMultiplier).clamp(1.0, 16.0),
    );

    final child = Card(
      margin: cardMargin,
      color: widget.isSelected ? theme.colorScheme.primaryContainer.withOpacity(0.4) : theme.colorScheme.surface,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(
          color: widget.isSelected ? theme.colorScheme.primary : theme.dividerColor.withOpacity(0.1),
          width: widget.isSelected ? 1.5 : 1.0,
        ),
      ),
      child: InkWell(
        onTap: widget.onTap,
        onLongPress: widget.onLongPress,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: EdgeInsets.all((12.0 * widget.itemPaddingMultiplier).clamp(4.0, 24.0)),
          child: Row(
            children: [
              GestureDetector(
                onTap: widget.onIconTap ?? widget.onLongPress,
                child: Container(
                  width: 48 * widget.iconScale,
                  height: 48 * widget.iconScale,
                  decoration: BoxDecoration(
                    color: widget.isSelected ? theme.colorScheme.primary : iconColor.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: MediaThumbnail(
                      file: widget.file,
                      iconScale: widget.iconScale,
                      isSelected: widget.isSelected,
                      iconColor: iconColor,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        if (PinService.isPinned(widget.file.path)) ...[
                          Icon(
                            Icons.push_pin_rounded,
                            size: 14 * (1 + (widget.iconScale - 1) * 0.3),
                            color: Colors.orange,
                          ),
                          const SizedBox(width: 6),
                        ],
                        Expanded(
                          child: Text(
                            widget.file.name,
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w600,
                              fontSize: 15 * (1 + (widget.iconScale - 1) * 0.3),
                            ),
                            maxLines: context.select<FileManagerProvider, bool>((p) => p.adaptiveMultiLineNames) ? 3 : 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Consumer<FileManagerProvider>(
                      builder: (context, provider, _) {
                        return Row(
                          children: [
                            if (!provider.hideTimeAndDate) ...[
                              Text(
                                FileUtils.formatDate(widget.file.modified, use24Hour: provider.use24HourFormat),
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: theme.textTheme.bodySmall?.color?.withOpacity(0.6),
                                ),
                              ),
                              const SizedBox(width: 12),
                            ],
                            Text(
                              FileUtils.formatBytes(widget.file.size, 2),
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: theme.textTheme.bodySmall?.color?.withOpacity(0.6),
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                  ],
                ),
              ),
              _TrailingInfoWidget(
                isFolder: false,
                item: widget.file,
                iconScale: widget.iconScale,
              ),
            ],
          ),
        ),
      ),
    );

    final enableSwipeActions = context.select<FileManagerProvider, bool>((p) => p.enableSwipeActions);
    final enableSwipeToExecute = context.select<FileManagerProvider, bool>((p) => p.enableSwipeToExecute);
    final isSelectionMode = context.select<FileManagerProvider, bool>((p) => p.isSelectionMode);
    final enableSwipe = enableSwipeActions && !isSelectionMode;

    final innerWidget = Stack(
      children: [
        child,
        Positioned.fill(
          child: IgnorePointer(
            child: AnimatedOpacity(
              duration: const Duration(milliseconds: 500),
              opacity: isHighlighted ? 1.0 : 0.0,
              child: Container(
                margin: cardMargin,
                decoration: BoxDecoration(
                  color: theme.colorScheme.primary.withOpacity(0.06),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: theme.colorScheme.primary.withOpacity(0.25),
                    width: 1.5,
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );

    if (!enableSwipe) return innerWidget;

    final verticalPadding = cardMargin.vertical / 2;

    return Listener(
      onPointerUp: (_) => _handlePointerUpOrCancel(),
      onPointerCancel: (_) => _handlePointerUpOrCancel(),
      child: Slidable(
        key: ValueKey(widget.file.path),
        controller: _slidableController,
        startActionPane: ActionPane(
          motion: const BehindMotion(),
          extentRatio: 0.55,
          children: [
            const SizedBox(width: 8),
            Expanded(
              child: Padding(
                padding: EdgeInsets.only(top: verticalPadding, bottom: verticalPadding),
                child: ValueListenableBuilder<int>(
                  valueListenable: _selectedActionIndex,
                  builder: (context, selectedIndex, _) {
                    final isSelected = selectedIndex == 0;
                    final isAnySelected = selectedIndex != -1;
                    return ThresholdSlidableAction(
                      onPressed: () => widget.onAction('copy'),
                      backgroundColor: theme.colorScheme.primary.withOpacity(0.12),
                      foregroundColor: theme.colorScheme.primary,
                      icon: Broken.document_copy,
                      label: 'Copy',
                      borderRadius: BorderRadius.circular(12),
                      isSelected: enableSwipeToExecute && isSelected,
                      isAnySelected: enableSwipeToExecute && isAnySelected,
                    );
                  },
                ),
              ),
            ),
            const SizedBox(width: 6),
            Expanded(
              child: Padding(
                padding: EdgeInsets.only(top: verticalPadding, bottom: verticalPadding),
                child: ValueListenableBuilder<int>(
                  valueListenable: _selectedActionIndex,
                  builder: (context, selectedIndex, _) {
                    final isSelected = selectedIndex == 1;
                    final isAnySelected = selectedIndex != -1;
                    return ThresholdSlidableAction(
                      onPressed: () => widget.onAction('cut'),
                      backgroundColor: Colors.orange.withOpacity(0.12),
                      foregroundColor: Colors.orange,
                      icon: Broken.scissor,
                      label: 'Cut',
                      borderRadius: BorderRadius.circular(12),
                      isSelected: enableSwipeToExecute && isSelected,
                      isAnySelected: enableSwipeToExecute && isAnySelected,
                    );
                  },
                ),
              ),
            ),
            const SizedBox(width: 6),
            Expanded(
              child: Padding(
                padding: EdgeInsets.only(top: verticalPadding, bottom: verticalPadding),
                child: ValueListenableBuilder<int>(
                  valueListenable: _selectedActionIndex,
                  builder: (context, selectedIndex, _) {
                    final isSelected = selectedIndex == 2;
                    final isAnySelected = selectedIndex != -1;
                    return ThresholdSlidableAction(
                      onPressed: () => widget.onAction('share'),
                      backgroundColor: Colors.teal.withOpacity(0.12),
                      foregroundColor: Colors.teal,
                      icon: Icons.share_rounded,
                      label: 'Share',
                      borderRadius: BorderRadius.circular(12),
                      isSelected: enableSwipeToExecute && isSelected,
                      isAnySelected: enableSwipeToExecute && isAnySelected,
                    );
                  },
                ),
              ),
            ),
            const SizedBox(width: 8),
          ],
        ),
        endActionPane: ActionPane(
          motion: const BehindMotion(),
          extentRatio: 0.55,
          children: [
            const SizedBox(width: 8),
            Expanded(
              child: Padding(
                padding: EdgeInsets.only(top: verticalPadding, bottom: verticalPadding),
                child: ValueListenableBuilder<int>(
                  valueListenable: _selectedActionIndex,
                  builder: (context, selectedIndex, _) {
                    final isSelected = selectedIndex == 0;
                    final isAnySelected = selectedIndex != -1;
                    return ThresholdSlidableAction(
                      onPressed: () => widget.onAction('rename'),
                      backgroundColor: Colors.blue.withOpacity(0.12),
                      foregroundColor: Colors.blue,
                      icon: Broken.edit,
                      label: 'Rename',
                      borderRadius: BorderRadius.circular(12),
                      isSelected: enableSwipeToExecute && isSelected,
                      isAnySelected: enableSwipeToExecute && isAnySelected,
                    );
                  },
                ),
              ),
            ),
            const SizedBox(width: 6),
            Expanded(
              child: Padding(
                padding: EdgeInsets.only(top: verticalPadding, bottom: verticalPadding),
                child: ValueListenableBuilder<int>(
                  valueListenable: _selectedActionIndex,
                  builder: (context, selectedIndex, _) {
                    final isSelected = selectedIndex == 1;
                    final isAnySelected = selectedIndex != -1;
                    return ThresholdSlidableAction(
                      onPressed: () => widget.onAction(isArchive ? 'extract' : 'archive'),
                      backgroundColor: Colors.purple.withOpacity(0.12),
                      foregroundColor: Colors.purple,
                      icon: isArchive ? Broken.archive : Broken.box_add,
                      label: isArchive ? 'Extract' : 'Archive',
                      borderRadius: BorderRadius.circular(12),
                      isSelected: enableSwipeToExecute && isSelected,
                      isAnySelected: enableSwipeToExecute && isAnySelected,
                    );
                  },
                ),
              ),
            ),
            const SizedBox(width: 6),
            Expanded(
              child: Padding(
                padding: EdgeInsets.only(top: verticalPadding, bottom: verticalPadding),
                child: ValueListenableBuilder<int>(
                  valueListenable: _selectedActionIndex,
                  builder: (context, selectedIndex, _) {
                    final isSelected = selectedIndex == 2;
                    final isAnySelected = selectedIndex != -1;
                    return ThresholdSlidableAction(
                      onPressed: () => widget.onAction('delete'),
                      backgroundColor: Colors.redAccent.withOpacity(0.12),
                      foregroundColor: Colors.redAccent,
                      icon: Broken.trash,
                      label: 'Delete',
                      borderRadius: BorderRadius.circular(12),
                      isSelected: enableSwipeToExecute && isSelected,
                      isAnySelected: enableSwipeToExecute && isAnySelected,
                    );
                  },
                ),
              ),
            ),
            const SizedBox(width: 8),
          ],
        ),
        child: innerWidget,
      ),
    );
  }
}

class MediaThumbnail extends StatefulWidget {
  final FileItemModel file;
  final double iconScale;
  final bool isSelected;
  final Color iconColor;

  const MediaThumbnail({
    required this.file,
    required this.iconScale,
    required this.isSelected,
    required this.iconColor,
  });

  @override
  State<MediaThumbnail> createState() => _MediaThumbnailState();
}

class _MediaThumbnailState extends State<MediaThumbnail> {
  static final Map<String, Uint8List?> _apkIconCache = {};
  Uint8List? _videoThumb;
  Uint8List? _apkIcon;

  @override
  void initState() {
    super.initState();
    final lowerPath = widget.file.path.toLowerCase();
    if (FileUtils.isVideo(widget.file.path)) {
      _loadVideoThumb();
    } else if (lowerPath.endsWith('.apk') || lowerPath.endsWith('.xapk') || lowerPath.endsWith('.apks') || lowerPath.endsWith('.apkm')) {
      _loadApkIcon();
    }
  }

  @override
  void didUpdateWidget(covariant MediaThumbnail oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.file.path != oldWidget.file.path) {
      setState(() {
        _videoThumb = null;
        _apkIcon = null;
      });
      final lowerPath = widget.file.path.toLowerCase();
      if (FileUtils.isVideo(widget.file.path)) {
        _loadVideoThumb();
      } else if (lowerPath.endsWith('.apk') || lowerPath.endsWith('.xapk') || lowerPath.endsWith('.apks') || lowerPath.endsWith('.apkm')) {
        _loadApkIcon();
      }
    }
  }

  Future<void> _loadApkIcon() async {
    final path = widget.file.path;
    if (_apkIconCache.containsKey(path)) {
      final cachedIcon = _apkIconCache[path];
      if (mounted && cachedIcon != null) {
        setState(() {
          _apkIcon = cachedIcon;
        });
      }
      return;
    }
    try {
      final iconBytes = await AppManagerService.getApkIcon(path);
      _apkIconCache[path] = iconBytes;
      if (mounted && iconBytes != null) {
        setState(() {
          _apkIcon = iconBytes;
        });
      }
    } catch (_) {}
  }


  Future<void> _loadVideoThumb() async {
    if (!mounted) return;
    try {
      final mediaProvider = context.read<MediaProvider>();
      final nameLower = widget.file.name.toLowerCase();
      var match = mediaProvider.videoNameMap[nameLower];
      
      if (match == null) {
        final extIndex = nameLower.lastIndexOf('.');
        if (extIndex != -1) {
          final baseName = nameLower.substring(0, extIndex);
          match = mediaProvider.videoNameMap[baseName];
        }
      }

      if (match != null) {
        final thumb = await ThumbnailCache.get(match);
        if (mounted && thumb != null) {
          setState(() {
            _videoThumb = thumb;
          });
        }
      }
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final showMediaPreviews = context.select<FileManagerProvider, bool>((p) => p.showMediaPreviews);
    final useMaterialIcons = context.select<FileManagerProvider, bool>((p) => p.useMaterialIcons);
    final isImg = FileUtils.isImage(widget.file.path);
    final isVid = FileUtils.isVideo(widget.file.path);
    final isAud = FileUtils.isAudio(widget.file.path);
    final isApk = widget.file.path.toLowerCase().endsWith('.apk') || widget.file.path.toLowerCase().endsWith('.xapk') || widget.file.path.toLowerCase().endsWith('.apks') || widget.file.path.toLowerCase().endsWith('.apkm');

    if (widget.isSelected) {
      return Icon(FileUtils.getAdaptiveIcon(Broken.tick_circle, useMaterialIcons), color: Theme.of(context).colorScheme.onPrimary, size: 28 * widget.iconScale);
    }

    if (!showMediaPreviews) {
      return Icon(
        FileUtils.getIconForFile(widget.file.path, useMaterial: useMaterialIcons),
        color: widget.iconColor,
        size: 28 * widget.iconScale,
      );
    }

    if (isApk && _apkIcon != null) {
      return Image.memory(
        _apkIcon!,
        fit: BoxFit.cover,
        width: double.infinity,
        height: double.infinity,
        errorBuilder: (context, error, stackTrace) => Icon(FileUtils.getAdaptiveIcon(Broken.mobile, useMaterialIcons), color: widget.iconColor, size: 28 * widget.iconScale),
      );
    }

    if (isImg && widget.file.size > 16) {
      if (widget.file.path.toLowerCase().endsWith('.avif')) {
        return AvifImage.file(
          File(widget.file.path),
          fit: BoxFit.cover,
          width: double.infinity,
          height: double.infinity,
          cacheWidth: 160,
          errorBuilder: (context, error, stackTrace) => Icon(FileUtils.getAdaptiveIcon(Broken.image, useMaterialIcons), color: widget.iconColor, size: 28 * widget.iconScale),
        );
      }
      return Image.file(
        File(widget.file.path),
        fit: BoxFit.cover,
        width: double.infinity,
        height: double.infinity,
        cacheWidth: 160,
        errorBuilder: (context, error, stackTrace) => Icon(FileUtils.getAdaptiveIcon(Broken.image, useMaterialIcons), color: widget.iconColor, size: 28 * widget.iconScale),
      );
    }

    if (isVid && _videoThumb != null) {
      return Stack(
        fit: StackFit.expand,
        children: [
          Image.memory(
            _videoThumb!,
            fit: BoxFit.cover,
            width: double.infinity,
            height: double.infinity,
            errorBuilder: (context, error, stackTrace) => Icon(FileUtils.getAdaptiveIcon(Broken.video, useMaterialIcons), color: widget.iconColor, size: 28 * widget.iconScale),
          ),
          Center(
            child: Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(color: Colors.black.withOpacity(0.6), shape: BoxShape.circle),
              child: Icon(FileUtils.getAdaptiveIcon(Broken.video, useMaterialIcons), color: Colors.white, size: 16 * widget.iconScale),
            ),
          ),
        ],
      );
    }


    return Icon(
      FileUtils.getIconForFile(widget.file.path, useMaterial: useMaterialIcons),
      color: widget.iconColor,
      size: 28 * widget.iconScale,
    );
  }
}

class _TrailingInfoWidget extends StatelessWidget {
  final bool isFolder;
  final FileItemModel item;
  final double iconScale;

  const _TrailingInfoWidget({
    required this.isFolder,
    required this.item,
    required this.iconScale,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final provider = context.watch<FileManagerProvider>();

    final option = provider.trailingInfoType;
    if (option == 'none') return const SizedBox.shrink();

    if (option == 'dateTime') {
      return Padding(
        padding: const EdgeInsets.only(left: 8.0),
        child: Text(
          FileUtils.formatDate(item.modified, use24Hour: provider.use24HourFormat),
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.textTheme.bodySmall?.color?.withOpacity(0.5),
            fontSize: 12.0 * (1 + (iconScale - 1) * 0.3),
          ),
        ),
      );
    }

    if (option == 'sizeAndCount') {
      if (!isFolder) {
        return Padding(
          padding: const EdgeInsets.only(left: 8.0),
          child: Text(
            FileUtils.formatBytes(item.size, 1),
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.textTheme.bodySmall?.color?.withOpacity(0.5),
              fontSize: 12.0 * (1 + (iconScale - 1) * 0.3),
            ),
          ),
        );
      } else {
        return FutureBuilder<int>(
          future: provider.getFolderItemCount(item.path),
          builder: (context, snapshot) {
            final count = snapshot.data;
            String label = '...';
            if (count != null && count >= 0) {
              label = count == 1 ? '1 item' : '$count items';
            }
            return Padding(
              padding: const EdgeInsets.only(left: 8.0),
              child: Text(
                label,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.textTheme.bodySmall?.color?.withOpacity(0.5),
                  fontSize: 12.0 * (1 + (iconScale - 1) * 0.3),
                ),
              ),
            );
          },
        );
      }
    }

    return const SizedBox.shrink();
  }
}

class ThresholdSlidableAction extends StatelessWidget {
  final VoidCallback onPressed;
  final Color backgroundColor;
  final Color foregroundColor;
  final IconData icon;
  final String label;
  final BorderRadius borderRadius;
  final bool isSelected;
  final bool isAnySelected;

  const ThresholdSlidableAction({
    super.key,
    required this.onPressed,
    required this.backgroundColor,
    required this.foregroundColor,
    required this.icon,
    required this.label,
    required this.borderRadius,
    required this.isSelected,
    required this.isAnySelected,
  });

  @override
  Widget build(BuildContext context) {
    final double scale = isSelected ? 1.08 : (isAnySelected ? 0.90 : 1.0);
    final double opacity = isSelected ? 1.0 : (isAnySelected ? 0.45 : 0.85);

    final Color bg = isSelected 
        ? foregroundColor.withOpacity(0.24) 
        : backgroundColor;
    final Color fg = foregroundColor;

    return AnimatedScale(
      scale: scale,
      duration: const Duration(milliseconds: 180),
      curve: Curves.easeOutBack,
      child: AnimatedOpacity(
        opacity: opacity,
        duration: const Duration(milliseconds: 180),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: borderRadius,
            border: isSelected 
                ? Border.all(color: foregroundColor.withOpacity(0.6), width: 2.0) 
                : Border.all(color: Colors.transparent, width: 2.0),
            boxShadow: isSelected 
                ? [
                    BoxShadow(
                      color: foregroundColor.withOpacity(0.25),
                      blurRadius: 10,
                      spreadRadius: 1,
                      offset: const Offset(0, 2),
                    ),
                  ]
                : null,
          ),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: onPressed,
              borderRadius: borderRadius,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4.0),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Icon(
                      icon,
                      color: fg,
                      size: 26,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      label,
                      style: TextStyle(
                        color: fg,
                        fontSize: 11.5,
                        fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                        letterSpacing: isSelected ? 0.2 : 0,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

