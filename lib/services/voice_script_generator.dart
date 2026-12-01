import '../models/family_member.dart';
import '../models/special_date.dart';
import '../utils/age_calculator.dart';

class WishTemplate {
  final String label;
  final String emoji;
  final String message;

  const WishTemplate({
    required this.label,
    required this.emoji,
    required this.message,
  });
}

class VoiceScriptGenerator {
  static String _timeGreeting(DateTime referenceTime, {required bool isHindi}) {
    final hour = referenceTime.hour;
    if (isHindi) {
      if (hour < 12) return 'सुप्रभात!';
      if (hour < 17) return 'नमस्ते!';
      return 'शुभ संध्या!';
    }
    if (hour < 12) return 'Good morning!';
    if (hour < 17) return 'Good afternoon!';
    return 'Good evening!';
  }

  static String _possessive(String name) {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return "someone special's";
    if (trimmed.toLowerCase().endsWith('s')) {
      return "$trimmed'";
    }
    return "$trimmed's";
  }

  /// Formats a natural subject reference combining name & relationship cleanly,
  /// e.g. "your friend Rahul's", "your sister Priya's", or "Rahul's".
  static String _subjectPossessive(
    FamilyMember member, {
    bool includeRelationPrefix = true,
  }) {
    final name = member.name.trim();
    final relation = member.relation.trim();
    final lowerName = name.toLowerCase();
    final lowerRel = relation.toLowerCase();

    if (!includeRelationPrefix ||
        relation.isEmpty ||
        lowerRel == 'other' ||
        lowerRel == 'self' ||
        lowerRel == 'family') {
      return _possessive(name);
    }

    if (lowerName == lowerRel || lowerName.contains(lowerRel)) {
      return 'your ${_possessive(name)}';
    }

    return 'your $lowerRel ${_possessive(name)}';
  }

  /// Generates a friendly, natural, conversational voice announcement script.
  static String generateVoiceAnnouncement({
    required FamilyMember member,
    required SpecialDate specialDate,
    required int daysBefore,
    String languageCode = 'en-IN',
    DateTime? referenceTime,
    int? ageOrYears,
  }) {
    final now = referenceTime ?? DateTime.now();
    final isHindi = languageCode.toLowerCase().startsWith('hi');
    final name = member.name.trim().isNotEmpty ? member.name.trim() : 'Someone Special';
    final relation = member.relation.trim();
    final greeting = _timeGreeting(now, isHindi: isHindi);

    if (isHindi) {
      return _generateHindiAnnouncement(
        member: member,
        specialDate: specialDate,
        daysBefore: daysBefore,
        greeting: greeting,
      );
    }

    // Upcoming reminder (1 day before or 2 days before)
    if (daysBefore == 1) {
      final subject = _subjectPossessive(member, includeRelationPrefix: true);
      switch (specialDate.type) {
        case SpecialDateType.birthday:
          return 'Just a reminder! Tomorrow is $subject birthday.';
        case SpecialDateType.marriage:
          return 'Just a reminder! Tomorrow is $subject marriage anniversary.';
        case SpecialDateType.anniversary:
          return 'Just a reminder! Tomorrow is $subject anniversary.';
        case SpecialDateType.death:
          return 'Just a reminder! Tomorrow is $subject memorial day.';
        case SpecialDateType.other:
          final title = specialDate.title.trim().isNotEmpty
              ? specialDate.title.trim()
              : 'special day';
          return 'Just a reminder! Tomorrow is $title for $name.';
      }
    }

    if (daysBefore >= 2) {
      final subject = _subjectPossessive(member, includeRelationPrefix: true);
      switch (specialDate.type) {
        case SpecialDateType.birthday:
          return 'Heads up! In $daysBefore days it is $subject birthday.';
        case SpecialDateType.marriage:
          return 'Heads up! In $daysBefore days it is $subject marriage anniversary.';
        case SpecialDateType.anniversary:
          return 'Heads up! In $daysBefore days it is $subject anniversary.';
        case SpecialDateType.death:
          return 'Heads up! In $daysBefore days it is $subject memorial day.';
        case SpecialDateType.other:
          return 'Heads up! In $daysBefore days is ${specialDate.title} for $name.';
      }
    }

    // On the Day (daysBefore == 0)
    final hasFriendlyRelation = relation.isNotEmpty &&
        relation.toLowerCase() != 'other' &&
        relation.toLowerCase() != 'self';
    final ageNote = (ageOrYears != null && ageOrYears > 0 && ageOrYears < 130)
        ? (specialDate.type == SpecialDateType.birthday
            ? ' Turning $ageOrYears today!'
            : ' Celebrating ${AgeCalculator.getOrdinal(ageOrYears)} year.')
        : '';

    switch (specialDate.type) {
      case SpecialDateType.birthday:
        final who = _possessive(name);
        return "$greeting Today is $who birthday.$ageNote Would you like me to help you send a birthday message?";
      case SpecialDateType.marriage:
        final subject = _subjectPossessive(
          member,
          includeRelationPrefix: hasFriendlyRelation,
        );
        return '$greeting Today is $subject marriage anniversary.$ageNote Would you like to prepare a lovely anniversary message?';
      case SpecialDateType.anniversary:
        final subject = _subjectPossessive(
          member,
          includeRelationPrefix: hasFriendlyRelation,
        );
        return '$greeting Today is $subject anniversary.$ageNote Would you like to prepare a warm anniversary wish?';
      case SpecialDateType.death:
        final subject = _subjectPossessive(
          member,
          includeRelationPrefix: hasFriendlyRelation,
        );
        return 'Today is $subject memorial day that you saved. Would you like to view the details?';
      case SpecialDateType.other:
        final title = specialDate.title.trim();
        final desc = (title.isNotEmpty && title.toLowerCase() != 'special date')
            ? '$title, an important day you saved for $name'
            : 'an important day you saved for $name';
        return 'Today is $desc. Would you like to see the details?';
    }
  }

