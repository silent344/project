import 'package:flutter/material.dart';

class SummaryCard extends StatelessWidget {
  final int totalMembers;
  final int todaysBirthdays;
  final int upcomingBirthdays;
  final VoidCallback? onTotalTap;
  final VoidCallback? onTodayTap;
  final VoidCallback? onUpcomingTap;

  const SummaryCard({
    super.key,
    required this.totalMembers,
    required this.todaysBirthdays,
    required this.upcomingBirthdays,
    this.onTotalTap,
    this.onTodayTap,
    this.onUpcomingTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: const Color(0xFFFF6B6B).withValues(alpha: 0.12),
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF1E2238).withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: _buildItem(
              context: context,
              icon: Icons.people_alt_outlined,
              iconColor: const Color(0xFFFF6B6B),
              label: 'Members',
              value: '$totalMembers',
              onTap: onTotalTap,
            ),
          ),
          Container(
            height: 36,
            width: 1,
            color: const Color(0xFF1E2238).withValues(alpha: 0.08),
          ),
          Expanded(
            child: _buildItem(
              context: context,
              icon: Icons.cake,
              iconColor: const Color(0xFFFFB020),
              label: "Today's DOB",
              value: '$todaysBirthdays',
              highlight: todaysBirthdays > 0,
              onTap: onTodayTap,
            ),
          ),
          Container(
            height: 36,
            width: 1,
            color: const Color(0xFF1E2238).withValues(alpha: 0.08),
          ),
          Expanded(
            child: _buildItem(
              context: context,
              icon: Icons.upcoming_outlined,
              iconColor: const Color(0xFFFF7E67),
              label: 'Upcoming',
              value: '$upcomingBirthdays',
              onTap: onUpcomingTap,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildItem({
    required BuildContext context,
    required IconData icon,
    required Color iconColor,
    required String label,
    required String value,
    bool highlight = false,
    VoidCallback? onTap,
  }) {
    final theme = Theme.of(context);

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 4),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, size: 16, color: iconColor),
                const SizedBox(width: 4),
                Text(
                  value,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: highlight ? Colors.amber.shade900 : null,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: theme.textTheme.labelSmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }
}
