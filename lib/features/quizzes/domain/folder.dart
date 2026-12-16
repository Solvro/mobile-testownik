import "package:flutter/foundation.dart";

@immutable
final class Folder {
  const Folder({
    required this.id,
    required this.name,
    required this.folderType,
    required this.subfoldersCount,
    required this.quizzesCount,
  });

  final String id;
  final String name;
  final String folderType;
  final int subfoldersCount;
  final int quizzesCount;
}
