import 'package:flutter/material.dart';
import '../models/family_member.dart';
import '../utils/age_calculator.dart';
import '../utils/date_utils.dart';

class TodaysBirthdayItem extends StatelessWidget {
  final FamilyMember member;
  final VoidCallback onTap;

  const TodaysBirthdayItem({
    super.key,
    required this.member,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final age = AgeCalculator.calculateAge(member.primaryBirthday!);

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 5),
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
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 20,
                  backgroundColor: const Color(0xFF00D4FF).withValues(alpha: 0.15),
                  backgroundImage: member.profileImagePath != null && member.profileImagePath!.isNotEmpty
                      ? NetworkImage(member.profileImagePath!)
                      : null,
                  child: member.profileImagePath == null || member.profileImagePath!.isEmpty
                      ? Text(
                          _getInitials(member.name),
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                            color: const Color(0xFF00D4FF),
                          ),
                        )
                      : null,
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        member.name,
                        style: TextStyle(
                          fontSize: 15,
                          color: Colors.white,
                          shadows: [
                            Shadow(
                              color: const Color(0xFF00D4FF).withValues(alpha: 0.5),
                              blurRadius: 4,
                            ),
                          ],
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Turns $age today 🎉',
                        style: const TextStyle(
                          fontSize: 12,
                          color: Colors.white70,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: const Color(0xFF00D4FF).withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: const Color(0xFF00D4FF).withValues(alpha: 0.3)),
                  ),
                  child: const Icon(
                    Icons.card_giftcard_rounded,
                    size: 18,
                    color: Color(0xFF00D4FF),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  String _getInitials(String name) {
    final parts = name.trim().split(' ').where((p) => p.isNotEmpty).toList();
    if (parts.isEmpty) return '?';
    if (parts.length == 1) {
      return parts.first.substring(0, parts.first.length >= 2 ? 2 : 1).toUpperCase();
    }
    return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
  }
}

class UpcomingBirthdayItem extends StatelessWidget {
  final FamilyMember member;
  final VoidCallback onTap;

  const UpcomingBirthdayItem({
    super.key,
    required this.member,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final birthdayInfo = AgeCalculator.calculateUpcomingBirthday(member.primaryBirthday!);
    final dayMonth = AppDateFormatter.formatShortDayMonth(member.primaryBirthday!);
    final badgeStyle = _getBadgeStyle(birthdayInfo.daysRemaining);
    final avatarColor = _getAvatarColor(member.name);

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 5),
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
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 20,
                  backgroundColor: const Color(0xFF00D4FF).withValues(alpha: 0.15),
                  backgroundImage: member.profileImagePath != null && member.profileImagePath!.isNotEmpty
                      ? NetworkImage(member.profileImagePath!)
                      : null,
                  child: member.profileImagePath == null || member.profileImagePath!.isEmpty
                      ? Text(
                          _getInitials(member.name),
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                            color: const Color(0xFF00D4FF),
                          ),
                        )
                      : null,
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        member.name,
                        style: TextStyle(
                          fontSize: 15,
                          color: Colors.white,
                          shadows: [
                            Shadow(
                              color: const Color(0xFF00D4FF).withValues(alpha: 0.5),
                              blurRadius: 4,
                            ),
                          ],
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '$dayMonth • Turns ${birthdayInfo.turningAge}',
                        style: const TextStyle(
                          fontSize: 12,
                          color: Colors.white70,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: const Color(0xFF00D4FF).withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: const Color(0xFF00D4FF).withValues(alpha: 0.3)),
                  ),
                  child: Text(
                    birthdayInfo.daysRemaining == 1
                        ? 'Tomorrow'
                        : '${birthdayInfo.daysRemaining} Days left',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: const Color(0xFF00D4FF),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  String _getInitials(String name) {
    final parts = name.trim().split(' ').where((p) => p.isNotEmpty).toList();
    if (parts.isEmpty) return '?';
    if (parts.length == 1) {
      return parts.first.substring(0, parts.first.length >= 2 ? 2 : 1).toUpperCase();
    }
    return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
  }

  _BadgeStyle _getBadgeStyle(int daysRemaining) {
    if (daysRemaining <= 5) {
      return const _BadgeStyle(Color(0xFFEFFBF4), Color(0xFF059669)); // Green
    } else if (daysRemaining <= 15) {
      return const _BadgeStyle(Color(0xFFEBF3FF), Color(0xFF2563EB)); // Blue
    } else if (daysRemaining <= 30) {
      return const _BadgeStyle(Color(0xFFF6F0FD), Color(0xFF7C3AED)); // Purple
    } else if (daysRemaining <= 40) {
      return const _BadgeStyle(Color(0xFFFEF6EE), Color(0xFFD97706)); // Orange/Yellow
    } else {
      return const _BadgeStyle(Color(0xFFFDF0F5), Color(0xFFDB2777)); // Pink
    }
  }

  _AvatarColor _getAvatarColor(String name) {
    final hash = name.codeUnits.fold<int>(0, (prev, elem) => prev + elem);
    final palettes = [
      const _AvatarColor(Color(0xFFEBF3FF), Color(0xFF2563EB)),
      const _AvatarColor(Color(0xFFFDF0F5), Color(0xFFDB2777)),
      const _AvatarColor(Color(0xFFEFFBF4), Color(0xFF059669)),
      const _AvatarColor(Color(0xFFF6F0FD), Color(0xFF7C3AED)),
      const _AvatarColor(Color(0xFFFEF6EE), Color(0xFFD97706)),
    ];
    return palettes[hash % palettes.length];
  }
}

class _BadgeStyle {
  final Color bgColor;
  final Color textColor;
  const _BadgeStyle(this.bgColor, this.textColor);
}

class _AvatarColor {
  final Color bgColor;
  final Color textColor;
  const _AvatarColor(this.bgColor, this.textColor);
}