  static String _generateHindiAnnouncement({
    required FamilyMember member,
    required SpecialDate specialDate,
    required int daysBefore,
    required String greeting,
  }) {
    final name = member.name.trim().isNotEmpty ? member.name.trim() : 'आपके अपने';
    final relation = member.relation.trim();
    final relPrefix = (relation.isNotEmpty &&
            relation.toLowerCase() != 'other' &&
            relation.toLowerCase() != 'self' &&
            !name.toLowerCase().contains(relation.toLowerCase()))
        ? '$relation '
        : '';

    if (daysBefore == 1) {
      switch (specialDate.type) {
        case SpecialDateType.birthday:
          return 'एक ज़रूरी रिमाइंडर! कल $relPrefix$name का जन्मदिन है।';
        case SpecialDateType.marriage:
          return 'एक ज़रूरी रिमाइंडर! कल $relPrefix$name की शादी की सालगिरह है।';
        case SpecialDateType.anniversary:
          return 'एक ज़रूरी रिमाइंडर! कल $relPrefix$name की एनिवर्सरी है।';
        case SpecialDateType.death:
          return 'एक रिमाइंडर! कल $name की पुण्यतिथि है।';
        case SpecialDateType.other:
          return 'एक रिमाइंडर! कल $name का खास दिन ${specialDate.title} है।';
      }
    }

    if (daysBefore >= 2) {
      switch (specialDate.type) {
        case SpecialDateType.birthday:
          return 'याद दिला दें! $daysBefore दिन बाद $name का जन्मदिन है।';
        case SpecialDateType.marriage:
        case SpecialDateType.anniversary:
          return 'याद दिला दें! $daysBefore दिन बाद $name की सालगिरह है।';
        default:
          return 'याद दिला दें! $daysBefore दिन बाद $name का खास दिन ${specialDate.title} है।';
      }
    }

    switch (specialDate.type) {
      case SpecialDateType.birthday:
        return '$greeting आज $relPrefix$name का जन्मदिन है। क्या आप उन्हें जन्मदिन की शुभकामना भेजना चाहेंगे?';
      case SpecialDateType.marriage:
        return '$greeting आज $relPrefix$name की शादी की सालगिरह है। क्या आप उनके लिए एक प्यारा संदेश तैयार करना चाहेंगे?';
      case SpecialDateType.anniversary:
        return '$greeting आज $relPrefix$name की एनिवर्सरी है। क्या आप शुभकामना संदेश भेजना चाहेंगे?';
      case SpecialDateType.death:
        return 'आज $name की पुण्यतिथि है जो आपने सेव की थी। क्या आप विवरण देखना चाहेंगे?';
      case SpecialDateType.other:
        return 'आज $name के लिए सेव किया हुआ खास दिन ${specialDate.title} है। क्या आप विवरण देखना चाहेंगे?';
    }
  }

