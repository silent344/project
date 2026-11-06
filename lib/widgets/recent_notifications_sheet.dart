import 'package:flutter/material.dart';
import '../models/date_category.dart';
import '../models/family_member.dart';
import '../utils/date_utils.dart';
import 'family_scope.dart';

class RecentNotificationsSheet extends StatelessWidget {
  const RecentNotificationsSheet({super.key});

  static void show(BuildContext context) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      backgroundColor: const Color(0xFF0A0E27),
      isScrollControlled: true,
      builder: (ctx) => const RecentNotificationsSheet(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final controller = FamilyScope.of(context);
    final recentRecords = controller.getRecentNotifications();

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Row(
                  children: [
                    Text('🔔', style: TextStyle(fontSize: 22)),
                    SizedBox(width: 10),
                    Text(
                      'Recent Notifications',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                        shadows: [Shadow(color: Color(0xFF00D4FF), blurRadius: 4)],
                      ),
                    ),
                  ],
                ),
                IconButton(
                  icon: const Icon(Icons.close_rounded, color: Colors.white70),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
            const SizedBox(height: 16),
            if (recentRecords.isEmpty)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: const Color(0xFF131B3A).withValues(alpha: 0.7),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: const Color(0xFF00D4FF).withValues(alpha: 0.3)),
                ),
                child: const Column(
                  children: [
                    Icon(Icons.notifications_off_outlined, color: Colors.white54, size: 48),
                    SizedBox(height: 16),
                    Text(
                      "No recent notifications",
                      style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
                    ),
                    SizedBox(height: 8),
                    Text(
                      "You have no reminders for today or yesterday.",
                      style: TextStyle(color: Colors.white54, fontSize: 13),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              )
            else ...[
              ConstrainedBox(
                constraints: BoxConstraints(
                  maxHeight: MediaQuery.of(context).size.height * 0.5,
                ),
                child: ListView.separated(
                  shrinkWrap: true,
                  itemCount: recentRecords.length,
                  separatorBuilder: (context, index) => const SizedBox(height: 12),
                  itemBuilder: (context, index) {
                    final record = recentRecords[index];
                    final isBirthday = record.category == DateCategory.birthday;
                    final icon = isBirthday ? '🎂' : record.category.icon;
                    final titleStr = record.memberName;
                    
                    FamilyMember? fullMember;
                    try {
                      fullMember = controller.allMembers.firstWhere((m) => m.id == record.memberId);
                    } catch (_) {}

                    final dateStr = AppDateFormatter.formatDate(record.date);
                    final eventType = isBirthday ? 'DOB' : record.title;
                    final body = "${record.memberRelation} • $eventType: $dateStr";

                    return Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: const Color(0xFF131B3A).withValues(alpha: 0.7),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: const Color(0xFF00D4FF).withValues(alpha: 0.3)),
                        boxShadow: [
                          BoxShadow(
                            color: const Color(0xFF00D4FF).withValues(alpha: 0.1),
                            blurRadius: 8,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 52,
                            height: 52,
                            decoration: BoxDecoration(
                              color: const Color(0xFF00D4FF).withValues(alpha: 0.1),
                              shape: BoxShape.circle,
                              border: Border.all(color: const Color(0xFF00D4FF).withValues(alpha: 0.5)),
                              image: (fullMember != null && fullMember.profileImagePath != null)
                                  ? DecorationImage(
                                      image: NetworkImage(fullMember.profileImagePath!),
                                      fit: BoxFit.cover,
                                    )
                                  : null,
                            ),
                            child: (fullMember == null || fullMember.profileImagePath == null)
                                ? Center(child: Text(icon, style: const TextStyle(fontSize: 24)))
                                : null,
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  titleStr,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 16,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  body,
                                  style: const TextStyle(color: Colors.white70, fontSize: 13),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: FilledButton.icon(
                  onPressed: () {
                    controller.clearNotifications();
                  },
                  icon: const Icon(Icons.clear_all_rounded, size: 20),
                  label: const Text('Clear All Recent', style: TextStyle(fontWeight: FontWeight.bold)),
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFF00D4FF),
                    foregroundColor: const Color(0xFF0A0E27),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                ),
              ),
            ],
            const SizedBox(height: 10),
          ],
        ),
      ),
    );
  }
}
