import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/date_category.dart';
import '../services/rimmi_voice_assistant.dart';
import '../widgets/birthday_list_item.dart';
import '../widgets/edit_user_name_dialog.dart';
import '../widgets/family_scope.dart';
import '../widgets/member_list_item.dart';
import '../widgets/news_summary_card.dart';
import '../widgets/rimmi_assistant_sheet.dart';
import '../widgets/section_header.dart';
import '../widgets/weather_summary_card.dart';
import 'date_category_screen.dart';
import 'family_members_screen.dart';
import 'member_details_screen.dart';
import 'upcoming_birthdays_screen.dart';
import '../widgets/animations/fade_slide_animation.dart';
import '../widgets/animations/category_carousel_3d.dart';
import '../widgets/glass_stat_card.dart';

class HomeScreen extends StatelessWidget {
  final VoidCallback? onOpenAddMember;

  const HomeScreen({super.key, this.onOpenAddMember});

  void _navigateToDetails(BuildContext context, String memberId) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => MemberDetailsScreen(memberId: memberId),
      ),
    );
  }

  void _navigateToFamilyMembers(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const FamilyMembersScreen()),
    );
  }

  void _navigateToUpcomingBirthdays(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const UpcomingBirthdaysScreen()),
    );
  }

  void _navigateToCategory(BuildContext context, DateCategory category) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => DateCategoryScreen(category: category),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final controller = FamilyScope.of(context);
    final allMembers = controller.allMembers;
    final todaysBirthdays = controller.todaysBirthdays;
    final upcomingBirthdays = controller.upcomingBirthdays;

    // 4 Category counts from single source of truth
    final birthdayCount = controller.getCategoryCount(DateCategory.birthday);
    final anniversaryCount = controller.getCategoryCount(
      DateCategory.anniversary,
    );
    final marriageCount = controller.getCategoryCount(DateCategory.marriage);
    final specialDatesCount = controller.getCategoryCount(DateCategory.special);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: SafeArea(
          bottom: false,
          child: ListView(
            padding: const EdgeInsets.only(bottom: 24),
            children: [
              // Top App Bar Greeting & Notification
              FadeSlideAnimation(
                delay: const Duration(milliseconds: 100),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 18, 20, 16),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      InkWell(
                        onTap: () => EditUserNameDialog.show(context),
                        borderRadius: BorderRadius.circular(12),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 4,
                            vertical: 2,
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Row(
                                children: [
                                  Text(
                                    'Username ',
                                    style: TextStyle(
                                      fontSize: 13,
                                      color: Color(0xFF6B7280),
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                  Text('👋', style: TextStyle(fontSize: 13)),
                                ],
                              ),
                              const SizedBox(height: 2),
                              Row(
                                children: [
                                  Text(
                                    controller.userName,
                                    style: const TextStyle(
                                      fontSize: 22,
                                      fontWeight: FontWeight.w800,
                                      color: Color(0xFF1E2238),
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  const Icon(
                                    Icons.edit_outlined,
                                    size: 15,
                                    color: Color(0xFFFF6B6B),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                      ListenableBuilder(
                        listenable: RimmiVoiceAssistant(),
                        builder: (context, _) {
                          final rimmi = RimmiVoiceAssistant();
                          final active =
                              rimmi.handsFreeMode || rimmi.isListening;
                          return Material(
                            color: active
                                ? const Color(0xFFFF6B6B)
                                : Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(20),
                              side: BorderSide(
                                color: const Color(0xFFFF6B6B)
                                    .withValues(alpha: active ? 0.0 : 0.25),
                              ),
                            ),
                            clipBehavior: Clip.antiAlias,
                            child: InkWell(
                              onTap: () => showRimmiAssistantSheet(
                                context,
                                autoStartListening: true,
                              ),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 8,
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      active
                                          ? Icons.graphic_eq_rounded
                                          : Icons.mic_rounded,
                                      size: 17,
                                      color: active
                                          ? Colors.white
                                          : const Color(0xFFFF6B6B),
                                    ),
                                    const SizedBox(width: 6),
                                    Text(
                                      active ? 'Rimmi On' : 'Ask Rimmi',
                                      style: TextStyle(
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w700,
                                        color: active
                                            ? Colors.white
                                            : const Color(0xFF1E2238),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                ),
              ),

              // 3D Carousel for Categories
              FadeSlideAnimation(
                delay: const Duration(milliseconds: 200),
                child: CategoryCarousel3D(
                  items: [
                    GlassStatCard(
                      count: birthdayCount,
                      label: 'Birthday',
                      icon: Icons.cake_outlined,
                      onTap: () =>
                          _navigateToCategory(context, DateCategory.birthday),
                    ),
                    GlassStatCard(
                      count: anniversaryCount,
                      label: 'Anniversary',
                      icon: Icons.favorite_rounded,
                      onTap: () => _navigateToCategory(
                        context,
                        DateCategory.anniversary,
                      ),
                    ),
                    GlassStatCard(
                      count: marriageCount,
                      label: 'Marriage',
                      icon: Icons.church_outlined,
                      onTap: () =>
                          _navigateToCategory(context, DateCategory.marriage),
                    ),
                    GlassStatCard(
                      count: specialDatesCount,
                      label: 'Special Dates',
                      icon: Icons.star_outline_rounded,
                      onTap: () =>
                          _navigateToCategory(context, DateCategory.special),
                    ),
                  ],
                ),
              ),

              // Compact Live Weather Summary Card
              const FadeSlideAnimation(
                delay: Duration(milliseconds: 400),
                child: WeatherSummaryCard(),
              ),

              // Compact Daily News Summary Card
              const FadeSlideAnimation(
                delay: Duration(milliseconds: 450),
                child: NewsSummaryCard(),
              ),

              // Section 1: Today's Birthdays
              FadeSlideAnimation(
                delay: const Duration(milliseconds: 600),
                child: Column(
                  children: [
                    SectionHeader(
                      title: "Today's Birthdays",
                      onSeeAll: () => _navigateToUpcomingBirthdays(context),
                    ),
                    if (todaysBirthdays.isNotEmpty)
                      ...todaysBirthdays.map(
                        (m) => TodaysBirthdayItem(
                          member: m,
                          onTap: () => _navigateToDetails(context, m.id),
                        ),
                      )
                    else
                      Container(
                        margin: const EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 4,
                        ),
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: const Color(
                              0xFFFF6B6B,
                            ).withValues(alpha: 0.15),
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: const Color(
                                0xFF1E2238,
                              ).withValues(alpha: 0.04),
                              blurRadius: 10,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(10),
                              decoration: const BoxDecoration(
                                color: Color(0xFFFFF0ED),
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.cake_outlined,
                                color: Color(0xFFFF6B6B),
                                size: 20,
                              ),
                            ),
                            const SizedBox(width: 14),
                            const Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'No birthdays today',
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.bold,
                                      color: Color(0xFF1E2238),
                                    ),
                                  ),
                                  SizedBox(height: 2),
                                  Text(
                                    'Check upcoming birthdays to plan ahead!',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: Color(0xFF6B7280),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),

              // Section 2: Upcoming Birthdays
              FadeSlideAnimation(
                delay: const Duration(milliseconds: 700),
                child: Column(
                  children: [
                    SectionHeader(
                      title: 'Upcoming Birthdays',
                      onSeeAll: () => _navigateToUpcomingBirthdays(context),
                    ),
                    if (upcomingBirthdays.isNotEmpty)
                      ...upcomingBirthdays
                          .take(2)
                          .map(
                            (m) => UpcomingBirthdayItem(
                              member: m,
                              onTap: () => _navigateToDetails(context, m.id),
                            ),
                          )
                    else
                      Container(
                        margin: const EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 4,
                        ),
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: const Color(
                              0xFFFF6B6B,
                            ).withValues(alpha: 0.15),
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: const Color(
                                0xFF1E2238,
                              ).withValues(alpha: 0.04),
                              blurRadius: 10,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: const Text(
                          'No upcoming birthdays found.',
                          style: TextStyle(
                            color: Color(0xFF6B7280),
                            fontSize: 13,
                          ),
                        ),
                      ),
                  ],
                ),
              ),

              // Section 3: All Family Members
              FadeSlideAnimation(
                delay: const Duration(milliseconds: 800),
                child: Column(
                  children: [
                    SectionHeader(
                      title: 'All Family Members',
                      onSeeAll: () => _navigateToFamilyMembers(context),
                    ),
                    if (allMembers.isNotEmpty)
                      ...allMembers
                          .take(4)
                          .map(
                            (m) => MemberListItem(
                              member: m,
                              onTap: () => _navigateToDetails(context, m.id),
                            ),
                          )
                    else
                      Container(
                        margin: const EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 4,
                        ),
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: const Color(
                              0xFFFF6B6B,
                            ).withValues(alpha: 0.15),
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: const Color(
                                0xFF1E2238,
                              ).withValues(alpha: 0.04),
                              blurRadius: 10,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: Center(
                          child: Column(
                            children: [
                              const Text(
                                'No family members added yet',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFF1E2238),
                                ),
                              ),
                              const SizedBox(height: 4),
                              const Text(
                                'Tap the + button below to add your first member',
                                style: TextStyle(
                                  color: Color(0xFF6B7280),
                                  fontSize: 12,
                                ),
                              ),
                              if (onOpenAddMember != null) ...[
                                const SizedBox(height: 12),
                                FilledButton(
                                  onPressed: onOpenAddMember,
                                  style: FilledButton.styleFrom(
                                    backgroundColor: const Color(0xFFFF6B6B),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                  ),
                                  child: const Text('Add Member'),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
