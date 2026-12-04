import 'package:flutter/material.dart';
import '../services/rimmi_command_processor.dart';
import '../services/rimmi_voice_assistant.dart';
import 'family_scope.dart';

Future<void> showRimmiAssistantSheet(
  BuildContext context, {
  bool autoStartListening = false,
}) async {
  final controller = FamilyScope.read(context);
  final assistant = RimmiVoiceAssistant()..attachController(controller);

  if (autoStartListening && !assistant.handsFreeMode) {
    // Fire without blocking the sheet entrance animation.
    assistant.startPushToTalk();
  }

  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => const _RimmiAssistantSheet(),
  );
}

class _RimmiAssistantSheet extends StatefulWidget {
  const _RimmiAssistantSheet();

  @override
  State<_RimmiAssistantSheet> createState() => _RimmiAssistantSheetState();
}

class _RimmiAssistantSheetState extends State<_RimmiAssistantSheet> {
  final TextEditingController _textController = TextEditingController();
  final RimmiVoiceAssistant _assistant = RimmiVoiceAssistant();

  static const List<String> _sampleCommands = [
    'Analyze my checklists',
    "I bought bananas, what's next?",
    'Done',
    "What's left in my checklist?",
  ];

  @override
  void dispose() {
    _textController.dispose();
    super.dispose();
  }

