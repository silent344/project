import 'package:flutter/material.dart';

class RelationBadge extends StatelessWidget {
  final String relation;
  final bool isSmall;

  const RelationBadge({
    super.key,
    required this.relation,
    this.isSmall = false,
  });

  @override
  Widget build(BuildContext context) {
    final style = _getRelationStyle(relation, context);

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: isSmall ? 8 : 10,
        vertical: isSmall ? 2 : 4,
      ),
      decoration: BoxDecoration(
        color: style.bgColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: style.borderColor, width: 1),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            style.icon,
            size: isSmall ? 12 : 14,
            color: style.textColor,
          ),
          const SizedBox(width: 4),
          Text(
            relation,
            style: TextStyle(
              color: style.textColor,
              fontSize: isSmall ? 11 : 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  static _RelationStyle _getRelationStyle(String rel, BuildContext context) {
    final lower = rel.toLowerCase().trim();
    if (lower.contains('father') || lower.contains('dad') || lower.contains('papa')) {
      return _RelationStyle(
        bgColor: Colors.blue.shade50,
        borderColor: Colors.blue.shade200,
        textColor: Colors.blue.shade800,
        icon: Icons.man,
      );
    } else if (lower.contains('mother') || lower.contains('mom') || lower.contains('mummy')) {
      return _RelationStyle(
        bgColor: Colors.pink.shade50,
        borderColor: Colors.pink.shade200,
        textColor: Colors.pink.shade800,
        icon: Icons.woman,
      );
    } else if (lower.contains('son') || lower.contains('boy')) {
      return _RelationStyle(
        bgColor: Colors.cyan.shade50,
        borderColor: Colors.cyan.shade200,
        textColor: Colors.cyan.shade800,
        icon: Icons.boy,
      );
    } else if (lower.contains('daughter') || lower.contains('girl')) {
      return _RelationStyle(
        bgColor: Colors.purple.shade50,
        borderColor: Colors.purple.shade200,
        textColor: Colors.purple.shade800,
        icon: Icons.girl,
      );
    } else if (lower.contains('brother')) {
      return _RelationStyle(
        bgColor: Colors.indigo.shade50,
        borderColor: Colors.indigo.shade200,
        textColor: Colors.indigo.shade800,
        icon: Icons.person,
      );
    } else if (lower.contains('sister')) {
      return _RelationStyle(
        bgColor: Colors.deepPurple.shade50,
        borderColor: Colors.deepPurple.shade200,
        textColor: Colors.deepPurple.shade800,
        icon: Icons.person_3,
      );
    } else if (lower.contains('wife') || lower.contains('husband') || lower.contains('spouse')) {
      return _RelationStyle(
        bgColor: const Color(0xFFFFEBEE),
        borderColor: Colors.red.shade200,
        textColor: Colors.red.shade800,
        icon: Icons.favorite,
      );
    } else if (lower.contains('grand')) {
      return _RelationStyle(
        bgColor: Colors.amber.shade50,
        borderColor: Colors.amber.shade200,
        textColor: Colors.amber.shade900,
        icon: Icons.elderly,
      );
    } else if (lower.contains('friend')) {
      return _RelationStyle(
        bgColor: Colors.teal.shade50,
        borderColor: Colors.teal.shade200,
        textColor: Colors.teal.shade800,
        icon: Icons.diversity_3,
      );
    } else {
      return _RelationStyle(
        bgColor: Colors.grey.shade100,
        borderColor: Colors.grey.shade300,
        textColor: Colors.grey.shade800,
        icon: Icons.person_outline,
      );
    }
  }
}

class _RelationStyle {
  final Color bgColor;
  final Color borderColor;
  final Color textColor;
  final IconData icon;

  const _RelationStyle({
    required this.bgColor,
    required this.borderColor,
    required this.textColor,
    required this.icon,
  });
}