  /// Generates clean notification title and body consistent with existing alerts.
  static ({String title, String body}) generateNotificationContent({
    required FamilyMember member,
    required SpecialDate specialDate,
    required int daysBefore,
    int? ageOrYears,
  }) {
    final name = member.name.trim();
    final occasion = specialDate.title.trim().isNotEmpty
        ? specialDate.title.trim()
        : specialDate.type.label;

    if (daysBefore == 0) {
      final emoji = specialDate.type == SpecialDateType.death ? '🕊️' : '🎉';
      final title = "$emoji $name's $occasion Today!";
      String body;
      if (specialDate.type == SpecialDateType.birthday &&
          ageOrYears != null &&
          ageOrYears > 0 &&
          ageOrYears < 130) {
        body =
            "$name turns $ageOrYears today! Tap to hear or send a personalized birthday wish. 💖";
      } else if (specialDate.type == SpecialDateType.death) {
        body = "Today is $name's memorial day. Tap to view details.";
      } else {
        body =
            "Today is $name's $occasion! Tap to send warm wishes or view details. 💖";
      }
      return (title: title, body: body);
    }

    if (daysBefore == 1) {
      final title = "⏰ Tomorrow is $name's $occasion!";
      final body =
          "Reminder: Tomorrow is $name's special day. Tap for smart reminder options. 🎈";
      return (title: title, body: body);
    }

    final title = "⏰ In $daysBefore Days: $name's $occasion";
    final body =
        "Heads up! $name's $occasion is coming up in $daysBefore days. 📅";
    return (title: title, body: body);
  }

  static String sampleAnnouncement(String languageCode) {
    if (languageCode.toLowerCase().startsWith('hi')) {
      return 'सुप्रभात! आज आपके मित्र Rahul का जन्मदिन है। क्या आप उन्हें जन्मदिन की खास शुभकामना भेजना चाहेंगे?';
    }
    return "Good morning! Today is Rahul's birthday. Would you like me to help you send him a birthday message?";
  }

