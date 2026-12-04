import '../models/note_item.dart';

enum RimmiIntentType {
  wakeOnly,
  checklistSummary,
  checkItem,
  uncheckItem,
  nextInChecklist,
  remainingChecklist,
  addItem,
  createNote,
  readNote,
  help,
  unknown,
}

class WakeExtractionResult {
  final bool wakeWordDetected;
  final String query;

  const WakeExtractionResult({
    required this.wakeWordDetected,
    required this.query,
  });
}

class RimmiCommandExecution {
  final RimmiIntentType intent;
  final String spokenReply;
  final AppNote? updatedNote;
  final AppNote? createdNote;
  final AppNote? referencedNote;
  final ChecklistEntry? matchedItem;
  final ChecklistEntry? nextItem;
  final bool didMutate;

  const RimmiCommandExecution({
    required this.intent,
    required this.spokenReply,
    this.updatedNote,
    this.createdNote,
    this.referencedNote,
    this.matchedItem,
    this.nextItem,
    this.didMutate = false,
  });
}

class _ChecklistCandidate {
  final AppNote note;
  final int index;
  final ChecklistEntry entry;
  final int score;

  const _ChecklistCandidate({
    required this.note,
    required this.index,
    required this.entry,
    required this.score,
  });
}

/// Parses spoken or typed natural language commands for Rimmi and applies
/// offline checklist/note queries & mutations against [AppNote] data.
class RimmiCommandProcessor {
  const RimmiCommandProcessor();

  static final RegExp _wakePrefixRegex = RegExp(
    r'^(?:(?:hey|yeh|ye|ok|okay|hi|hello|yo|dear)\s+)?'
    r'(?:rimmi|rimi|remmi|remy|reema|rummy|rimmy)\b[\s,:\-]*',
    caseSensitive: false,
  );

  static final RegExp _wakeInlineRegex = RegExp(
    r'\b(?:hey|yeh|ye|ok|okay|hi|hello)\s+'
    r'(?:rimmi|rimi|remmi|remy|reema|rummy|rimmy)\b[\s,:\-]*',
    caseSensitive: false,
  );

  static const Set<String> _genericListNames = {
    'checklist',
    'check list',
    'list',
    'my checklist',
    'my check list',
    'my list',
    'the checklist',
    'the check list',
    'the list',
    'notes',
    'note',
    'my notes',
  };

  static const Set<String> _stopWords = {
    'i',
    'we',
    'you',
    'my',
    'me',
    'the',
    'a',
    'an',
    'some',
    'this',
    'that',
    'it',
    'in',
    'on',
    'to',
    'from',
    'of',
    'for',
    'with',
    'and',
    'now',
    'then',
    'please',
    'just',
    'already',
    'have',
    'had',
    'bought',
    'buy',
    'got',
    'get',
    'picked',
    'up',
    'purchased',
    'check',
    'checked',
    'off',
    'mark',
    'marked',
    'tick',
    'ticked',
    'done',
    'finish',
    'finished',
    'complete',
    'completed',
    'say',
    'tell',
    'ask',
    'what',
    'whats',
    'is',
    'are',
    'next',
    'thing',
    'item',
    'items',
    'after',
    'checklist',
    'list',
    'note',
    'notes',
    'le',
    'liya',
    'kar',
    'karo',
    'hai',
    'kya',
  };

  WakeExtractionResult extractWakeWord(String rawTranscript) {
    final trimmed = rawTranscript.trim();
    if (trimmed.isEmpty) {
      return const WakeExtractionResult(wakeWordDetected: false, query: '');
    }

    final prefixMatch = _wakePrefixRegex.firstMatch(trimmed);
    if (prefixMatch != null) {
      final remaining = trimmed.substring(prefixMatch.end).trim();
      return WakeExtractionResult(wakeWordDetected: true, query: remaining);
    }

    final inlineMatch = _wakeInlineRegex.firstMatch(trimmed);
    if (inlineMatch != null) {
      final remaining = trimmed.substring(inlineMatch.end).trim();
      return WakeExtractionResult(wakeWordDetected: true, query: remaining);
    }

    return WakeExtractionResult(wakeWordDetected: false, query: trimmed);
  }

