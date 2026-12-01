import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/family_member.dart';
import '../models/reminder_payload.dart';
import '../models/special_date.dart';
import '../services/voice_assistant_service.dart';
import '../services/voice_script_generator.dart';
import '../utils/age_calculator.dart';
import '../utils/date_utils.dart';
import '../utils/image_helper.dart';
import '../widgets/family_scope.dart';
import '../widgets/animations/fade_slide_animation.dart';
import '../widgets/app_background.dart';
import '../widgets/smart_reminder_assistant_sheet.dart';
import 'edit_member_screen.dart';

class MemberDetailsScreen extends StatefulWidget {
  final String memberId;

  const MemberDetailsScreen({super.key, required this.memberId});

  @override
  State<MemberDetailsScreen> createState() => _MemberDetailsScreenState();
}

class _MemberDetailsScreenState extends State<MemberDetailsScreen> {
  ReminderNotificationPayload _buildPayloadForSpecialDate(
    FamilyMember member,
    SpecialDate special,
    UpcomingSpecialDateInfo info,
    String languageCode,
  ) {
    final daysBefore = info.daysRemaining == 1 ? 1 : 0;
    final ageOrYears = special.type == SpecialDateType.birthday
        ? AgeCalculator.calculateUpcomingBirthday(special.date).turningAge
        : info.yearsElapsed;
    final content = VoiceScriptGenerator.generateNotificationContent(
      member: member,
      specialDate: special,
      daysBefore: daysBefore,
      ageOrYears: ageOrYears,
    );
    final script = VoiceScriptGenerator.generateVoiceAnnouncement(
      member: member,
      specialDate: special,
      daysBefore: daysBefore,
      languageCode: languageCode,
      ageOrYears: ageOrYears,
    );
    return ReminderNotificationPayload(
      memberId: member.id,
      memberName: member.name,
      relation: member.relation,
      specialDateId: special.id,
      occasionTitle: special.title,
      occasionType: special.type,
      daysBefore: daysBefore,
      ageOrYears: ageOrYears,
      notifTitle: content.title,
      notifBody: content.body,
      voiceScript: script,
      triggerKey: 'manual_${special.id}',
    );
  }

  Future<void> _navigateToEdit(
    BuildContext context,
    FamilyMember member,
  ) async {
    final updated = await Navigator.push<FamilyMember>(
      context,
      MaterialPageRoute(builder: (context) => EditMemberScreen(member: member)),
    );

    if (updated != null && mounted) {
      setState(() {});
    }
  }

