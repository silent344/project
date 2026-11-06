import 'package:flutter/material.dart';
import '../models/family_member.dart';
import '../utils/age_calculator.dart';
import '../utils/date_utils.dart';

class MemberListItem extends StatelessWidget {
  final FamilyMember member;
  final VoidCallback onTap;

  const MemberListItem({
    super.key,
    required this.member,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final dob = member.primaryBirthday;
    final age = dob != null ? AgeCalculator.calculateAge(dob) : null;
    final formattedDob = dob != null ? AppDateFormatter.formatDate(dob) : 'N/A';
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
                // Initials / Photo Avatar
                CircleAvatar(
                  radius: 22,
                  backgroundColor: const Color(0xFF00D4FF).withValues(alpha: 0.15),
                  child: Text(
                    _getInitials(member.name),
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: const Color(0xFF00D4FF),
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                // Member Name, Relation, DOB & Age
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
                        member.relation,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                          color: Colors.white70,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${age != null ? "$age Years" : "Age N/A"} • $formattedDob',
                        style: const TextStyle(
                          fontSize: 11,
                          color: Colors.white54,
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(
                  Icons.chevron_right_rounded,
                  color: const Color(0xFF00D4FF).withValues(alpha: 0.5),
                  size: 20,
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

  _AvatarPalette _getAvatarColor(String name) {
    final hash = name.codeUnits.fold<int>(0, (prev, elem) => prev + elem);
    final palettes = [
      const _AvatarPalette(Color(0xFFEBF3FF), Color(0xFF2563EB)), // Blue
      const _AvatarPalette(Color(0xFFFDF0F5), Color(0xFFDB2777)), // Pink
      const _AvatarPalette(Color(0xFFEFFBF4), Color(0xFF059669)), // Green
      const _AvatarPalette(Color(0xFFF6F0FD), Color(0xFF7C3AED)), // Purple
      const _AvatarPalette(Color(0xFFFEF6EE), Color(0xFFD97706)), // Orange
    ];
    return palettes[hash % palettes.length];
  }
}

class _AvatarPalette {
  final Color bgColor;
  final Color textColor;
  const _AvatarPalette(this.bgColor, this.textColor);
}
