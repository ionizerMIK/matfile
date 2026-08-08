import 'package:flutter/material.dart';
import '../../../../core/icon_fonts/broken_icons.dart';
import '../../../../models/app_info_model.dart';
import '../../../../services/app_manager_service.dart';

class AppBatchActionBar extends StatelessWidget {
  final List<AppInfoModel> allApps;
  final Set<String> selectedPackages;
  final VoidCallback onClearSelection;
  final VoidCallback onRefreshNeeded;
  final bool canUninstall; // False for system apps tab

  const AppBatchActionBar({
    super.key,
    required this.allApps,
    required this.selectedPackages,
    required this.onClearSelection,
    required this.onRefreshNeeded,
    required this.canUninstall,
  });

  List<AppInfoModel> get _selectedApps {
    return allApps.where((app) => selectedPackages.contains(app.packageName)).toList();
  }

  Future<void> _handleBatchUninstall(BuildContext context) async {
    if (selectedPackages.isEmpty) return;

    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) {
        final theme = Theme.of(context);
        return AlertDialog(
          backgroundColor: theme.colorScheme.surface,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: const Text('Uninstall Apps', style: TextStyle(fontWeight: FontWeight.bold)),
          content: Text('Are you sure you want to uninstall ${selectedPackages.length} selected app(s)?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Uninstall', style: TextStyle(fontWeight: FontWeight.bold)),
            ),
          ],
        );
      },
    );

    if (confirm == true) {
      final List<String> toUninstall = selectedPackages.toList();
      onClearSelection();

      for (final package in toUninstall) {
        await AppManagerService.uninstallApp(package);
      }
      
      Future.delayed(const Duration(seconds: 2), onRefreshNeeded);
    }
  }

  Future<void> _handleBatchBackup(BuildContext context) async {
    if (selectedPackages.isEmpty) return;
    
    final appsToBackup = _selectedApps;
    onClearSelection();

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => const AlertDialog(
        content: Row(
          children: [
            CircularProgressIndicator(),
            SizedBox(width: 20),
            Expanded(child: Text("Backing up selected applications...")),
          ],
        ),
      ),
    );

    try {
      await AppManagerService.batchBackupApps(appsToBackup, (current, total) {});
      if (context.mounted) {
        Navigator.pop(context); // Close loading dialog
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Successfully backed up ${appsToBackup.length} app(s) to NFile/Backups/Apps/')),
        );
        onRefreshNeeded();
      }
    } catch (e) {
      if (context.mounted) {
        Navigator.pop(context); // Close loading dialog
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to back up some apps: $e')),
        );
      }
    }
  }

  void _handleBatchShare() {
    if (selectedPackages.isEmpty) return;
    final appsToShare = _selectedApps;
    onClearSelection();
    AppManagerService.batchShareAppApks(appsToShare);
  }

  Future<void> _handleBatchDisable(BuildContext context) async {
    if (selectedPackages.isEmpty) return;

    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) {
        final theme = Theme.of(context);
        return AlertDialog(
          backgroundColor: theme.colorScheme.surface,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: const Text('Disable Apps', style: TextStyle(fontWeight: FontWeight.bold)),
          content: Text('Are you sure you want to disable ${selectedPackages.length} selected app(s) via Root/Shizuku?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.amber,
                foregroundColor: Colors.black,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Disable', style: TextStyle(fontWeight: FontWeight.bold)),
            ),
          ],
        );
      },
    );

    if (confirm == true) {
      final List<String> toDisable = selectedPackages.toList();
      onClearSelection();

      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => const AlertDialog(
          content: Row(
            children: [
              CircularProgressIndicator(),
              SizedBox(width: 20),
              Expanded(child: Text("Disabling selected apps...")),
            ],
          ),
        ),
      );

      try {
        await AppManagerService.batchDisableApps(toDisable);
        if (context.mounted) {
          Navigator.pop(context); // Close loading dialog
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Successfully disabled selected apps')),
          );
          onRefreshNeeded();
        }
      } catch (e) {
        if (context.mounted) {
          Navigator.pop(context); // Close loading dialog
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Failed to disable some apps: $e')),
          );
        }
      }
    }
  }

  Future<void> _handleBatchEnable(BuildContext context) async {
    if (selectedPackages.isEmpty) return;

    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) {
        final theme = Theme.of(context);
        return AlertDialog(
          backgroundColor: theme.colorScheme.surface,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: const Text('Enable Apps', style: TextStyle(fontWeight: FontWeight.bold)),
          content: Text('Are you sure you want to enable ${selectedPackages.length} selected app(s) via Root/Shizuku?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.green,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Enable', style: TextStyle(fontWeight: FontWeight.bold)),
            ),
          ],
        );
      },
    );

    if (confirm == true) {
      final List<String> toEnable = selectedPackages.toList();
      onClearSelection();

      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => const AlertDialog(
          content: Row(
            children: [
              CircularProgressIndicator(),
              SizedBox(width: 20),
              Expanded(child: Text("Enabling selected apps...")),
            ],
          ),
        ),
      );

      try {
        await AppManagerService.batchEnableApps(toEnable);
        if (context.mounted) {
          Navigator.pop(context); // Close loading dialog
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Successfully enabled selected apps')),
          );
          onRefreshNeeded();
        }
      } catch (e) {
        if (context.mounted) {
          Navigator.pop(context); // Close loading dialog
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Failed to enable some apps: $e')),
          );
        }
      }
    }
  }

  Future<void> _handleBatchDebloat(BuildContext context) async {
    if (selectedPackages.isEmpty) return;

    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) {
        final theme = Theme.of(context);
        return AlertDialog(
          backgroundColor: theme.colorScheme.surface,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: const Text('Debloat System Apps', style: TextStyle(fontWeight: FontWeight.bold)),
          content: Text('Are you sure you want to debloat ${selectedPackages.length} selected system app(s) via Root/Shizuku? This uninstalls them for user 0.'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Debloat', style: TextStyle(fontWeight: FontWeight.bold)),
            ),
          ],
        );
      },
    );

    if (confirm == true) {
      final List<String> toDebloat = selectedPackages.toList();
      onClearSelection();

      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => const AlertDialog(
          content: Row(
            children: [
              CircularProgressIndicator(),
              SizedBox(width: 20),
              Expanded(child: Text("Debloating selected apps...")),
            ],
          ),
        ),
      );

      try {
        await AppManagerService.batchDebloatApps(toDebloat);
        if (context.mounted) {
          Navigator.pop(context); // Close loading dialog
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Successfully debloated selected apps')),
          );
          onRefreshNeeded();
        }
      } catch (e) {
        if (context.mounted) {
          Navigator.pop(context); // Close loading dialog
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Failed to debloat some apps: $e')),
          );
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 10,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: SafeArea(
        child: Row(
          children: [
            OutlinedButton(
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              ),
              onPressed: onClearSelection,
              child: const Text('Clear', style: TextStyle(fontWeight: FontWeight.bold)),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Row(
                children: [
                  // Batch Backup
                  Expanded(
                    child: ElevatedButton.icon(
                      icon: const Icon(Broken.document_download, size: 18),
                      label: const Text('Backup', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.orange.withOpacity(0.15),
                        foregroundColor: Colors.orange,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                        elevation: 0,
                      ),
                      onPressed: () => _handleBatchBackup(context),
                    ),
                  ),
                  const SizedBox(width: 8),
                  // Batch Share
                  Expanded(
                    child: ElevatedButton.icon(
                      icon: const Icon(Broken.export_1, size: 18),
                      label: const Text('Share', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.teal.withOpacity(0.15),
                        foregroundColor: Colors.teal,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                        elevation: 0,
                      ),
                      onPressed: _handleBatchShare,
                    ),
                  ),
                  const SizedBox(width: 8),
                  // More Options Popup Menu
                  PopupMenuButton<String>(
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    icon: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: theme.colorScheme.primary.withOpacity(0.08),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Icon(
                        Icons.more_vert_rounded,
                        color: theme.colorScheme.primary,
                        size: 20,
                      ),
                    ),
                    onSelected: (val) {
                      if (val == 'uninstall') {
                        _handleBatchUninstall(context);
                      } else if (val == 'disable') {
                        _handleBatchDisable(context);
                      } else if (val == 'enable') {
                        _handleBatchEnable(context);
                      } else if (val == 'debloat') {
                        _handleBatchDebloat(context);
                      }
                    },
                    itemBuilder: (context) => [
                      if (canUninstall)
                        const PopupMenuItem(
                          value: 'uninstall',
                          child: Row(
                            children: [
                              Icon(Broken.trash, size: 18, color: Colors.redAccent),
                              SizedBox(width: 10),
                              Text('Uninstall Selected'),
                            ],
                          ),
                        ),
                      const PopupMenuItem(
                        value: 'disable',
                        child: Row(
                          children: [
                            Icon(Broken.toggle_off, size: 18, color: Colors.amber),
                            SizedBox(width: 10),
                            Text('Disable (Root/Shizuku)'),
                          ],
                        ),
                      ),
                      const PopupMenuItem(
                        value: 'enable',
                        child: Row(
                          children: [
                            Icon(Broken.toggle_on, size: 18, color: Colors.green),
                            SizedBox(width: 10),
                            Text('Enable (Root/Shizuku)'),
                          ],
                        ),
                      ),
                      if (!canUninstall) // system apps tab
                        const PopupMenuItem(
                          value: 'debloat',
                          child: Row(
                            children: [
                              Icon(Broken.trash, size: 18, color: Colors.redAccent),
                              SizedBox(width: 10),
                              Text('Debloat (Root/Shizuku)'),
                            ],
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
