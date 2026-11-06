import 'package:flutter/material.dart';
import '../controllers/family_controller.dart';
import '../models/family_member.dart';
import '../utils/age_calculator.dart';
import '../utils/date_utils.dart';
import '../widgets/birthday_card.dart';
import '../widgets/empty_state.dart';
import '../widgets/family_member_card.dart';
import '../widgets/family_scope.dart';
import 'add_member_screen.dart';
import 'member_details_screen.dart';

class BirthdaysScreen extends StatefulWidget {
  const BirthdaysScreen({super.key});

  @override
  State<BirthdaysScreen> createState() => _BirthdaysScreenState();
}

class _BirthdaysScreenState extends State<BirthdaysScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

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

    if (controller.allMembers.isEmpty) {
      return Scaffold(
        backgroundColor: const Color(0xFF0A0E27),
        appBar: AppBar(
          backgroundColor: const Color(0xFF0A0E27),
          elevation: 0,
          title: const Text(
            'Birthdays & Dates',
            style: TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
              shadows: [Shadow(color: Color(0xFF00D4FF), blurRadius: 4)],
            ),
          ),
        ),
        body: EmptyState(
          icon: Icons.cake_outlined,
          title: 'No Birthdays to Show',
          message: 'Add family members to see their upcoming birthdays and calendar dates.',
          buttonText: 'Add Family Member',
          onButtonPressed: () => _navigateToAdd(context),
        ),
      );
    }

    return Scaffold(
      backgroundColor: const Color(0xFF0A0E27),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0A0E27),
        elevation: 0,
        title: const Text(
          'Birthdays & Dates',
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            shadows: [Shadow(color: Color(0xFF00D4FF), blurRadius: 4)],
          ),
        ),
        bottom: TabBar(
          controller: _tabController,
          labelColor: const Color(0xFF00D4FF),
          unselectedLabelColor: Colors.white54,
          indicatorColor: const Color(0xFF00D4FF),
          tabs: const [
            Tab(text: 'Upcoming', icon: Icon(Icons.upcoming_outlined)),
            Tab(text: 'By Month', icon: Icon(Icons.calendar_month_outlined)),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildUpcomingTab(context, controller),
          _buildByMonthTab(context, controller),
        ],
      ),
    );
  }

  Widget _buildUpcomingTab(BuildContext context, FamilyController controller) {
    final todays = controller.todaysBirthdays;
    final upcoming = controller.upcomingBirthdays;

    return ListView(
      padding: const EdgeInsets.symmetric(vertical: 12),
      children: [
        if (todays.isNotEmpty) ...[
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
            child: Text(
              "🎂 Today's Celebrations",
              style: const TextStyle(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.bold,
                shadows: [Shadow(color: Color(0xFF00D4FF), blurRadius: 4)],
              ),
            ),
          ),
          ...todays.map(
            (member) => TodaysBirthdayCard(
              member: member,
              onTap: () => _navigateToDetails(context, member.id),
            ),
          ),
          const SizedBox(height: 12),
        ],
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
          child: Text(
            '📅 Next Birthdays in Order',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 16,
              fontWeight: FontWeight.bold,
              shadows: [Shadow(color: Color(0xFF00D4FF), blurRadius: 4)],
            ),
          ),
        ),
        ...upcoming.map((member) {
          final info = AgeCalculator.calculateUpcomingBirthday(member.primaryBirthday!);
          final formattedDate = AppDateFormatter.formatFullDate(info.nextBirthdayDate);
          final theme = Theme.of(context);

          return Card(
            color: const Color(0xFF131B3A).withValues(alpha: 0.7),
            elevation: 0,
            margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: BorderSide(color: const Color(0xFF00D4FF).withValues(alpha: 0.3)),
            ),
            child: ListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              leading: CircleAvatar(
                backgroundColor: info.isToday
                    ? const Color(0xFF00D4FF).withValues(alpha: 0.2)
                    : Colors.white.withValues(alpha: 0.1),
                child: Text(
                  info.isToday ? '🎉' : '🎂',
                  style: const TextStyle(fontSize: 18),
                ),
              ),
              title: Row(
                children: [
                  Flexible(
                    child: Text(
                      member.name,
                      style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.white),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    '(${member.relation})',
                    style: const TextStyle(
                      fontSize: 12,
                      color: Colors.white70,
                    ),
                  ),
                ],
              ),
              subtitle: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 4),
                  Text(
                    formattedDate,
                    style: const TextStyle(
                      color: Color(0xFF00D4FF),
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  Text('Turns ${info.turningAge} years old', style: const TextStyle(color: Colors.white54)),
                ],
              ),
              trailing: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: info.isToday
                      ? const Color(0xFF00D4FF).withValues(alpha: 0.2)
                      : info.daysRemaining <= 14
                          ? Colors.orange.withValues(alpha: 0.2)
                          : Colors.white.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: info.isToday ? const Color(0xFF00D4FF).withValues(alpha: 0.5) : Colors.transparent),
                ),
                child: Text(
                  info.isToday
                      ? 'TODAY'
                      : info.daysRemaining == 1
                          ? '1 day'
                          : '${info.daysRemaining} days',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: info.isToday
                        ? const Color(0xFF00D4FF)
                        : info.daysRemaining <= 14
                            ? Colors.orangeAccent
                            : Colors.white70,
                  ),
                ),
              ),
              onTap: () => _navigateToDetails(context, member.id),
            ),
          );
        }),
      ],
    );
  }

  Widget _buildByMonthTab(BuildContext context, FamilyController controller) {
    final theme = Theme.of(context);
    final allMembers = controller.allMembers;

    final Map<int, List<FamilyMember>> monthMap = {};
    for (int m = 1; m <= 12; m++) {
      monthMap[m] = [];
    }
    for (final member in allMembers) {
      if (member.primaryBirthday != null) {
        monthMap[member.primaryBirthday!.month]?.add(member);
      }
    }

    for (int m = 1; m <= 12; m++) {
      monthMap[m]?.sort((a, b) => a.primaryBirthday!.day.compareTo(b.primaryBirthday!.day));
    }

    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      itemCount: 12,
      itemBuilder: (context, index) {
        final monthNumber = index + 1;
        final monthName = AppDateFormatter.getMonthName(monthNumber);
        final membersInMonth = monthMap[monthNumber] ?? [];

        return Card(
          color: const Color(0xFF131B3A).withValues(alpha: 0.7),
          elevation: 0,
          margin: const EdgeInsets.only(bottom: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(color: const Color(0xFF00D4FF).withValues(alpha: 0.3)),
          ),
          child: Theme(
            data: theme.copyWith(dividerColor: Colors.transparent),
            child: ExpansionTile(
              initiallyExpanded: membersInMonth.isNotEmpty &&
                  (monthNumber == DateTime.now().month ||
                      monthNumber == (DateTime.now().month % 12) + 1),
              leading: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: membersInMonth.isNotEmpty
                      ? const Color(0xFF00D4FF).withValues(alpha: 0.15)
                      : Colors.white.withValues(alpha: 0.05),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  AppDateFormatter.getShortMonthName(monthNumber),
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: membersInMonth.isNotEmpty
                        ? const Color(0xFF00D4FF)
                        : Colors.white54,
                  ),
                ),
              ),
              title: Text(
                monthName,
                style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.white),
              ),
              subtitle: Text(
                membersInMonth.isEmpty
                    ? 'No birthdays'
                    : '${membersInMonth.length} birthday${membersInMonth.length > 1 ? 's' : ''}',
                style: const TextStyle(
                  color: Colors.white70,
                  fontSize: 12,
                ),
              ),
              children: membersInMonth.isEmpty
                  ? [
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        child: Text(
                          'No family birthdays in $monthName',
                          style: const TextStyle(
                            color: Colors.white54,
                            fontStyle: FontStyle.italic,
                          ),
                        ),
                      ),
                    ]
                  : membersInMonth.map((m) {
                      return FamilyMemberCard(
                        member: m,
                        onTap: () => _navigateToDetails(context, m.id),
                      );
                    }).toList(),
            ),
          ),
        );
      },
    );
  }
}
