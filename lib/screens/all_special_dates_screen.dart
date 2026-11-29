import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/special_date.dart';
import '../utils/age_calculator.dart';
import '../utils/date_utils.dart';
import '../widgets/app_background.dart';
import '../widgets/family_scope.dart';
import 'add_member_screen.dart';
import 'member_details_screen.dart';
import '../widgets/animations/fade_slide_animation.dart';

class AllSpecialDatesScreen extends StatelessWidget {
  const AllSpecialDatesScreen({super.key});

  void _navigateToDetails(BuildContext context, String memberId) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => MemberDetailsScreen(memberId: memberId),
      ),
    );
  }

  void _navigateToAdd(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const AddMemberScreen(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final controller = FamilyScope.of(context);
    final allSpecialDates = controller.allSpecialDates;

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
            icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 18, color: Color(0xFF1E2238)),
            onPressed: () => Navigator.of(context).pop(),
          ),
          title: const Text(
            'All Special Dates',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Color(0xFF1E2238),
            ),
          ),
          centerTitle: true,
        ),
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
            children: [
            // Top Soft Banner
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: const Color(0xFFFF6B6B).withValues(alpha: 0.15)),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF1E2238).withValues(alpha: 0.04),
                    blurRadius: 10,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: const Row(
                children: [
                  Text('🗓️', style: TextStyle(fontSize: 36)),
                  SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Cherished Milestones',
                          style: TextStyle(
                            fontSize: 15,
                            color: Color(0xFF1E2238),
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        SizedBox(height: 2),
                        Text(
                          'Anniversaries, memorials, marriage dates, and meaningful family moments.',
                          style: TextStyle(fontSize: 12, color: Color(0xFF6B7280), height: 1.3),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            if (allSpecialDates.isEmpty)
              Padding(
                padding: const EdgeInsets.all(32),
                child: Center(
                  child: Column(
                    children: [
                      const Icon(
                        Icons.event_note_outlined,
                        size: 48,
                        color: Color(0xFFFF6B6B),
                      ),
                      const SizedBox(height: 12),
                      const Text(
                        'No special dates added yet',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF1E2238),
                        ),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'Add anniversaries, marriage dates, or memorial dates when adding or editing family members.',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 13, color: Color(0xFF6B7280)),
                      ),
                      const SizedBox(height: 20),
                      FilledButton(
                        onPressed: () => _navigateToAdd(context),
                        style: FilledButton.styleFrom(
                          backgroundColor: const Color(0xFFFF6B6B),
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: const Text('Add Family Member', style: TextStyle(fontWeight: FontWeight.bold)),
                      ),
                    ],
                  ),
                ),
              )
            else ...[
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Text(
                  'Upcoming Dates (${allSpecialDates.length})',
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF1E2238),
                  ),
                ),
              ),
              ...allSpecialDates.asMap().entries.map((entry) {
                final index = entry.key;
                final item = entry.value;
                final special = item.specialDate;
                final member = item.member;
                final info = AgeCalculator.calculateUpcomingSpecialDate(special.date);
                final formattedDate = AppDateFormatter.formatDate(special.date);
                final isAnniversary = special.type == SpecialDateType.anniversary ||
                    special.type == SpecialDateType.marriage;

                return FadeSlideAnimation(
                  delay: Duration(milliseconds: 50 * index),
                  child: Container(
                    margin: const EdgeInsets.only(bottom: 10),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: const Color(0xFFFF6B6B).withValues(alpha: 0.15)),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFF1E2238).withValues(alpha: 0.04),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      onTap: () => _navigateToDetails(context, member.id),
                      borderRadius: BorderRadius.circular(16),
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Text(special.type.icon, style: const TextStyle(fontSize: 20)),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        special.title,
                                        style: const TextStyle(
                                          fontSize: 15,
                                          fontWeight: FontWeight.bold,
                                          color: Color(0xFF1E2238),
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        'For ${member.name} (${member.relation})',
                                        style: const TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w600,
                                          color: Color(0xFFFF6B6B),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                                  decoration: BoxDecoration(
                                    color: info.isToday
                                        ? const Color(0xFFFFF0ED)
                                        : const Color(0xFFF3F4F6),
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                  child: Text(
                                    info.isToday
                                        ? 'Today 🎉'
                                        : info.daysRemaining == 1
                                            ? 'Tomorrow'
                                            : '${info.daysRemaining} Days left',
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w600,
                                      color: info.isToday
                                          ? const Color(0xFFFF6B6B)
                                          : const Color(0xFF6B7280),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Divider(height: 12, color: const Color(0xFF1E2238).withValues(alpha: 0.06)),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  'Date: $formattedDate',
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
                                      fontWeight: FontWeight.bold,
                                      color: Color(0xFFFF6B6B),
                                    ),
                                  ),
                              ],
                            ),
                            if (special.notes != null && special.notes!.trim().isNotEmpty) ...[
                              const SizedBox(height: 8),
                              Container(
                                width: double.infinity,
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFF8F9FD),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  special.notes!,
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: Color(0xFF6B7280),
                                    fontStyle: FontStyle.italic,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              );
            }),
            ],
          ],
        ),
      ),
    ),
  );
}
}
