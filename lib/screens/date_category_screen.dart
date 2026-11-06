import 'package:flutter/material.dart';
import '../models/date_category.dart';
import '../utils/age_calculator.dart';
import '../utils/date_utils.dart';
import '../widgets/family_scope.dart';
import 'add_member_screen.dart';
import 'member_details_screen.dart';
import '../widgets/animations/fade_slide_animation.dart';

class DateCategoryScreen extends StatelessWidget {
  final DateCategory category;

  const DateCategoryScreen({
    super.key,
    required this.category,
  });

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

  String _getScreenTitle() {
    switch (category) {
      case DateCategory.birthday:
        return 'Birthday Dates';
      case DateCategory.anniversary:
        return 'Anniversary Dates';
      case DateCategory.marriage:
        return 'Marriage Dates';
      case DateCategory.special:
        return 'Special Dates';
    }
  }

  String _getBannerSubtitle() {
    switch (category) {
      case DateCategory.birthday:
        return 'Celebrate milestones, birthdays, and yearly moments with loved ones.';
      case DateCategory.anniversary:
        return 'Cherish beautiful wedding and milestone anniversaries.';
      case DateCategory.marriage:
        return 'Remember wedding and marriage dates of family members.';
      case DateCategory.special:
        return 'Important life achievements, memorials, and meaningful dates.';
    }
  }

  @override
  Widget build(BuildContext context) {
    final controller = FamilyScope.of(context);
    final records = controller.getDateRecordsByCategory(category);

    return Scaffold(
      backgroundColor: const Color(0xFF0A0E27),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0A0E27),
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 18, color: Colors.white),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Text(
          _getScreenTitle(),
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: Colors.white,
            shadows: [
              Shadow(
                color: Color(0xFF00D4FF),
                blurRadius: 4,
              ),
            ],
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
                gradient: LinearGradient(
                  colors: [const Color(0xFF00D4FF).withValues(alpha: 0.15), const Color(0xFF131B3A)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: const Color(0xFF00D4FF).withValues(alpha: 0.3)),
              ),
              child: Row(
                children: [
                  Text(category.icon, style: const TextStyle(fontSize: 36)),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${records.length} ${_getCountLabel(records.length)}',
                          style: const TextStyle(
                            fontSize: 16,
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            shadows: [
                              Shadow(
                                color: Color(0xFF00D4FF),
                                blurRadius: 4,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          _getBannerSubtitle(),
                          style: const TextStyle(fontSize: 12, color: Colors.white70, height: 1.3),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Empty State
            if (records.isEmpty)
              Padding(
                padding: const EdgeInsets.all(32),
                child: Center(
                  child: Column(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.04),
                              blurRadius: 10,
                            ),
                          ],
                        ),
                        child: Text(category.icon, style: const TextStyle(fontSize: 40)),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        category.emptyStateTitle,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                          shadows: [
                            Shadow(
                              color: Color(0xFF00D4FF),
                              blurRadius: 4,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        category.emptyStateMessage,
                        textAlign: TextAlign.center,
                        style: const TextStyle(fontSize: 13, color: Colors.white54),
                      ),
                      const SizedBox(height: 20),
                      FilledButton(
                        onPressed: () => _navigateToAdd(context),
                        style: FilledButton.styleFrom(
                          backgroundColor: const Color(0xFF00D4FF),
                          foregroundColor: const Color(0xFF0A0E27),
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
                padding: const EdgeInsets.only(bottom: 12),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      '${records.length} ${_getCountLabel(records.length)}',
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                        shadows: [
                          Shadow(
                            color: Color(0xFF00D4FF),
                            blurRadius: 4,
                          ),
                        ],
                      ),
                    ),
                    Text(
                      'Total: ${records.length}',
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: Colors.white70,
                      ),
                    ),
                  ],
                ),
              ),
              ...records.asMap().entries.map((entry) => _buildRecordCard(context, entry.value, entry.key)),
            ],
          ],
        ),
      ),
    );
  }

  String _getCountLabel(int count) {
    if (count == 1) {
      return category.label;
    }
    return category.pluralLabel;
  }

  List<Color> _getBannerGradient() {
    switch (category) {
      case DateCategory.birthday:
        return const [Color(0xFFFDF0F5), Color(0xFFEFF6FF)];
      case DateCategory.anniversary:
        return const [Color(0xFFF6F0FD), Color(0xFFEFFBF4)];
      case DateCategory.marriage:
        return const [Color(0xFFEFFBF4), Color(0xFFEBF3FF)];
      case DateCategory.special:
        return const [Color(0xFFFEF6EE), Color(0xFFFAF5FF)];
    }
  }

  Widget _buildRecordCard(BuildContext context, DateRecord record, int index) {
    final formattedDate = AppDateFormatter.formatDate(record.date);

    return FadeSlideAnimation(
      delay: Duration(milliseconds: 50 * index),
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        decoration: BoxDecoration(
          color: const Color(0xFF131B3A).withValues(alpha: 0.7),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFF00D4FF).withValues(alpha: 0.3)),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF00D4FF).withValues(alpha: 0.1),
              blurRadius: 10,
              spreadRadius: 1,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: () => _navigateToDetails(context, record.memberId),
            borderRadius: BorderRadius.circular(16),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(record.category.icon, style: const TextStyle(fontSize: 22)),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              category == DateCategory.marriage || category == DateCategory.birthday
                                  ? record.memberName
                                  : record.title,
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                                shadows: [
                                  Shadow(
                                    color: Color(0xFF00D4FF),
                                    blurRadius: 4,
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              category == DateCategory.marriage || category == DateCategory.birthday
                                  ? record.memberRelation
                                  : 'For ${record.memberName} (${record.memberRelation})',
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                                color: Color(0xFF00D4FF),
                              ),
                            ),
                          ],
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                        decoration: BoxDecoration(
                          color: const Color(0xFF00D4FF).withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          record.isToday
                              ? 'Today 🎉'
                              : record.daysRemaining == 1
                                  ? 'Tomorrow'
                                  : '${record.daysRemaining} Days left',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: record.isToday
                                ? const Color(0xFFDB2777)
                                : const Color(0xFF00D4FF),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  const Divider(height: 12, color: Colors.white12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Date: $formattedDate',
                        style: const TextStyle(
                          fontSize: 12,
                          color: Colors.white60,
                        ),
                      ),
                      if (category == DateCategory.birthday && record.milestoneNumber > 0)
                        Text(
                          'Turns ${record.milestoneNumber} years old',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFFDB2777),
                          ),
                        )
                      else if ((category == DateCategory.anniversary || category == DateCategory.marriage) &&
                          record.milestoneNumber > 0)
                        Text(
                          '${AgeCalculator.getOrdinal(record.milestoneNumber)} ${category == DateCategory.marriage ? 'Year' : 'Anniversary'}',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF00D4FF),
                          ),
                        ),
                    ],
                  ),
                  if (record.notes != null && record.notes!.trim().isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.05),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        record.notes!,
                        style: const TextStyle(
                          fontSize: 12,
                          color: Colors.white70,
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
  }
}