  /// Generates personalized message templates for user review (never auto-sent).
  static List<WishTemplate> generatePersonalizedWishes({
    required FamilyMember member,
    required SpecialDate specialDate,
    String languageCode = 'en-IN',
    int? ageOrYears,
  }) {
    final name = member.name.trim().isNotEmpty ? member.name.trim() : 'Friend';
    final relation = member.relation.trim();
    final isHindi = languageCode.toLowerCase().startsWith('hi');
    final relNote = (relation.isNotEmpty &&
            relation.toLowerCase() != 'other' &&
            relation.toLowerCase() != 'self' &&
            !name.toLowerCase().contains(relation.toLowerCase()))
        ? 'dear $relation'
        : name;

    final ageText = (ageOrYears != null && ageOrYears > 0 && ageOrYears < 130)
        ? ' on turning $ageOrYears'
        : '';
    final yearText = (ageOrYears != null && ageOrYears > 0 && ageOrYears < 130)
        ? ' ${AgeCalculator.getOrdinal(ageOrYears)}'
        : '';

    if (isHindi) {
      switch (specialDate.type) {
        case SpecialDateType.birthday:
          return [
            WishTemplate(
              label: 'Warm & Heartfelt',
              emoji: '💖',
              message:
                  'जन्मदिन की ढेरों शुभकामनाएं $name! 🎉 ईश्वर आपको हमेशा खुश, स्वस्थ और सफल रखे। आपका हर दिन खुशियों से भरा रहे! 🎂✨',
            ),
            WishTemplate(
              label: 'Short & Sweet',
              emoji: '🎂',
              message:
                  'Happy Birthday $name! 🎂🎁 आपका आने वाला साल खुशियों और कामयाबी से भरा हो। 💖',
            ),
            WishTemplate(
              label: 'Cheerful',
              emoji: '🥳',
              message:
                  'बार-बार दिन ये आए, बार-बार दिल ये गाए! 🥳 जन्मदिन मुबारक हो $name! आज का दिन खूब धूमधाम से मनाएं! 🎉🍰',
            ),
          ];
        case SpecialDateType.marriage:
        case SpecialDateType.anniversary:
          return [
            WishTemplate(
              label: 'Warm & Loving',
              emoji: '💐',
              message:
                  'शादी की सालगिरह की हार्दिक शुभकामनाएं $name! 💐✨ आपका साथ और प्यार हमेशा ऐसे ही बना रहे और जीवन में खुशियां बढ़ती रहें। 💖',
            ),
            WishTemplate(
              label: 'Short & Sweet',
              emoji: '💍',
              message:
                  'Happy Anniversary $name! 💍❤️ भगवान आपकी जोड़ी को हमेशा सलामत और खुशहाल रखे।',
            ),
          ];
        case SpecialDateType.death:
          return [
            WishTemplate(
              label: 'Respectful Tribute',
              emoji: '🕊️',
              message:
                  'श्रद्धांजलि और सादर नमन। 🕊️ $name की यादें हमेशा हमारे दिलों में जीवित रहेंगी। 🙏',
            ),
          ];
        case SpecialDateType.other:
          return [
            WishTemplate(
              label: 'Warm Wishes',
              emoji: '🌟',
              message:
                  '${specialDate.title} की हार्दिक शुभकामनाएं $name! 🌟 आपका यह खास दिन मंगलमय हो। 💖',
            ),
          ];
      }
    }

    switch (specialDate.type) {
      case SpecialDateType.birthday:
        return [
          WishTemplate(
            label: 'Warm & Heartfelt',
            emoji: '💖',
            message:
                'Happy Birthday, $name! 🎉 Wishing you good health, endless smiles, and a truly wonderful year ahead$ageText. So grateful to have you in my life! 🎂💖',
          ),
          WishTemplate(
            label: 'Short & Sweet',
            emoji: '🎂',
            message:
                'Happy Birthday, $name! 🎂✨ May your special day be filled with joy, laughter, and love!',
          ),
          WishTemplate(
            label: 'Fun & Cheerful',
            emoji: '🥳',
            message:
                'Hip hip hooray — it’s $name’s big day! 🥳🎈 Have an amazing birthday celebration, my $relNote! Save me a slice of cake! 🍰🎉',
          ),
        ];
      case SpecialDateType.marriage:
      case SpecialDateType.anniversary:
        return [
          WishTemplate(
            label: 'Warm & Loving',
            emoji: '💍',
            message:
                'Happy$yearText Anniversary, $name! 💍💐 Wishing a lifetime of love, laughter, and beautiful memories together. Celebrate big today! 💖✨',
          ),
          WishTemplate(
            label: 'Short & Sweet',
            emoji: '❤️',
            message:
                'Happy Anniversary, $name! ❤️🥂 May your bond grow even stronger with every passing year!',
          ),
          WishTemplate(
            label: 'Family Blessing',
            emoji: '🌸',
            message:
                'Warmest wishes on your special$yearText anniversary, $name! 🌸 So thankful for all the love and warmth you bring into our lives. 💝',
          ),
        ];
      case SpecialDateType.death:
        return [
          WishTemplate(
            label: 'Respectful Tribute',
            emoji: '🕊️',
            message:
                'Remembering $name today with love, warmth, and cherished memories. Forever in our hearts. 🕊️🙏',
          ),
        ];
      case SpecialDateType.other:
        final title = specialDate.title.trim().isNotEmpty
            ? specialDate.title.trim()
            : 'Special Day';
        return [
          WishTemplate(
            label: 'Warm Celebration',
            emoji: '🌟',
            message:
                'Wishing you a wonderful $title, $name! 🌟 Hope today brings plenty of smiles and unforgettable moments. 💖',
          ),
          WishTemplate(
            label: 'Short & Friendly',
            emoji: '✨',
            message:
                'Thinking of you on your $title, $name! ✨ Wishing you all the very best today and always!',
          ),
        ];
    }
  }
}
