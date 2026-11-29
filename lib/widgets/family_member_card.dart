import 'package:flutter/material.dart';
import '../models/family_member.dart';
import '../utils/age_calculator.dart';
import '../utils/date_utils.dart';
import '../utils/image_helper.dart';
import 'relation_badge.dart';

class FamilyMemberCard extends StatelessWidget {
  final FamilyMember member;
  final VoidCallback onTap;

  const FamilyMemberCard({
    super.key,
    required this.member,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final dob = member.primaryBirthday;
    final age = dob != null ? AgeCalculator.calculateAge(dob) : null;
    final birthdayInfo = dob != null ? AgeCalculator.calculateUpcomingBirthday(dob) : null;
    final formattedDob = dob != null ? AppDateFormatter.formatDate(dob) : 'N/A';
    final isToday = birthdayInfo?.isToday ?? false;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isToday 
              ? const Color(0xFFFFB020)
              : const Color(0xFFFF6B6B).withValues(alpha: 0.15),
          width: isToday ? 2 : 1,
        ),
        boxShadow: [
          BoxShadow(
            color: isToday 
                ? const Color(0xFFFFB020).withValues(alpha: 0.15)
                : const Color(0xFF1E2238).withValues(alpha: 0.05),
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
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              _buildAvatar(context),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            member.name,
                            style: const TextStyle(
                              fontSize: 16,
                              color: Color(0xFF1E2238),
                              fontWeight: FontWeight.bold,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 6),
                        RelationBadge(relation: member.relation, isSmall: true),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.cake_outlined,
                              size: 14,
                              color: Color(0xFFFF6B6B),
                            ),
                            const SizedBox(width: 4),
                            Text(
                              '${age ?? "N/A"} Years • $formattedDob',
                              style: const TextStyle(
                                fontSize: 12,
                                color: Color(0xFF6B7280),
                              ),
                            ),
                          ],
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFFF0ED),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Column(
                            children: [
                              Text(
                                birthdayInfo != null
                                    ? '${birthdayInfo.daysRemaining} days'
                                    : 'N/A',
                                style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFFFF6B6B),
                                ),
                              ),
                              Text(
                                birthdayInfo?.isToday == true ? 'TODAY' : 'UNTIL BDAY',
                                style: const TextStyle(
                                  fontSize: 8,
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFFFF6B6B),
                                  letterSpacing: 0.5,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    if (birthdayInfo?.isToday == true) ...[
                      const SizedBox(height: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.amber.shade100,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Text('🎉 ', style: TextStyle(fontSize: 11)),
                            Text(
                              'Birthday Today! Turns $age',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                                color: Colors.amber.shade900,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ] else if (birthdayInfo != null && birthdayInfo.daysRemaining <= 14) ...[
                      const SizedBox(height: 4),
                      Text(
                        '🎂 In ${birthdayInfo.daysRemaining} days (turns ${birthdayInfo.turningAge})',
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w500,
                          color: Color(0xFFFF6B6B),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 6),
              const Icon(
                Icons.chevron_right_rounded,
                color: Color(0xFFFF6B6B),
              ),
            ],
          ),
        ),
      ),
      ),
    );
  }

  Widget _buildAvatar(BuildContext context) {
    final imageProvider = getProfileImageProvider(member.profileImagePath);

    if (imageProvider != null) {
      return CircleAvatar(
        radius: 24,
        backgroundColor: const Color(0xFFFFF0ED),
        backgroundImage: imageProvider,
      );
    }

    final initials = _getInitials(member.name);
    return CircleAvatar(
      radius: 24,
      backgroundColor: const Color(0xFFFFF0ED),
      child: Text(
        initials,
        style: const TextStyle(
          fontWeight: FontWeight.bold,
          fontSize: 15,
          color: Color(0xFFFF6B6B),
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