  Future<void> _confirmDelete(BuildContext context, FamilyMember member) async {
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    final controller = FamilyScope.read(context);

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: const Text('Delete Member?'),
        content: Text(
          'Are you sure you want to delete ${member.name} from your family list?',
          style: const TextStyle(color: Color(0xFF64748B)),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text(
              'Cancel',
              style: TextStyle(color: Color(0xFF64748B)),
            ),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFFEF4444),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      final success = await controller.deleteMember(member.id);

      if (success) {
        messenger.showSnackBar(
          SnackBar(
            content: Text('${member.name} deleted'),
            behavior: SnackBarBehavior.floating,
          ),
        );
        navigator.pop();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final controller = FamilyScope.of(context);
    final member = controller.getMemberById(widget.memberId);

    if (member == null) {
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
            title: const Text(
              'Member Details',
              style: TextStyle(color: Color(0xFF1E2238)),
            ),
          ),
          body: const Center(
            child: Text(
              'Member not found or deleted.',
              style: TextStyle(color: Color(0xFF6B7280)),
            ),
          ),
        ),
      );
    }

    final dob = member.primaryBirthday;
    final age = dob != null ? AgeCalculator.calculateAge(dob) : null;
    final formattedDob = dob != null
        ? AppDateFormatter.formatDate(dob)
        : 'Not provided';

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
          title: const Text(
            'Member Details',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Color(0xFF1E2238),
            ),
          ),
          centerTitle: true,
          actions: [
            IconButton(
              icon: const Icon(
                Icons.more_horiz_rounded,
                color: Color(0xFF1E2238),
              ),
              onPressed: () => _navigateToEdit(context, member),
            ),
          ],
        ),
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
            children: [
            // Profile Header Card (Soft peach-coral glow)
            FadeSlideAnimation(
              delay: const Duration(milliseconds: 0),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 24),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(
                    color: const Color(0xFFFF6B6B).withValues(alpha: 0.15),
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF1E2238).withValues(alpha: 0.04),
                      blurRadius: 10,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    GestureDetector(
                      onTap: () {
                        if (member.profileImagePath != null &&
                            member.profileImagePath!.isNotEmpty) {
                          showFullScreenProfileImage(
                            context,
                            member.profileImagePath,
                            member.name,
                          );
                        }
                      },
                      child: Container(
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFFF0ED),
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: const Color(
                              0xFFFF6B6B,
                            ).withValues(alpha: 0.2),
                          ),
                        ),
                        child: CircleAvatar(
                          radius: 38,
                          backgroundColor: const Color(
                            0xFFFF6B6B,
                          ).withValues(alpha: 0.15),
                          backgroundImage: getProfileImageProvider(
                            member.profileImagePath,
                          ),
                          child:
                              getProfileImageProvider(
                                    member.profileImagePath,
                                  ) ==
                                  null
                              ? Text(
                                  _getInitials(member.name),
                                  style: const TextStyle(
                                    fontSize: 24,
                                    fontWeight: FontWeight.bold,
                                    color: Color(0xFFFF6B6B),
                                  ),
                                )
                              : null,
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      member.name,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF1E2238),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      member.relation,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFFFF6B6B),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),

            FadeSlideAnimation(
              delay: const Duration(milliseconds: 50),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: const Color(0xFFFF6B6B).withValues(alpha: 0.12),
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF1E2238).withValues(alpha: 0.03),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    _buildDetailRow(
                      icon: Icons.calendar_today_outlined,
                      label: 'Date',
                      value: formattedDob,
                    ),
                    Divider(
                      height: 1,
                      color: const Color(0xFF1E2238).withValues(alpha: 0.06),
                    ),
                    _buildDetailRow(
                      icon: Icons.access_time_rounded,
                      label: 'Age',
                      value: age != null ? '$age Years' : 'Not provided',
                    ),
                  ],
                ),
              ),
            ),

            // --- SPECIAL DATES SECTION ---
            if (member.specialDates.isNotEmpty) ...[
              const SizedBox(height: 16),
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 8),
                child: Text(
                  'Special Dates & Milestones',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF1E2238),
                  ),
                ),
              ),
              ...member.specialDates.asMap().entries.map((entry) {
                final index = entry.key;
                final special = entry.value;
                final info = AgeCalculator.calculateUpcomingSpecialDate(
                  special.date,
                );
                final formatted = AppDateFormatter.formatDate(special.date);
                final isAnniversary =
                    special.type == SpecialDateType.anniversary ||
                    special.type == SpecialDateType.marriage;

                return FadeSlideAnimation(
                  delay: Duration(milliseconds: (150 + (50 * index)).toInt()),
                  child: Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: const Color(0xFFFF6B6B).withValues(alpha: 0.15),
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(
                            0xFF1E2238,
                          ).withValues(alpha: 0.04),
                          blurRadius: 8,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Text(
                              special.type.icon,
                              style: const TextStyle(fontSize: 18),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                special.title,
                                style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFF1E2238),
                                ),
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFFFFF0ED),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(
                                info.isToday
                                    ? 'Today 🎉'
                                    : info.daysRemaining == 1
                                    ? 'Tomorrow'
                                    : '${info.daysRemaining} Days left',
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  color: Color(0xFFFF6B6B),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Date: $formatted',
                              style: const TextStyle(
                                fontSize: 12,
                                color: Color(0xFF6B7280),
                              ),
                            ),
                            if (isAnniversary && info.yearsElapsed > 0)
                              Text(
                                '${AgeCalculator.getOrdinal(info.yearsElapsed)} Anniversary',
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: Color(0xFFFF6B6B),
                                ),
                              ),
                          ],
                        ),
                        if (special.notes != null &&
                            special.notes!.trim().isNotEmpty) ...[
                          const SizedBox(height: 6),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFF8F9FD),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              special.notes!,
                              style: const TextStyle(
                                fontSize: 11,
                                fontStyle: FontStyle.italic,
                                color: Color(0xFF6B7280),
                              ),
                            ),
                          ),
                        ],
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: () {
                                  final payload = _buildPayloadForSpecialDate(
                                    member,
                                    special,
                                    info,
                                    controller.voiceSettings.languageCode,
                                  );
                                  VoiceAssistantService().speakAnnouncement(
                                    payload.voiceScript,
                                    settings: controller.voiceSettings,
                                    force: true,
                                  );
                                },
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: const Color(0xFF1E2238),
                                  side: BorderSide(
                                    color: const Color(0xFFFF6B6B)
                                        .withValues(alpha: 0.3),
                                  ),
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 8,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                ),
                                icon: const Icon(
                                  Icons.volume_up_rounded,
                                  size: 16,
                                  color: Color(0xFFFF6B6B),
                                ),
                                label: const Text(
                                  'Hear Voice',
                                  style: TextStyle(fontSize: 12),
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: FilledButton.icon(
                                onPressed: () {
                                  final payload = _buildPayloadForSpecialDate(
                                    member,
                                    special,
                                    info,
                                    controller.voiceSettings.languageCode,
                                  );
                                  SmartReminderAssistantSheet.show(
                                    context,
                                    payload: payload,
                                    openWishComposerInitially: true,
                                  );
                                },
                                style: FilledButton.styleFrom(
                                  backgroundColor: const Color(0xFFFF6B6B),
                                  foregroundColor: Colors.white,
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 8,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                ),
                                icon: const Icon(
                                  Icons.auto_awesome_rounded,
                                  size: 15,
                                ),
                                label: const Text(
                                  'Smart Wish',
                                  style: TextStyle(fontSize: 12),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              }),
            ],

            const SizedBox(height: 28),

            // Dual Action Buttons (Edit & Delete)
            Row(
              children: [
                Expanded(
                  child: SizedBox(
                    height: 48,
                    child: OutlinedButton(
                      onPressed: () => _navigateToEdit(context, member),
                      style: OutlinedButton.styleFrom(
                        side: const BorderSide(color: Color(0xFFFF6B6B)),
                        backgroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: const Text(
                        'Edit',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFFFF6B6B),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: SizedBox(
                    height: 48,
                    child: OutlinedButton(
                      onPressed: () => _confirmDelete(context, member),
                      style: OutlinedButton.styleFrom(
                        side: const BorderSide(color: Color(0xFFEF4444)),
                        backgroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: const Text(
                        'Delete',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFFEF4444),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    ),
  );
}

  Widget _buildDetailRow({
    required IconData icon,
    required String label,
    required String value,
    VoidCallback? onTap,
  }) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Row(
          children: [
            Icon(icon, size: 18, color: const Color(0xFFFF6B6B)),
            const SizedBox(width: 12),
            Text(
              label,
              style: const TextStyle(
                fontSize: 13,
                color: Color(0xFF6B7280),
                fontWeight: FontWeight.w500,
              ),
            ),
            const Spacer(),
            Text(
              value,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: Color(0xFF1E2238),
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _getInitials(String name) {
    final parts = name.trim().split(' ').where((p) => p.isNotEmpty).toList();
    if (parts.isEmpty) return '?';
    if (parts.length == 1) {
      return parts.first
          .substring(0, parts.first.length >= 2 ? 2 : 1)
          .toUpperCase();
    }
    return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
  }
}