  /// Processes a raw transcript. When [requireWakeWord] is true and no wake
  /// word is present, returns `null` (useful for continuous ambient listening).
  RimmiCommandExecution? processRawTranscript(
    String rawTranscript,
    List<AppNote> notes, {
    bool requireWakeWord = false,
    String? activeChecklistId,
    String? lastReferencedItemId,
  }) {
    final extracted = extractWakeWord(rawTranscript);
    if (requireWakeWord && !extracted.wakeWordDetected) {
      return null;
    }

    if (extracted.wakeWordDetected && extracted.query.isEmpty) {
      return _buildWakeOnlyResponse(
        notes,
        activeChecklistId: activeChecklistId,
      );
    }

    return processQuery(
      extracted.query,
      notes,
      activeChecklistId: activeChecklistId,
      lastReferencedItemId: lastReferencedItemId,
    );
  }

  RimmiCommandExecution _buildWakeOnlyResponse(
    List<AppNote> notes, {
    String? activeChecklistId,
  }) {
    final checklists = notes.where((n) => n.isChecklist).toList();
    final active = _selectChecklist(
      checklists,
      '',
      activeChecklistId: activeChecklistId,
    );
    if (active != null && active.remainingCount > 0) {
      final next = active.nextUncheckedItem;
      final count = active.remainingCount;
      return RimmiCommandExecution(
        intent: RimmiIntentType.wakeOnly,
        referencedNote: active,
        nextItem: next,
        spokenReply:
            'Yes, I am listening! ${active.title} has $count '
            'item${count == 1 ? '' : 's'} left'
            '${next != null ? ', starting with ${next.text}' : ''}. '
            'Say done, tell me what you bought, or ask what is next.',
      );
    }

    return const RimmiCommandExecution(
      intent: RimmiIntentType.wakeOnly,
      spokenReply:
          'Yes, I am listening! Ask me what is next, tell me what you bought, or say add milk to checklist.',
    );
  }

