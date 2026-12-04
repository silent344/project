enum NoteKind {
  note('Note'),
  checklist('Checklist');

  final String label;
  const NoteKind(this.label);

  static NoteKind fromString(String? raw) {
    if (raw == null) return NoteKind.note;
    final lower = raw.toLowerCase().trim();
    if (lower == 'checklist') return NoteKind.checklist;
    return NoteKind.note;
  }
}

class ChecklistEntry {
  final String id;
  final String text;
  final bool isDone;

  const ChecklistEntry({
    required this.id,
    required this.text,
    this.isDone = false,
  });

  ChecklistEntry copyWith({
    String? id,
    String? text,
    bool? isDone,
  }) {
    return ChecklistEntry(
      id: id ?? this.id,
      text: text ?? this.text,
      isDone: isDone ?? this.isDone,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'text': text,
      'isDone': isDone,
    };
  }

  factory ChecklistEntry.fromJson(Map<String, dynamic> json) {
    return ChecklistEntry(
      id: json['id']?.toString() ??
          DateTime.now().microsecondsSinceEpoch.toString(),
      text: json['text']?.toString() ?? '',
      isDone: json['isDone'] as bool? ?? false,
    );
  }
}

class AppNote {
  final String id;
  final String title;
  final NoteKind kind;
  final String content;
  final List<ChecklistEntry> checklist;
  final bool isPinned;
  final DateTime createdAt;
  final DateTime updatedAt;

  AppNote({
    required this.id,
    required this.title,
    this.kind = NoteKind.note,
    this.content = '',
    this.checklist = const [],
    this.isPinned = false,
    DateTime? createdAt,
    DateTime? updatedAt,
  })  : createdAt = createdAt ?? DateTime.now(),
        updatedAt = updatedAt ?? DateTime.now();

  bool get isChecklist => kind == NoteKind.checklist;
  int get completedCount => checklist.where((e) => e.isDone).length;
  int get totalCount => checklist.length;
  int get remainingCount => totalCount - completedCount;

  /// Returns the first unchecked item in list order.
  ChecklistEntry? get nextUncheckedItem {
    for (final item in checklist) {
      if (!item.isDone) return item;
    }
    return null;
  }

  /// Returns the next unchecked item appearing after index [index], wrapping
  /// around earlier unchecked items only if none remain afterward.
  ChecklistEntry? nextUncheckedAfterIndex(int index) {
    for (var i = index + 1; i < checklist.length; i++) {
      if (!checklist[i].isDone) return checklist[i];
    }
    for (var i = 0; i < index && i < checklist.length; i++) {
      if (!checklist[i].isDone) return checklist[i];
    }
    return null;
  }

  AppNote copyWith({
    String? id,
    String? title,
    NoteKind? kind,
    String? content,
    List<ChecklistEntry>? checklist,
    bool? isPinned,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return AppNote(
      id: id ?? this.id,
      title: title ?? this.title,
      kind: kind ?? this.kind,
      content: content ?? this.content,
      checklist: checklist ?? this.checklist,
      isPinned: isPinned ?? this.isPinned,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'kind': kind.name,
      'content': content,
      'checklist': checklist.map((e) => e.toJson()).toList(),
      'isPinned': isPinned,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
    };
  }

  factory AppNote.fromJson(Map<String, dynamic> json) {
    final List<ChecklistEntry> parsedChecklist = [];
    if (json['checklist'] is List) {
      for (final item in (json['checklist'] as List)) {
        if (item is Map<String, dynamic>) {
          parsedChecklist.add(ChecklistEntry.fromJson(item));
        } else if (item is Map) {
          parsedChecklist.add(
            ChecklistEntry.fromJson(Map<String, dynamic>.from(item)),
          );
        }
      }
    }

    final rawCreated = json['createdAt']?.toString();
    final rawUpdated = json['updatedAt']?.toString();

    return AppNote(
      id: json['id']?.toString() ??
          DateTime.now().microsecondsSinceEpoch.toString(),
      title: json['title']?.toString() ?? 'Untitled',
      kind: NoteKind.fromString(json['kind']?.toString()),
      content: json['content']?.toString() ?? '',
      checklist: parsedChecklist,
      isPinned: json['isPinned'] as bool? ?? false,
      createdAt:
          (rawCreated != null ? DateTime.tryParse(rawCreated) : null) ??
              DateTime.now(),
      updatedAt:
          (rawUpdated != null ? DateTime.tryParse(rawUpdated) : null) ??
              DateTime.now(),
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is AppNote && runtimeType == other.runtimeType && id == other.id;

  @override
  int get hashCode => id.hashCode;
}
