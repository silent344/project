import '../utils/age_calculator.dart';
import 'family_member.dart';
import 'special_date.dart';

enum DateCategory {
  birthday('Birthday', '🎂', 'Birthdays'),
  anniversary('Anniversary', '💍', 'Anniversaries'),
  marriage('Marriage', '💒', 'Marriage Dates'),
  special('Special Dates', '⭐', 'Special Dates');

  final String label;
  final String icon;
  final String pluralLabel;

  const DateCategory(this.label, this.icon, this.pluralLabel);

  static DateCategory fromString(String? val) {
    if (val == null) return DateCategory.special;
    final lower = val.toLowerCase().trim();
    for (final cat in DateCategory.values) {
      if (cat.name.toLowerCase() == lower ||
          cat.label.toLowerCase() == lower ||
          cat.pluralLabel.toLowerCase() == lower) {
        return cat;
      }
    }
    return DateCategory.special;
  }

  String get emptyStateTitle {
    switch (this) {
      case DateCategory.birthday:
        return 'No Birthdays Yet';
      case DateCategory.anniversary:
        return 'No Anniversaries Yet';
      case DateCategory.marriage:
        return 'No Marriage Dates Yet';
      case DateCategory.special:
        return 'No Special Dates Yet';
    }
  }

  String get emptyStateMessage {
    switch (this) {
      case DateCategory.birthday:
        return 'Add family members to see their upcoming birthdays here.';
      case DateCategory.anniversary:
        return 'Add an anniversary date to see it here.';
      case DateCategory.marriage:
        return 'Add a marriage date to see it here.';
      case DateCategory.special:
        return 'Add special milestones and cherished dates to see them here.';
    }
  }
}

class DateRecord {
  final String id;
  final String memberId;
  final String memberName;
  final String memberRelation;
  final DateTime date;
  final DateCategory category;
  final String title;
  final String? notes;
  final DateTime nextOccurrence;
  final int daysRemaining;
  final bool isToday;
  final int milestoneNumber; // Turning age for Birthday, or years elapsed for Anniversary/Marriage

  const DateRecord({
    required this.id,
    required this.memberId,
    required this.memberName,
    required this.memberRelation,
    required this.date,
    required this.category,
    required this.title,
    this.notes,
    required this.nextOccurrence,
    required this.daysRemaining,
    required this.isToday,
    required this.milestoneNumber,
  });

  /// Factory to create a DateRecord from a FamilyMember's Birthday (returns null if member has no birthday)
  static DateRecord? fromBirthday(FamilyMember member) {
    final dob = member.primaryBirthday;
    if (dob == null) return null;
    final info = AgeCalculator.calculateUpcomingBirthday(dob);
    return DateRecord(
      id: '${member.id}_dob',
      memberId: member.id,
      memberName: member.name,
      memberRelation: member.relation,
      date: dob,
      category: DateCategory.birthday,
      title: "${member.name}'s Birthday",
      notes: null,
      nextOccurrence: info.nextBirthdayDate,
      daysRemaining: info.daysRemaining,
      isToday: info.isToday,
      milestoneNumber: info.turningAge,
    );
  }

  /// Factory to create a DateRecord from a FamilyMember's SpecialDate
  factory DateRecord.fromSpecialDate(FamilyMember member, SpecialDate specialDate) {
    final info = AgeCalculator.calculateUpcomingSpecialDate(specialDate.date);
    return DateRecord(
      id: specialDate.id,
      memberId: member.id,
      memberName: member.name,
      memberRelation: member.relation,
      date: specialDate.date,
      category: specialDate.type.category,
      title: specialDate.title,
      notes: specialDate.notes,
      nextOccurrence: info.nextOccurrenceDate,
      daysRemaining: info.daysRemaining,
      isToday: info.isToday,
      milestoneNumber: info.yearsElapsed,
    );
  }
}