  RimmiCommandExecution processQuery(
    String query,
    List<AppNote> notes, {
    String? activeChecklistId,
    String? lastReferencedItemId,
  }) {
    final clean = query.trim();
    if (clean.isEmpty) {
      return _buildWakeOnlyResponse(
        notes,
        activeChecklistId: activeChecklistId,
      );
    }

    final normalized = _normalize(clean);

    // 1. Help intent
    if (RegExp(r'\b(help|what can you do|commands|how to use)\b')
        .hasMatch(normalized)) {
      return const RimmiCommandExecution(
        intent: RimmiIntentType.help,
        spokenReply:
            'You can say: I bought bananas, what is next? Or say: done, skip, analyze my checklists, or add bread to my checklist.',
      );
    }

    // 1b. Analyze / summarize checklists intent
    if (RegExp(
      r'\b(analyze|analyse|summary|overview|status|how many checklists|what checklists do i have|all checklists)\b',
    ).hasMatch(normalized)) {
      return _handleChecklistSummary(
        notes,
        activeChecklistId: activeChecklistId,
      );
    }

    // 2. Create note or checklist intent
    final createMatch = RegExp(
      r'^(?:create|make|new|start|write|add)\s+(?:a\s+|new\s+)?'
      r'(checklist|check list|list|note)\s*(?:called|named|titled|:)?\s*(.*)$',
    ).firstMatch(normalized);
    if (createMatch != null) {
      return _handleCreateNote(
        kindToken: createMatch.group(1) ?? 'note',
        rawBody: clean,
        remainderNormalized: (createMatch.group(2) ?? '').trim(),
      );
    }

    // 3. Add item to checklist intent
    final addToListMatch = RegExp(
      r'^(?:add|put|append|include)\s+(.+?)\s+(?:to|in|into|on)\s+(?:my\s+|the\s+)?(.+)$',
    ).firstMatch(normalized);
    if (addToListMatch != null) {
      final itemRaw = (addToListMatch.group(1) ?? '').trim();
      final listRaw = (addToListMatch.group(2) ?? '').trim();
      if (itemRaw.isNotEmpty) {
        return _handleAddChecklistItem(
          itemRaw,
          listRaw,
          notes,
          activeChecklistId: activeChecklistId,
        );
      }
    }

    final shortAddMatch = RegExp(
      r'^(?:add|remind me to buy|need to buy)\s+(.+)$',
    ).firstMatch(normalized);
    if (shortAddMatch != null) {
      final itemRaw = (shortAddMatch.group(1) ?? '').trim();
      if (itemRaw.isNotEmpty &&
          !itemRaw.startsWith('note') &&
          !itemRaw.startsWith('checklist')) {
        return _handleAddChecklistItem(
          itemRaw,
          '',
          notes,
          activeChecklistId: activeChecklistId,
        );
      }
    }

    // 4. Uncheck item intent
    final isUncheck = RegExp(
      r'\b(uncheck|unmark|undo|reopen|reset|not done|undone|unchecked)\b',
    ).hasMatch(normalized);
    if (isUncheck) {
      return _handleCheckOrUncheck(
        clean: clean,
        normalized: normalized,
        notes: notes,
        markDone: false,
        askNext: false,
        activeChecklistId: activeChecklistId,
        lastReferencedItemId: lastReferencedItemId,
      );
    }

    // Extract optional list filter e.g. "... in my grocery checklist"
    final listHint = _extractListHint(normalized);

    // 4b. Contextual "skip" on current checklist item
    if (RegExp(r'^(?:skip|skip it|skip this|skip that|next after this)$')
        .hasMatch(normalized)) {
      final skipped = _findCandidateById(
        notes,
        checklistId: activeChecklistId,
        itemId: lastReferencedItemId,
      );
      if (skipped != null) {
        final next = skipped.note.nextUncheckedAfterIndex(skipped.index);
        if (next != null) {
          return RimmiCommandExecution(
            intent: RimmiIntentType.nextInChecklist,
            referencedNote: skipped.note,
            matchedItem: skipped.entry,
            nextItem: next,
            spokenReply: 'Skipping ${skipped.entry.text}. Next item in ${skipped.note.title} is ${next.text}.',
          );
        }
        return RimmiCommandExecution(
          intent: RimmiIntentType.nextInChecklist,
          referencedNote: skipped.note,
          matchedItem: skipped.entry,
          spokenReply: 'No other pending items after ${skipped.entry.text} in ${skipped.note.title}.',
        );
      }
    }

    // 5. Check / bought / done + "what's next after X" combinations
    final hasCheckAction = RegExp(
      r'\b(bought|buyed|got|purchased|picked up|check|checked|mark|tick|ticked|done|finish|finished|complete|completed|le liya|kharid liya|ho gaya)\b',
    ).hasMatch(normalized);
    final hasNextCue = RegExp(
      r'\b(next|after|agla|remaining|left|what else|baki)\b',
    ).hasMatch(normalized);

    if (hasCheckAction) {
      return _handleCheckOrUncheck(
        clean: clean,
        normalized: normalized,
        notes: notes,
        markDone: true,
        askNext: hasNextCue ||
            normalized.contains('what') ||
            normalized.contains('say') ||
            normalized.contains('tell'),
        listHint: listHint,
        activeChecklistId: activeChecklistId,
        lastReferencedItemId: lastReferencedItemId,
      );
    }

    // 6. "What's next after <item>?" (query next relative to a specific item)
    final afterMatch = RegExp(
      r'\b(?:next|thing|item|comes)\s+after\s+(.+)$',
    ).firstMatch(normalized);
    if (afterMatch != null) {
      var targetPhrase = (afterMatch.group(1) ?? '').trim();
      if (listHint.isNotEmpty) {
        targetPhrase = targetPhrase
            .replaceAll(RegExp(r'\b(?:in|on|from)\s+(?:my\s+|the\s+)?.*$'), '')
            .trim();
      }
      final candidate = _findBestItemMatch(
        itemQuery: targetPhrase,
        fullNormalized: normalized,
        listHint: listHint,
        notes: notes,
        preferUnchecked: false,
        activeChecklistId: activeChecklistId,
      );
      if (candidate != null) {
        final next = candidate.note.nextUncheckedAfterIndex(candidate.index);
        if (next != null) {
          return RimmiCommandExecution(
            intent: RimmiIntentType.nextInChecklist,
            referencedNote: candidate.note,
            matchedItem: candidate.entry,
            nextItem: next,
            spokenReply:
                'After ${candidate.entry.text} in ${candidate.note.title}, next is ${next.text}.',
          );
        }
        return RimmiCommandExecution(
          intent: RimmiIntentType.nextInChecklist,
          referencedNote: candidate.note,
          matchedItem: candidate.entry,
          spokenReply:
              'There are no more unchecked items after ${candidate.entry.text} in ${candidate.note.title}.',
        );
      }
    }

    // 7. General "what's next" / "what's left in my checklist"
    if (hasNextCue ||
        RegExp(r'\b(need to buy|to buy|pending|unfinished)\b')
            .hasMatch(normalized)) {
      return _handleRemainingQuery(
        listHint: listHint,
        notes: notes,
        activeChecklistId: activeChecklistId,
      );
    }

    // 8. Read note / checklist aloud
    if (RegExp(r'\b(read|open|show|tell me my|what are my|list my)\b')
        .hasMatch(normalized)) {
      return _handleReadNotes(normalized: normalized, listHint: listHint, notes: notes);
    }

    // 9. Implicit item name fallback: if user just said an item name or
    // "bananas done", try matching against unchecked checklist items cleanly.
    final implicitCandidate = _findBestItemMatch(
      itemQuery: '',
      fullNormalized: normalized,
      listHint: listHint,
      notes: notes,
      preferUnchecked: true,
      activeChecklistId: activeChecklistId,
    );
    if (implicitCandidate != null && implicitCandidate.score >= 30) {
      return _applyChecklistToggle(
        candidate: implicitCandidate,
        markDone: true,
        askNext: true,
      );
    }

    return const RimmiCommandExecution(
      intent: RimmiIntentType.unknown,
      spokenReply:
          'Sorry, I did not catch a note or checklist command. Try saying: I bought bananas, what is next? Or add milk to my checklist.',
    );
  }

