import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import '../services/remote/remote_client.dart';
import 'network_connection_model.dart';

/// A single slot in the multi-slot clipboard stack.
///
/// Can represent a batch of local files (optionally cut from inside an
/// archive) or a batch of remote items from a connected server.
class ClipboardEntry {
  final List<String> paths;
  final bool isCut;
  final String? sourceArchive;
  final List<String>? internalSourcePaths;
  final List<RemoteFileItem>? remoteItems;
  final NetworkConnectionModel? remoteConnection;
  final DateTime addedAt;

  ClipboardEntry.local({
    required this.paths,
    required this.isCut,
    this.sourceArchive,
    this.internalSourcePaths,
  })  : remoteItems = null,
        remoteConnection = null,
        addedAt = DateTime.now();

  ClipboardEntry.remote({
    required List<RemoteFileItem> remoteItems,
    required this.isCut,
    required NetworkConnectionModel remoteConnection,
  })  : paths = const [],
        sourceArchive = null,
        internalSourcePaths = null,
        remoteItems = remoteItems,
        remoteConnection = remoteConnection,
        addedAt = DateTime.now();

  bool get isRemote => remoteItems != null;

  int get itemCount => isRemote ? remoteItems!.length : paths.length;

  String get title {
    if (isRemote) {
      return itemCount == 1 ? remoteItems!.first.name : '$itemCount items';
    }
    if (itemCount == 1) return p.basename(paths.first);
    return '$itemCount items';
  }

  String get sourceDescription {
    if (isRemote) {
      final conn = remoteConnection!;
      final name = conn.name.isNotEmpty ? conn.name : conn.host;
      return '${conn.type} · $name';
    }
    if (sourceArchive != null) {
      return 'Archive · ${p.basename(sourceArchive!)}';
    }
    if (paths.isEmpty) return '';
    final dir = p.dirname(paths.first);
    final allSame = paths.every((path) => p.dirname(path) == dir);
    return allSame ? dir : 'Multiple folders';
  }

  bool isDuplicateOf(ClipboardEntry other) {
    if (isCut != other.isCut || isRemote != other.isRemote) return false;
    if (isRemote) {
      return remoteConnection?.id == other.remoteConnection?.id &&
          listEquals(
            remoteItems?.map((e) => e.path).toList(),
            other.remoteItems?.map((e) => e.path).toList(),
          );
    }
    return listEquals(paths, other.paths) &&
        sourceArchive == other.sourceArchive &&
        listEquals(internalSourcePaths, other.internalSourcePaths);
  }
}
