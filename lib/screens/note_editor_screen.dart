import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/note_item.dart';
import '../services/voice_assistant_service.dart';
import '../widgets/app_background.dart';
import '../widgets/family_scope.dart';

class NoteEditorScreen extends StatefulWidget {
  final AppNote? existingNote;
  final NoteKind initialKind;

  const NoteEditorScreen({
    super.key,
    this.existingNote,
    this.initialKind = NoteKind.checklist,
  });

  @override
  State<NoteEditorScreen> createState() => _NoteEditorScreenState();
}

class _NoteEditorScreenState extends State<NoteEditorScreen> {
  late final TextEditingController _titleController;
  late final TextEditingController _contentController;
  late final TextEditingController _newItemController;
  final FocusNode _newItemFocus = FocusNode();

  late NoteKind _kind;
  late bool _isPinned;
  late List<ChecklistEntry> _items;
  bool _isSaving = false;
  bool _isSpeaking = false;

  bool get _isEditing => widget.existingNote != null;

  @override
  void initState() {
    super.initState();
    final existing = widget.existingNote;
    _kind = existing?.kind ?? widget.initialKind;
    _isPinned = existing?.isPinned ?? false;
    _titleController = TextEditingController(text: existing?.title ?? '');
    _contentController = TextEditingController(text: existing?.content ?? '');
    _newItemController = TextEditingController();
    _items = existing != null
        ? List<ChecklistEntry>.from(existing.checklist)
        : <ChecklistEntry>[];
  }

  @override
  void dispose() {
    _titleController.dispose();
    _contentController.dispose();
    _newItemController.dispose();
    _newItemFocus.dispose();
    VoiceAssistantService().stop();
    super.dispose();
  }

  void _addChecklistItem() {
    final text = _newItemController.text.trim();
    if (text.isEmpty) return;

    setState(() {
      _items.add(
        ChecklistEntry(
          id: 'item_${DateTime.now().microsecondsSinceEpoch}_${_items.length}',
          text: text,
        ),
      );
      _newItemController.clear();
    });
    _newItemFocus.requestFocus();
  }

  void _toggleItem(int index) {
    setState(() {
      final current = _items[index];
      _items[index] = current.copyWith(isDone: !current.isDone);
    });
  }

  void _removeItem(int index) {
    setState(() {
      _items.removeAt(index);
    });
  }

  void _clearCompletedItems() {
    setState(() {
      _items.removeWhere((item) => item.isDone);
    });
  }

  Future<void> _readAloud() async {
    final voice = VoiceAssistantService();
    if (_isSpeaking) {
      await voice.stop();
      if (mounted) setState(() => _isSpeaking = false);
      return;
    }

    final title = _titleController.text.trim();
    final String script;
    if (_kind == NoteKind.checklist) {
      final pending = _items.where((e) => !e.isDone).toList();
      if (_items.isEmpty) {
        script = 'This checklist has no items yet.';
      } else if (pending.isEmpty) {
        script =
            'Great job! Everything in ${title.isNotEmpty ? title : "your checklist"} is completed.';
      } else {
        final names = pending.map((e) => e.text).join(', ');
        script =
            '${title.isNotEmpty ? "$title. " : ""}You have ${pending.length} items left: $names.';
      }
    } else {
      final body = _contentController.text.trim();
      if (title.isEmpty && body.isEmpty) {
        script = 'This note is empty.';
      } else {
        script = '${title.isNotEmpty ? "$title. " : ""}$body';
      }
    }

    setState(() => _isSpeaking = true);
    final settings = FamilyScope.read(context).voiceSettings;
    await voice.speakAnnouncement(script, settings: settings, force: true);
    if (mounted) setState(() => _isSpeaking = false);
  }