  RimmiCommandExecution _handleCreateNote({
    required String kindToken,
    required String rawBody,
    required String remainderNormalized,
  }) {
    final isChecklist = kindToken.contains('list');
    // Extract original-casing substring after the keyword
    final originalMatch = RegExp(
      r'^(?:create|make|new|start|write|add)\s+(?:a\s+|new\s+)?'
      r'(?:checklist|check list|list|note)\s*(?:called|named|titled|:)?\s*(.*)$',
      caseSensitive: false,
    ).firstMatch(rawBody.trim());
    final rawText = (originalMatch?.group(1) ?? remainderNormalized).trim();
    final now = DateTime.now();

    if (isChecklist) {
      final title = rawText.isNotEmpty
          ? _toTitleCase(rawText)
          : 'My Checklist';
      final note = AppNote(
        id: 'note_${now.microsecondsSinceEpoch}',
        title: title,
        kind: NoteKind.checklist,
        createdAt: now,
        updatedAt: now,
      );
      return RimmiCommandExecution(
        intent: RimmiIntentType.createNote,
        createdNote: note,
        didMutate: true,
        spokenReply: 'Created a new checklist named $title.',
      );
    }

    final noteTitle = rawText.isEmpty
        ? 'Quick Note'
        : rawText.split(RegExp(r'\s+')).take(4).join(' ');
    final note = AppNote(
      id: 'note_${now.microsecondsSinceEpoch}',
      title: _toTitleCase(noteTitle),
      kind: NoteKind.note,
      content: rawText,
      createdAt: now,
      updatedAt: now,
    );
    return RimmiCommandExecution(
      intent: RimmiIntentType.createNote,
      createdNote: note,
      didMutate: true,
      spokenReply: rawText.isEmpty
          ? 'Created a new blank note.'
          : 'Saved a new note: $rawText.',
    );
  }

  RimmiCommandExecution _handleChecklistSummary(
    List<AppNote> notes, {
    String? activeChecklistId,
  }) {
    final checklists = notes.where((n) => n.isChecklist).toList();
    if (checklists.isEmpty) {
      return const RimmiCommandExecution(
        intent: RimmiIntentType.checklistSummary,
        spokenReply:
            'You do not have any checklists yet. Say add milk to checklist to start one.',
      );
    }

    final pendingLists =
        checklists.where((c) => c.remainingCount > 0).toList();
    if (pendingLists.isEmpty) {
      return RimmiCommandExecution(
        intent: RimmiIntentType.checklistSummary,
        referencedNote: checklists.first,
        spokenReply:
            'Great job! All ${checklists.length} checklist${checklists.length == 1 ? '' : 's'} are completely done.',
      );
    }

    final primary = _selectChecklist(
          pendingLists,
          '',
          activeChecklistId: activeChecklistId,
        ) ??
        pendingLists.first;
    final next = primary.nextUncheckedItem;
    final totalPending =
        pendingLists.fold<int>(0, (sum, c) => sum + c.remainingCount);

    final summary = pendingLists.length == 1
        ? '${primary.title} has ${primary.remainingCount} item${primary.remainingCount == 1 ? '' : 's'} left'
        : 'You have $totalPending pending items across ${pendingLists.length} checklists. Top list is ${primary.title} with ${primary.remainingCount} left';

    return RimmiCommandExecution(
      intent: RimmiIntentType.checklistSummary,
      referencedNote: primary,
      nextItem: next,
      spokenReply: next != null
          ? '$summary. Next item is ${next.text}.'
          : '$summary.',
    );
  }