  Future<void> _submitTextCommand(String text) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return;
    _textController.clear();
    await _assistant.runTextCommand(trimmed);
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return ListenableBuilder(
      listenable: _assistant,
      builder: (context, _) {
        final isListening = _assistant.isListening;
        final isSpeaking = _assistant.isSpeakingReply;
        final handsFree = _assistant.handsFreeMode;

        return Container(
          padding: EdgeInsets.fromLTRB(20, 12, 20, 20 + bottomInset),
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(context).size.height * 0.85,
          ),
          decoration: const BoxDecoration(
            color: Color(0xFFFFF8F6),
            borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
          ),
          child: SafeArea(
            top: false,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Container(
                      width: 42,
                      height: 4,
                      decoration: BoxDecoration(
                        color: const Color(0xFFD1D5DB),
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),

                  // Title Row + Hands-Free Switch
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [Color(0xFFFF6B6B), Color(0xFFFF8A80)],
                          ),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: const Icon(
                          Icons.graphic_eq_rounded,
                          color: Colors.white,
                          size: 22,
                        ),
                      ),
                      const SizedBox(width: 12),
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Rimmi Assistant',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF1E2238),
                              ),
                            ),
                            Text(
                              'Say "Hey Rimmi" or tap the mic',
                              style: TextStyle(
                                fontSize: 12,
                                color: Color(0xFF6B7280),
                              ),
                            ),
                          ],
                        ),
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Switch(
                            value: handsFree,
                            activeTrackColor: const Color(0xFFFF6B6B),
                            onChanged: (val) =>
                                _assistant.setHandsFreeMode(val),
                          ),
                          const Text(
                            'Hey Rimmi',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFF6B7280),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // Mic Orb + Live Transcript Box
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 18,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: isListening
                            ? const Color(0xFFFF6B6B)
                            : const Color(0xFFFF6B6B).withValues(alpha: 0.16),
                        width: isListening ? 1.5 : 1,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFFFF6B6B).withValues(
                            alpha: isListening ? 0.16 : 0.06,
                          ),
                          blurRadius: 16,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                    child: Column(
                      children: [
                        GestureDetector(
                          onTap: () {
                            if (isListening || isSpeaking) {
                              _assistant.stopAllListening();
                            } else {
                              _assistant.startPushToTalk();
                            }
                          },
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 220),
                            width: isListening ? 78 : 70,
                            height: isListening ? 78 : 70,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: LinearGradient(
                                colors: isListening
                                    ? const [
                                        Color(0xFFFF4D4D),
                                        Color(0xFFFF7A6B),
                                      ]
                                    : isSpeaking
                                        ? const [
                                            Color(0xFF6366F1),
                                            Color(0xFF818CF8),
                                          ]
                                        : const [
                                            Color(0xFFFF6B6B),
                                            Color(0xFFFF8A80),
                                          ],
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: const Color(0xFFFF6B6B)
                                      .withValues(alpha: isListening ? 0.45 : 0.25),
                                  blurRadius: isListening ? 22 : 12,
                                  spreadRadius: isListening ? 4 : 0,
                                ),
                              ],
                            ),
                            child: Icon(
                              isListening
                                  ? Icons.stop_rounded
                                  : isSpeaking
                                      ? Icons.volume_up_rounded
                                      : Icons.mic_rounded,
                              color: Colors.white,
                              size: 32,
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          _assistant.liveTranscript.isNotEmpty
                              ? '"${_assistant.liveTranscript}"'
                              : (_assistant.statusMessage ??
                                  'Tap the mic and say e.g. "I bought bananas, what\'s next?"'),
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: _assistant.liveTranscript.isNotEmpty
                                ? FontWeight.w600
                                : FontWeight.w500,
                            color: const Color(0xFF1E2238),
                            height: 1.35,
                          ),
                        ),
                        if (_assistant.errorMessage != null) ...[
                          const SizedBox(height: 8),
                          Text(
                            _assistant.errorMessage!,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 12,
                              color: Colors.redAccent,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),

                  if (_assistant.isBackgroundWakeSupported) ...[
                    Container(
                      margin: const EdgeInsets.only(bottom: 14),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color:
                              const Color(0xFFFF6B6B).withValues(alpha: 0.16),
                        ),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.phonelink_ring_rounded,
                            size: 20,
                            color: Color(0xFFFF6B6B),
                          ),
                          const SizedBox(width: 10),
                          const Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Listen When Phone Nearby',
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                    color: Color(0xFF1E2238),
                                  ),
                                ),
                                Text(
                                  'Keeps "Hey Rimmi" active when minimized',
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: Color(0xFF6B7280),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Switch(
                            value: _assistant.backgroundWakeEnabled,
                            activeTrackColor: const Color(0xFFFF6B6B),
                            onChanged: (val) =>
                                _assistant.setBackgroundWakeEnabled(val),
                          ),
                        ],
                      ),
                    ),
                  ],

                  // Quick Suggestion Chips
                  const Text(
                    'Try asking Rimmi',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF6B7280),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: _sampleCommands.map((cmd) {
                      return ActionChip(
                        label: Text(
                          cmd,
                          style: const TextStyle(
                            fontSize: 12,
                            color: Color(0xFF1E2238),
                          ),
                        ),
                        backgroundColor: Colors.white,
                        side: BorderSide(
                          color: const Color(0xFFFF6B6B).withValues(alpha: 0.24),
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(18),
                        ),
                        onPressed: () => _submitTextCommand(cmd),
                      );
                    }).toList(),
                  ),

                  // Recent Conversation Turns
                  if (_assistant.history.isNotEmpty) ...[
                    const SizedBox(height: 16),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Recent Voice Actions',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF6B7280),
                          ),
                        ),
                        TextButton(
                          onPressed: _assistant.clearHistory,
                          style: TextButton.styleFrom(
                            foregroundColor: const Color(0xFFFF6B6B),
                            padding: EdgeInsets.zero,
                            minimumSize: const Size(0, 24),
                          ),
                          child: const Text(
                            'Clear',
                            style: TextStyle(fontSize: 12),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    ..._assistant.history.take(3).map((turn) {
                      return _buildTurnCard(turn);
                    }),
                  ],

                  const SizedBox(height: 14),
                  // Typed Command Input Fallback
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: const Color(0xFFFF6B6B).withValues(alpha: 0.22),
                      ),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _textController,
                            textInputAction: TextInputAction.send,
                            onSubmitted: _submitTextCommand,
                            style: const TextStyle(
                              fontSize: 14,
                              color: Color(0xFF1E2238),
                            ),
                            decoration: const InputDecoration(
                              hintText: 'Or type a command for Rimmi...',
                              hintStyle: TextStyle(
                                color: Color(0xFF9CA3AF),
                                fontSize: 13,
                              ),
                              border: InputBorder.none,
                            ),
                          ),
                        ),
                        IconButton(
                          icon: const Icon(
                            Icons.send_rounded,
                            color: Color(0xFFFF6B6B),
                          ),
                          tooltip: 'Send command to Rimmi',
                          onPressed: () =>
                              _submitTextCommand(_textController.text),
                        ),
                      ],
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

  Widget _buildTurnCard(RimmiTurn turn) {
    final exec = turn.execution;
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: const Color(0xFFFF6B6B).withValues(alpha: 0.14),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'You: "${turn.userText}"',
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: Color(0xFF6B7280),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            exec.spokenReply,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: Color(0xFF1E2238),
            ),
          ),
          if (exec.didMutate && exec.intent == RimmiIntentType.checkItem) ...[
            const SizedBox(height: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: const Color(0xFFECFDF5),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                exec.nextItem != null
                    ? 'Checked "${exec.matchedItem?.text}" • Next: ${exec.nextItem!.text}'
                    : 'Checked "${exec.matchedItem?.text}" • All done!',
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF047857),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
