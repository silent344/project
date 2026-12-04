import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../controllers/family_controller.dart';
import '../models/note_item.dart';
import '../services/rimmi_voice_assistant.dart';
import '../utils/date_utils.dart';
import '../widgets/app_background.dart';
import '../widgets/family_scope.dart';
import '../widgets/rimmi_assistant_sheet.dart';
import 'note_editor_screen.dart';

class NotesScreen extends StatefulWidget {
  final bool showBackButton;

  const NotesScreen({
    super.key,
    this.showBackButton = false,
  });

  @override
  State<NotesScreen> createState() => _NotesScreenState();
}

enum _NoteFilter { all, checklists, notes }

class _NotesScreenState extends State<NotesScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _query = '';
  _NoteFilter _filter = _NoteFilter.all;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _openEditor({
    AppNote? note,
    NoteKind initialKind = NoteKind.checklist,
  }) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => NoteEditorScreen(
          existingNote: note,
          initialKind: initialKind,
        ),
      ),
    );
  }

  Future<void> _confirmDelete(
    BuildContext context,
    FamilyController controller,
    AppNote note,
  ) async {
    final messenger = ScaffoldMessenger.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: Text(
          'Delete ${note.kind.label}?',
          style: const TextStyle(color: Color(0xFF1E2238)),
        ),
        content: Text(
          'Are you sure you want to delete "${note.title}"?',
          style: const TextStyle(color: Color(0xFF6B7280)),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text(
              'Cancel',
              style: TextStyle(color: Color(0xFF6B7280)),
            ),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFFEF4444),
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await controller.deleteNote(note.id);
      messenger.showSnackBar(
        SnackBar(
          content: Text('"${note.title}" deleted'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  List<AppNote> _filteredNotes(List<AppNote> notes) {
    final q = _query.trim().toLowerCase();
    return notes.where((note) {
      if (_filter == _NoteFilter.checklists && !note.isChecklist) {
        return false;
      }
      if (_filter == _NoteFilter.notes && note.isChecklist) {
        return false;
      }
      if (q.isEmpty) return true;
      if (note.title.toLowerCase().contains(q)) return true;
      if (note.content.toLowerCase().contains(q)) return true;
      return note.checklist.any((e) => e.text.toLowerCase().contains(q));
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final controller = FamilyScope.of(context);
    final notes = _filteredNotes(controller.allNotes);

    final scaffold = Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        systemOverlayStyle: SystemUiOverlayStyle.dark,
        automaticallyImplyLeading: widget.showBackButton,
        leading: widget.showBackButton
            ? IconButton(
                icon: const Icon(
                  Icons.arrow_back_ios_new_rounded,
                  size: 18,
                  color: Color(0xFF1E2238),
                ),
                onPressed: () => Navigator.of(context).pop(),
              )
            : null,
        title: const Text(
          'Notes & Checklists',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: Color(0xFF1E2238),
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(
              Icons.playlist_add_rounded,
              color: Color(0xFFFF6B6B),
            ),
            tooltip: 'New Checklist',
            onPressed: () => _openEditor(initialKind: NoteKind.checklist),
          ),
          IconButton(
            icon: const Icon(
              Icons.note_add_outlined,
              color: Color(0xFFFF6B6B),
            ),
            tooltip: 'New Note',
            onPressed: () => _openEditor(initialKind: NoteKind.note),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            // Search + Filter Chips
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 10),
              child: Column(
                children: [
                  Container(
                    height: 46,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: const Color(0xFFFF6B6B).withValues(alpha: 0.15),
                      ),
                    ),
                    child: TextField(
                      controller: _searchController,
                      onChanged: (v) => setState(() => _query = v),
                      style: const TextStyle(color: Color(0xFF1E2238)),
                      decoration: InputDecoration(
                        hintText: 'Search notes or checklist items...',
                        hintStyle: const TextStyle(
                          fontSize: 13.5,
                          color: Color(0xFF9CA3AF),
                        ),
                        prefixIcon: const Icon(
                          Icons.search_rounded,
                          color: Color(0xFFFF6B6B),
                          size: 20,
                        ),
                        suffixIcon: _query.isNotEmpty
                            ? IconButton(
                                icon: const Icon(
                                  Icons.close_rounded,
                                  size: 18,
                                  color: Color(0xFF9CA3AF),
                                ),
                                onPressed: () {
                                  _searchController.clear();
                                  setState(() => _query = '');
                                },
                              )
                            : null,
                        border: InputBorder.none,
                        contentPadding: const EdgeInsets.symmetric(vertical: 12),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      _buildFilterChip('All', _NoteFilter.all),
                      const SizedBox(width: 8),
                      _buildFilterChip('Checklists', _NoteFilter.checklists),
                      const SizedBox(width: 8),
                      _buildFilterChip('Notes', _NoteFilter.notes),
                    ],
                  ),
                  const SizedBox(height: 10),
                  _buildRimmiQuickBanner(context, controller),
                ],
              ),
            ),

            Expanded(
              child: notes.isEmpty
                  ? _buildEmptyState()
                  : ListView.builder(
                      padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
                      itemCount: notes.length,
                      itemBuilder: (context, index) {
                        final note = notes[index];
                        return _buildNoteCard(context, controller, note);
                      },
                    ),
            ),
          ],
        ),
      ),
    );

    if (widget.showBackButton) {
      return AppBackground(child: scaffold);
    }
    return scaffold;
  }

  Widget _buildFilterChip(String label, _NoteFilter filter) {
    final selected = _filter == filter;
    return ChoiceChip(
      label: Text(
        label,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: selected ? Colors.white : const Color(0xFF1E2238),
        ),
      ),
      selected: selected,
      selectedColor: const Color(0xFFFF6B6B),
      backgroundColor: Colors.white,
      side: BorderSide(
        color: selected
            ? const Color(0xFFFF6B6B)
            : const Color(0xFFFF6B6B).withValues(alpha: 0.2),
      ),
      onSelected: (_) => setState(() => _filter = filter),
    );
  }

  Widget _buildEmptyState() {
    final isFiltered = _query.trim().isNotEmpty || _filter != _NoteFilter.all;
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 28),
        child: Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: const Color(0xFFFF6B6B).withValues(alpha: 0.15),
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(14),
                decoration: const BoxDecoration(
                  color: Color(0xFFFFF0ED),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.checklist_rounded,
                  size: 32,
                  color: Color(0xFFFF6B6B),
                ),
              ),
              const SizedBox(height: 14),
              Text(
                isFiltered ? 'No matching notes' : 'No Notes or Checklists Yet',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF1E2238),
                ),
              ),
              const SizedBox(height: 6),
              Text(
                isFiltered
                    ? 'Try clearing your search or switching filters.'
                    : 'Save shopping lists, to-dos, or quick personal notes cleanly offline.',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 12.5,
                  color: Color(0xFF6B7280),
                ),
              ),
              if (!isFiltered) ...[
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: () =>
                            _openEditor(initialKind: NoteKind.checklist),
                        style: FilledButton.styleFrom(
                          backgroundColor: const Color(0xFFFF6B6B),
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        icon: const Icon(Icons.checklist_rounded, size: 18),
                        label: const Text('Checklist'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => _openEditor(initialKind: NoteKind.note),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: const Color(0xFFFF6B6B),
                          side: BorderSide(
                            color: const Color(0xFFFF6B6B).withValues(alpha: 0.5),
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        icon: const Icon(Icons.notes_rounded, size: 18),
                        label: const Text('Note'),
                      ),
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

  Widget _buildNoteCard(
    BuildContext context,
    FamilyController controller,
    AppNote note,
  ) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: const Color(0xFFFF6B6B).withValues(alpha: 0.16),
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF1E2238).withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () => _openEditor(note: note),
          borderRadius: BorderRadius.circular(18),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(7),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFF0ED),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(
                        note.isChecklist
                            ? Icons.checklist_rounded
                            : Icons.notes_rounded,
                        size: 18,
                        color: const Color(0xFFFF6B6B),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        note.title,
                        style: const TextStyle(
                          fontSize: 15.5,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF1E2238),
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (note.isChecklist)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFFF0ED),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          '${note.completedCount}/${note.totalCount} done',
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFFFF6B6B),
                          ),
                        ),
                      ),
                    IconButton(
                      icon: Icon(
                        note.isPinned
                            ? Icons.push_pin_rounded
                            : Icons.push_pin_outlined,
                        size: 18,
                        color: note.isPinned
                            ? const Color(0xFFFF6B6B)
                            : const Color(0xFF9CA3AF),
                      ),
                      visualDensity: VisualDensity.compact,
                      onPressed: () => controller.toggleNotePin(note.id),
                    ),
                    IconButton(
                      icon: const Icon(
                        Icons.delete_outline_rounded,
                        size: 18,
                        color: Color(0xFF9CA3AF),
                      ),
                      visualDensity: VisualDensity.compact,
                      onPressed: () =>
                          _confirmDelete(context, controller, note),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                if (note.isChecklist) ...[
                  if (note.checklist.isEmpty)
                    const Text(
                      'Empty checklist — tap to add items',
                      style: TextStyle(
                        fontSize: 12.5,
                        color: Color(0xFF9CA3AF),
                        fontStyle: FontStyle.italic,
                      ),
                    )
                  else ...[
                    ...note.checklist.take(4).map((entry) {
                      return InkWell(
                        onTap: () =>
                            controller.toggleChecklistEntry(note.id, entry.id),
                        borderRadius: BorderRadius.circular(8),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 3),
                          child: Row(
                            children: [
                              Icon(
                                entry.isDone
                                    ? Icons.check_box_rounded
                                    : Icons.check_box_outline_blank_rounded,
                                size: 19,
                                color: entry.isDone
                                    ? const Color(0xFF10B981)
                                    : const Color(0xFFFF6B6B),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  entry.text,
                                  style: TextStyle(
                                    fontSize: 13.5,
                                    color: entry.isDone
                                        ? const Color(0xFF9CA3AF)
                                        : const Color(0xFF1E2238),
                                    decoration: entry.isDone
                                        ? TextDecoration.lineThrough
                                        : null,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    }),
                    if (note.checklist.length > 4)
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Text(
                          '+${note.checklist.length - 4} more items',
                          style: const TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFFFF6B6B),
                          ),
                        ),
                      ),
                  ],
                ] else ...[
                  Text(
                    note.content.isNotEmpty
                        ? note.content
                        : 'Empty note — tap to write',
                    style: TextStyle(
                      fontSize: 13,
                      color: note.content.isNotEmpty
                          ? const Color(0xFF4B5563)
                          : const Color(0xFF9CA3AF),
                      height: 1.4,
                    ),
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
                const SizedBox(height: 8),
                Text(
                  'Updated ${AppDateFormatter.formatDate(note.updatedAt)}',
                  style: const TextStyle(
                    fontSize: 11,
                    color: Color(0xFF9CA3AF),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildRimmiQuickBanner(
    BuildContext context,
    FamilyController controller,
  ) {
    final rimmi = RimmiVoiceAssistant();
    return ListenableBuilder(
      listenable: rimmi,
      builder: (context, _) {
        final active = rimmi.isListening || rimmi.handsFreeMode;
        return Material(
          color: Colors.white,
          clipBehavior: Clip.antiAlias,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(
              color: active
                  ? const Color(0xFFFF6B6B)
                  : const Color(0xFFFF6B6B).withValues(alpha: 0.2),
              width: active ? 1.4 : 1,
            ),
          ),
          child: InkWell(
            onTap: () => showRimmiAssistantSheet(
              context,
              autoStartListening: true,
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              child: Row(
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFFFF6B6B), Color(0xFFFF8A80)],
                      ),
                      borderRadius: BorderRadius.circular(11),
                    ),
                    child: Icon(
                      rimmi.isListening
                          ? Icons.graphic_eq_rounded
                          : Icons.mic_rounded,
                      color: Colors.white,
                      size: 19,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          rimmi.handsFreeMode
                              ? 'Hey Rimmi Active'
                              : 'Ask Rimmi by Voice',
                          style: const TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF1E2238),
                          ),
                        ),
                        Text(
                          rimmi.handsFreeMode
                              ? (rimmi.liveTranscript.isNotEmpty
                                  ? '"${rimmi.liveTranscript}"'
                                  : 'Say "Hey Rimmi, I bought bananas..."')
                              : 'Tap to say "I bought bananas, what\'s next?"',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 11.5,
                            color: Color(0xFF6B7280),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 6),
                  TextButton(
                    onPressed: () {
                      rimmi.attachController(controller);
                      rimmi.setHandsFreeMode(!rimmi.handsFreeMode);
                    },
                    style: TextButton.styleFrom(
                      backgroundColor: rimmi.handsFreeMode
                          ? const Color(0xFFFF6B6B)
                          : const Color(0xFFFFF0ED),
                      foregroundColor: rimmi.handsFreeMode
                          ? Colors.white
                          : const Color(0xFFFF6B6B),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    child: Text(
                      rimmi.handsFreeMode ? 'Listening' : 'Hey Rimmi',
                      style: const TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