  _ChecklistCandidate? _findCandidateById(
    List<AppNote> notes, {
    String? checklistId,
    String? itemId,
  }) {
    if (itemId == null || itemId.isEmpty) return null;
    final lists = notes.where((n) => n.isChecklist).toList();
    if (checklistId != null && checklistId.isNotEmpty) {
      for (final note in lists) {
        if (note.id != checklistId) continue;
        final idx = note.checklist.indexWhere((e) => e.id == itemId);
        if (idx >= 0) {
          return _ChecklistCandidate(
            note: note,
            index: idx,
            entry: note.checklist[idx],
            score: 100,
          );
        }
      }
    }
    for (final note in lists) {
      final idx = note.checklist.indexWhere((e) => e.id == itemId);
      if (idx >= 0) {
        return _ChecklistCandidate(
          note: note,
          index: idx,
          entry: note.checklist[idx],
          score: 80,
        );
      }
    }
    return null;
  }

  RimmiCommandExecution _handleAddChecklistItem(
    String itemRaw,
    String listHint,
    List<AppNote> notes, {
    String? activeChecklistId,
  }) {
    final cleanedItem = _toTitleCase(itemRaw);
    final checklists = notes.where((n) => n.isChecklist).toList();
    final target = _selectChecklist(
      checklists,
      listHint,
      activeChecklistId: activeChecklistId,
    );

    if (target == null) {
      final now = DateTime.now();
      final title = listHint.isNotEmpty && !_isGenericListName(listHint)
          ? _toTitleCase(_stripListSuffix(listHint))
          : 'My Checklist';
      final newEntry = ChecklistEntry(
        id: 'item_${now.microsecondsSinceEpoch}',
        text: cleanedItem,
      );
      final newNote = AppNote(
        id: 'note_${now.microsecondsSinceEpoch + 1}',
        title: title,
        kind: NoteKind.checklist,
        checklist: [newEntry],
        createdAt: now,
        updatedAt: now,
      );
      return RimmiCommandExecution(
        intent: RimmiIntentType.addItem,
        createdNote: newNote,
        matchedItem: newEntry,
        didMutate: true,
        spokenReply: 'Created checklist $title and added $cleanedItem.',
      );
    }

    final newEntry = ChecklistEntry(
      id: 'item_${DateTime.now().microsecondsSinceEpoch}',
      text: cleanedItem,
    );
    final updated = target.copyWith(
      checklist: [...target.checklist, newEntry],
      updatedAt: DateTime.now(),
    );
    return RimmiCommandExecution(
      intent: RimmiIntentType.addItem,
      updatedNote: updated,
      matchedItem: newEntry,
      didMutate: true,
      spokenReply: 'Added $cleanedItem to ${target.title}.',
    );
  }

  RimmiCommandExecution _handleCheckOrUncheck({
    required String clean,
    required String normalized,
    required List<AppNote> notes,
    required bool markDone,
    required bool askNext,
    String listHint = '',
    String? activeChecklistId,
    String? lastReferencedItemId,
  }) {
    final checklists = notes.where((n) => n.isChecklist).toList();
    if (checklists.isEmpty) {
      return const RimmiCommandExecution(
        intent: RimmiIntentType.checkItem,
        spokenReply:
            'You do not have any checklists yet. Say add milk to checklist to create one.',
      );
    }

    final extractedPhrase = _extractItemQueryPhrase(normalized);
    var candidate = _findBestItemMatch(
      itemQuery: extractedPhrase,
      fullNormalized: normalized,
      listHint: listHint,
      notes: notes,
      preferUnchecked: markDone,
      activeChecklistId: activeChecklistId,
    );

    if (candidate == null && extractedPhrase.isEmpty) {
      candidate = _findCandidateById(
        notes,
        checklistId: activeChecklistId,
        itemId: lastReferencedItemId,
      );
      if (candidate == null && markDone) {
        final activeList = _selectChecklist(
          checklists,
          listHint,
          activeChecklistId: activeChecklistId,
        );
        if (activeList != null) {
          final nextIdx = activeList.checklist.indexWhere((e) => !e.isDone);
          if (nextIdx >= 0) {
            candidate = _ChecklistCandidate(
              note: activeList,
              index: nextIdx,
              entry: activeList.checklist[nextIdx],
              score: 35,
            );
          }
        }
      }
    }

    if (candidate == null) {
      return RimmiCommandExecution(
        intent:
            markDone ? RimmiIntentType.checkItem : RimmiIntentType.uncheckItem,
        spokenReply: extractedPhrase.isNotEmpty
            ? 'I could not find "$extractedPhrase" in your checklists.'
            : 'I could not tell which checklist item you meant.',
      );
    }

    return _applyChecklistToggle(
      candidate: candidate,
      markDone: markDone,
      askNext: askNext,
    );
  }