  Future<void> _save() async {
    final rawTitle = _titleController.text.trim();
    final rawContent = _contentController.text.trim();

    if (_newItemController.text.trim().isNotEmpty) {
      _addChecklistItem();
    }

    if (rawTitle.isEmpty &&
        rawContent.isEmpty &&
        _items.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter a title, note text, or checklist item.'),
          backgroundColor: Colors.redAccent,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    final effectiveTitle = rawTitle.isNotEmpty
        ? rawTitle
        : (_kind == NoteKind.checklist ? 'My Checklist' : 'Untitled Note');

    setState(() => _isSaving = true);
    final controller = FamilyScope.read(context);
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);

    final bool ok;
    if (_isEditing) {
      ok = await controller.updateNote(
        widget.existingNote!.copyWith(
          title: effectiveTitle,
          kind: _kind,
          content: rawContent,
          checklist: _items,
          isPinned: _isPinned,
        ),
      );
    } else {
      ok = await controller.addNote(
        AppNote(
          id: 'note_${DateTime.now().microsecondsSinceEpoch}',
          title: effectiveTitle,
          kind: _kind,
          content: rawContent,
          checklist: _items,
          isPinned: _isPinned,
        ),
      );
    }

    if (!mounted) return;
    setState(() => _isSaving = false);

    if (ok) {
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            _isEditing ? 'Saved changes' : '${_kind.label} created',
          ),
          backgroundColor: const Color(0xFF10B981),
          behavior: SnackBarBehavior.floating,
        ),
      );
      navigator.pop(true);
    } else {
      messenger.showSnackBar(
        const SnackBar(
          content: Text('Could not save. Please try again.'),
          backgroundColor: Colors.redAccent,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final doneCount = _items.where((e) => e.isDone).length;

    return AppBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          scrolledUnderElevation: 0,
          surfaceTintColor: Colors.transparent,
          systemOverlayStyle: SystemUiOverlayStyle.dark,
          leading: IconButton(
            icon: const Icon(
              Icons.arrow_back_ios_new_rounded,
              size: 18,
              color: Color(0xFF1E2238),
            ),
            onPressed: () => Navigator.of(context).pop(),
          ),
          title: Text(
            _isEditing ? 'Edit ${_kind.label}' : 'New ${_kind.label}',
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Color(0xFF1E2238),
            ),
          ),
          centerTitle: true,
          actions: [
            IconButton(
              icon: Icon(
                _isSpeaking ? Icons.stop_rounded : Icons.volume_up_rounded,
                color: const Color(0xFFFF6B6B),
              ),
              tooltip: _isSpeaking ? 'Stop Reading' : 'Read Aloud',
              onPressed: _readAloud,
            ),
            IconButton(
              icon: Icon(
                _isPinned ? Icons.push_pin_rounded : Icons.push_pin_outlined,
                color: _isPinned
                    ? const Color(0xFFFF6B6B)
                    : const Color(0xFF6B7280),
              ),
              tooltip: _isPinned ? 'Unpin' : 'Pin to top',
              onPressed: () => setState(() => _isPinned = !_isPinned),
            ),
          ],
        ),
        body: SafeArea(
          child: Column(
            children: [
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
                  children: [
                    // Mode switcher (Checklist vs Note)
                    Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.9),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: const Color(0xFFFF6B6B).withValues(alpha: 0.2),
                        ),
                      ),
                      child: Row(
                        children: NoteKind.values.map((kind) {
                          final selected = _kind == kind;
                          return Expanded(
                            child: InkWell(
                              onTap: () => setState(() => _kind = kind),
                              borderRadius: BorderRadius.circular(9),
                              child: Container(
                                padding: const EdgeInsets.symmetric(vertical: 10),
                                decoration: BoxDecoration(
                                  color: selected
                                      ? const Color(0xFFFF6B6B)
                                      : Colors.transparent,
                                  borderRadius: BorderRadius.circular(9),
                                ),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(
                                      kind == NoteKind.checklist
                                          ? Icons.checklist_rounded
                                          : Icons.notes_rounded,
                                      size: 16,
                                      color: selected
                                          ? Colors.white
                                          : const Color(0xFF6B7280),
                                    ),
                                    const SizedBox(width: 6),
                                    Text(
                                      kind.label,
                                      style: TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.bold,
                                        color: selected
                                            ? Colors.white
                                            : const Color(0xFF6B7280),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                    const SizedBox(height: 14),

                    // Title Input
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: const Color(0xFFFF6B6B).withValues(alpha: 0.15),
                        ),
                      ),
                      child: TextField(
                        controller: _titleController,
                        textCapitalization: TextCapitalization.sentences,
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF1E2238),
                        ),
                        decoration: InputDecoration(
                          hintText: _kind == NoteKind.checklist
                              ? 'Checklist title (e.g. Grocery List)'
                              : 'Note title',
                          hintStyle: const TextStyle(
                            color: Color(0xFF9CA3AF),
                            fontWeight: FontWeight.w500,
                          ),
                          border: InputBorder.none,
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),

                    if (_kind == NoteKind.checklist) ...[
                      // Quick-add Checklist Item Bar
                      Container(
                        padding: const EdgeInsets.fromLTRB(16, 4, 8, 4),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color:
                                const Color(0xFFFF6B6B).withValues(alpha: 0.25),
                          ),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: TextField(
                                controller: _newItemController,
                                focusNode: _newItemFocus,
                                textCapitalization: TextCapitalization.sentences,
                                textInputAction: TextInputAction.done,
                                onSubmitted: (_) => _addChecklistItem(),
                                style: const TextStyle(
                                  fontSize: 14,
                                  color: Color(0xFF1E2238),
                                ),
                                decoration: const InputDecoration(
                                  hintText: 'Add item (e.g. Bananas, Milk)...',
                                  hintStyle: TextStyle(color: Color(0xFF9CA3AF)),
                                  border: InputBorder.none,
                                ),
                              ),
                            ),
                            FilledButton(
                              onPressed: _addChecklistItem,
                              style: FilledButton.styleFrom(
                                backgroundColor: const Color(0xFFFF6B6B),
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 10,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10),
                                ),
                              ),
                              child: const Text('Add'),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),

                      if (_items.isNotEmpty) ...[
                        Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 4,
                            vertical: 4,
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                '$doneCount of ${_items.length} completed',
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: Color(0xFF6B7280),
                                ),
                              ),
                              if (doneCount > 0)
                                TextButton(
                                  onPressed: _clearCompletedItems,
                                  style: TextButton.styleFrom(
                                    foregroundColor: const Color(0xFFFF6B6B),
                                    padding: EdgeInsets.zero,
                                    minimumSize: const Size(0, 28),
                                  ),
                                  child: const Text(
                                    'Clear Completed',
                                    style: TextStyle(fontSize: 12),
                                  ),
                                ),
                            ],
                          ),
                        ),
                        ReorderableListView.builder(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          itemCount: _items.length,
                          onReorderItem: (oldIndex, newIndex) {
                            setState(() {
                              final moved = _items.removeAt(oldIndex);
                              _items.insert(newIndex, moved);
                            });
                          },
                          itemBuilder: (context, index) {
                            final item = _items[index];
                            return Padding(
                              key: ValueKey(item.id),
                              padding: const EdgeInsets.only(bottom: 8),
                              child: Material(
                                color: Colors.white,
                                clipBehavior: Clip.antiAlias,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                  side: BorderSide(
                                    color: const Color(0xFFFF6B6B)
                                        .withValues(alpha: 0.14),
                                  ),
                                ),
                                child: ListTile(
                                dense: true,
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 2,
                                ),
                                leading: Checkbox(
                                  value: item.isDone,
                                  activeColor: const Color(0xFFFF6B6B),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(5),
                                  ),
                                  onChanged: (_) => _toggleItem(index),
                                ),
                                title: Text(
                                  item.text,
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w500,
                                    color: item.isDone
                                        ? const Color(0xFF9CA3AF)
                                        : const Color(0xFF1E2238),
                                    decoration: item.isDone
                                        ? TextDecoration.lineThrough
                                        : null,
                                  ),
                                ),
                                trailing: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    IconButton(
                                      icon: const Icon(
                                        Icons.close_rounded,
                                        size: 18,
                                        color: Color(0xFF9CA3AF),
                                      ),
                                      onPressed: () => _removeItem(index),
                                    ),
                                    ReorderableDragStartListener(
                                      index: index,
                                      child: const Padding(
                                        padding: EdgeInsets.only(right: 6),
                                        child: Icon(
                                          Icons.drag_handle_rounded,
                                          size: 20,
                                          color: Color(0xFF9CA3AF),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                onTap: () => _toggleItem(index),
                                ),
                              ),
                            );
                          },
                        ),
                      ] else
                        Container(
                          padding: const EdgeInsets.all(24),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: const Color(0xFFFF6B6B)
                                  .withValues(alpha: 0.15),
                            ),
                          ),
                          child: const Column(
                            children: [
                              Icon(
                                Icons.playlist_add_check_rounded,
                                size: 36,
                                color: Color(0xFFFF6B6B),
                              ),
                              SizedBox(height: 8),
                              Text(
                                'Add items above to build your checklist',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 13,
                                  color: Color(0xFF6B7280),
                                ),
                              ),
                            ],
                          ),
                        ),
                    ] else ...[
                      // Free-form Note Content Input
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color:
                                const Color(0xFFFF6B6B).withValues(alpha: 0.15),
                          ),
                        ),
                        child: TextField(
                          controller: _contentController,
                          maxLines: 10,
                          minLines: 7,
                          textCapitalization: TextCapitalization.sentences,
                          style: const TextStyle(
                            fontSize: 14.5,
                            color: Color(0xFF1E2238),
                            height: 1.5,
                          ),
                          decoration: const InputDecoration(
                            hintText: 'Write your note here...',
                            hintStyle: TextStyle(color: Color(0xFF9CA3AF)),
                            border: InputBorder.none,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),

              // Bottom Save Button
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                child: SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: FilledButton(
                    onPressed: _isSaving ? null : _save,
                    style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xFFFF6B6B),
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: _isSaving
                        ? const SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.5,
                              color: Colors.white,
                            ),
                          )
                        : Text(
                            _isEditing ? 'Update ${_kind.label}' : 'Save ${_kind.label}',
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