  RimmiCommandExecution _applyChecklistToggle({
    required _ChecklistCandidate candidate,
    required bool markDone,
    required bool askNext,
  }) {
    final items = [...candidate.note.checklist];
    final updatedEntry = candidate.entry.copyWith(isDone: markDone);
    items[candidate.index] = updatedEntry;

    final updatedNote = candidate.note.copyWith(
      checklist: items,
      updatedAt: DateTime.now(),
    );

    if (!markDone) {
      return RimmiCommandExecution(
        intent: RimmiIntentType.uncheckItem,
        updatedNote: updatedNote,
        matchedItem: updatedEntry,
        didMutate: true,
        spokenReply:
            'Marked ${updatedEntry.text} as not done in ${updatedNote.title}.',
      );
    }

    final next = updatedNote.nextUncheckedAfterIndex(candidate.index);
    final String reply;
    if (next == null) {
      reply =
          'Checked off ${updatedEntry.text} in ${updatedNote.title}. All items are complete!';
    } else if (askNext) {
      reply =
          'Checked off ${updatedEntry.text} in ${updatedNote.title}. Next item is ${next.text}.';
    } else {
      reply =
          'Checked off ${updatedEntry.text} in ${updatedNote.title}. Next up is ${next.text}.';
    }

    return RimmiCommandExecution(
      intent: RimmiIntentType.checkItem,
      updatedNote: updatedNote,
      matchedItem: updatedEntry,
      nextItem: next,
      didMutate: true,
      spokenReply: reply,
    );
  }

  RimmiCommandExecution _handleRemainingQuery({
    required String listHint,
    required List<AppNote> notes,
    String? activeChecklistId,
  }) {
    final checklists = notes.where((n) => n.isChecklist).toList();
    if (checklists.isEmpty) {
      return const RimmiCommandExecution(
        intent: RimmiIntentType.remainingChecklist,
        spokenReply: 'You do not have any checklists yet.',
      );
    }

    final target = _selectChecklist(
      checklists,
      listHint,
      activeChecklistId: activeChecklistId,
    );
    if (target == null) {
      return const RimmiCommandExecution(
        intent: RimmiIntentType.remainingChecklist,
        spokenReply: 'No matching checklist found.',
      );
    }

    final remaining = target.checklist.where((e) => !e.isDone).toList();
    if (remaining.isEmpty) {
      return RimmiCommandExecution(
        intent: RimmiIntentType.remainingChecklist,
        referencedNote: target,
        spokenReply: '${target.title} has no remaining items. Everything is done!',
      );
    }

    final next = remaining.first;
    final preview = remaining.take(4).map((e) => e.text).join(', ');
    final extra = remaining.length > 4
        ? ', and ${remaining.length - 4} more'
        : '';

    return RimmiCommandExecution(
      intent: RimmiIntentType.remainingChecklist,
      referencedNote: target,
      nextItem: next,
      spokenReply: remaining.length == 1
          ? 'Only 1 item left in ${target.title}: ${next.text}.'
          : 'Next in ${target.title} is ${next.text}. ${remaining.length} items left: $preview$extra.',
    );
  }

  RimmiCommandExecution _handleReadNotes({
    required String normalized,
    required String listHint,
    required List<AppNote> notes,
  }) {
    if (notes.isEmpty) {
      return const RimmiCommandExecution(
        intent: RimmiIntentType.readNote,
        spokenReply: 'You do not have any saved notes or checklists yet.',
      );
    }

    AppNote? target;
    final queryHint = listHint.isNotEmpty && !_isGenericListName(listHint)
        ? listHint
        : normalized
            .replaceAll(
              RegExp(r'\b(read|open|show|tell|me|my|the|notes|note|checklist|list|aloud|about)\b'),
              ' ',
            )
            .trim();

    if (queryHint.isNotEmpty) {
      target = _bestNoteByTitle(notes, queryHint);
    }
    target ??= notes.first;

    if (target.isChecklist) {
      final remaining = target.checklist.where((e) => !e.isDone).toList();
      if (target.checklist.isEmpty) {
        return RimmiCommandExecution(
          intent: RimmiIntentType.readNote,
          referencedNote: target,
          spokenReply: '${target.title} checklist is currently empty.',
        );
      }
      if (remaining.isEmpty) {
        return RimmiCommandExecution(
          intent: RimmiIntentType.readNote,
          referencedNote: target,
          spokenReply: 'All ${target.totalCount} items in ${target.title} are completed.',
        );
      }
      final itemsText = remaining.take(6).map((e) => e.text).join(', ');
      final extra = remaining.length > 6
          ? ', and ${remaining.length - 6} more'
          : '';
      return RimmiCommandExecution(
        intent: RimmiIntentType.readNote,
        referencedNote: target,
        nextItem: remaining.first,
        spokenReply:
            '${target.title} has ${remaining.length} unchecked items: $itemsText$extra.',
      );
    }

    final body = target.content.trim();
    return RimmiCommandExecution(
      intent: RimmiIntentType.readNote,
      referencedNote: target,
      spokenReply: body.isEmpty
          ? 'Note ${target.title} is empty.'
          : '${target.title}. $body',
    );
  }

  AppNote? _selectChecklist(
    List<AppNote> checklists,
    String listHint, {
    String? activeChecklistId,
  }) {
    if (checklists.isEmpty) return null;
    if (listHint.isNotEmpty && !_isGenericListName(listHint)) {
      final byTitle = _bestNoteByTitle(checklists, _stripListSuffix(listHint));
      if (byTitle != null) return byTitle;
    }
    if (activeChecklistId != null && activeChecklistId.isNotEmpty) {
      for (final note in checklists) {
        if (note.id == activeChecklistId && note.remainingCount > 0) {
          return note;
        }
      }
    }
    // Prefer a checklist that still has unchecked items
    for (final note in checklists) {
      if (note.remainingCount > 0) return note;
    }
    return checklists.first;
  }

  AppNote? _bestNoteByTitle(List<AppNote> notes, String hint) {
    final hintTokens = _meaningfulTokens(_normalize(hint));
    if (hintTokens.isEmpty) return null;

    AppNote? best;
    var bestScore = 0;
    for (final note in notes) {
      final titleNorm = _normalize(note.title);
      final titleTokens = _meaningfulTokens(titleNorm);
      var score = 0;
      if (titleNorm == hintTokens.join(' ')) {
        score += 100;
      } else if (titleNorm.contains(hintTokens.join(' '))) {
        score += 60;
      }
      for (final token in hintTokens) {
        if (titleTokens.any((t) => _tokensEquivalent(t, token))) {
          score += 25;
        }
      }
      if (score > bestScore) {
        bestScore = score;
        best = note;
      }
    }
    return bestScore > 0 ? best : null;
  }

  _ChecklistCandidate? _findBestItemMatch({
    required String itemQuery,
    required String fullNormalized,
    required String listHint,
    required List<AppNote> notes,
    required bool preferUnchecked,
    String? activeChecklistId,
  }) {
    var candidateLists = notes.where((n) => n.isChecklist).toList();
    if (candidateLists.isEmpty) return null;

    if (listHint.isNotEmpty && !_isGenericListName(listHint)) {
      final matchedList =
          _bestNoteByTitle(candidateLists, _stripListSuffix(listHint));
      if (matchedList != null) {
        candidateLists = [matchedList];
      }
    }

    final phraseTokens = _meaningfulTokens(itemQuery);
    final sentenceTokens = _meaningfulTokens(fullNormalized);

    _ChecklistCandidate? best;
    var bestScore = 0;

    for (final note in candidateLists) {
      for (var i = 0; i < note.checklist.length; i++) {
        final entry = note.checklist[i];
        final entryNorm = _normalize(entry.text);
        if (entryNorm.isEmpty) continue;
        final entryTokens = _meaningfulTokens(entryNorm);

        var score = 0;

        // Direct phrase match
        if (itemQuery.isNotEmpty) {
          if (entryNorm == itemQuery) {
            score += 120;
          } else if (entryNorm.contains(itemQuery) ||
              itemQuery.contains(entryNorm)) {
            score += 80;
          }
          for (final et in entryTokens) {
            for (final pt in phraseTokens) {
              if (_tokensEquivalent(et, pt)) {
                score += 40;
              }
            }
          }
        }

        // Full utterance match (useful when multi-clause sentences include item)
        if (fullNormalized.contains(entryNorm)) {
          score += 65;
        }
        for (final et in entryTokens) {
          if (sentenceTokens.any((st) => _tokensEquivalent(et, st))) {
            score += 30;
          }
        }

        if (score == 0) continue;

        if (preferUnchecked && !entry.isDone) {
          score += 12;
        } else if (!preferUnchecked && entry.isDone) {
          score += 6;
        }

        if (note.isPinned) score += 4;
        if (activeChecklistId != null && note.id == activeChecklistId) {
          score += 8;
        }

        final noteTitleNorm = _normalize(note.title);
        if (noteTitleNorm.isNotEmpty && fullNormalized.contains(noteTitleNorm)) {
          score += 20;
        }

        if (score > bestScore) {
          bestScore = score;
          best = _ChecklistCandidate(
            note: note,
            index: i,
            entry: entry,
            score: score,
          );
        }
      }
    }

    return bestScore >= 25 ? best : null;
  }

  String _extractListHint(String normalized) {
    final match = RegExp(
      r'\b(?:in|from|on)\s+(?:my\s+|the\s+)?([a-z0-9\s]+)$',
    ).firstMatch(normalized);
    if (match == null) return '';
    return (match.group(1) ?? '').trim();
  }

  String _extractItemQueryPhrase(String normalized) {
    final patterns = <RegExp>[
      RegExp(
        r'\b(?:bought|buyed|got|purchased|picked up|check off|checked off|check|mark|tick|done with|finished|completed)\s+([a-z0-9\s]+?)(?:\s*(?:,|;|now|then|and|off|done|in|from|on|what|whats|$))',
      ),
      RegExp(
        r'\bafter\s+([a-z0-9\s]+?)(?:\s+(?:in|from|on)\b|$)',
      ),
      RegExp(
        r'\b(?:uncheck|unmark|undo|reopen|reset)\s+([a-z0-9\s]+?)(?:\s+(?:in|from|on)\b|$)',
      ),
    ];

    for (final pattern in patterns) {
      final match = pattern.firstMatch(normalized);
      if (match != null) {
        final raw = (match.group(1) ?? '').trim();
        final tokens = _meaningfulTokens(raw);
        if (tokens.isNotEmpty) {
          return tokens.join(' ');
        }
      }
    }
    return '';
  }

  bool _isGenericListName(String raw) {
    return _genericListNames.contains(_normalize(raw));
  }

  String _stripListSuffix(String raw) {
    return raw
        .replaceAll(RegExp(r'\b(checklist|check list|list)\b'), '')
        .trim();
  }

  List<String> _meaningfulTokens(String normalized) {
    return normalized
        .split(RegExp(r'\s+'))
        .where((t) => t.isNotEmpty && !_stopWords.contains(t))
        .toList();
  }

  bool _tokensEquivalent(String a, String b) {
    if (a == b) return true;
    return _singularize(a) == _singularize(b);
  }

  String _singularize(String word) {
    if (word.length > 4 && word.endsWith('ies')) {
      return '${word.substring(0, word.length - 3)}y';
    }
    if (word.length > 4 && word.endsWith('es')) {
      return word.substring(0, word.length - 2);
    }
    if (word.length > 3 && word.endsWith('s')) {
      return word.substring(0, word.length - 1);
    }
    return word;
  }

  String _normalize(String input) {
    return input
        .toLowerCase()
        .replaceAll("what's", 'whats')
        .replaceAll("'s", '')
        .replaceAll(RegExp(r'[^a-z0-9\s]'), ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .replaceAll('check list', 'checklist')
        .trim();
  }

  String _toTitleCase(String text) {
    final cleaned = text.trim();
    if (cleaned.isEmpty) return '';
    return cleaned
        .split(RegExp(r'\s+'))
        .map((w) => w.isEmpty
            ? w
            : '${w[0].toUpperCase()}${w.length > 1 ? w.substring(1) : ''}')
        .join(' ');
  }
}
