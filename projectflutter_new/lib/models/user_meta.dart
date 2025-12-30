import 'package:cloud_firestore/cloud_firestore.dart';

// User-level meta data (stored at users/{uid}/meta)
class UserMeta {
  int totalReadingMinutes;
  int booksReadCount;
  DateTime? lastReadingDate; // for streak calculation
  int currentStreakDays;
  Map<String, bool> achievements; // achievementId -> unlocked
  int monthlyGoalMinutes; // reading goal in minutes
  int yearlyGoalBooks;

  UserMeta({
    this.totalReadingMinutes = 0,
    this.booksReadCount = 0,
    this.lastReadingDate,
    this.currentStreakDays = 0,
    Map<String, bool>? achievements,
    this.monthlyGoalMinutes = 0,
    this.yearlyGoalBooks = 0,
  }) : achievements = achievements ?? {};

  factory UserMeta.fromMap(Map<String, dynamic>? m) {
    if (m == null) return UserMeta();
    return UserMeta(
      totalReadingMinutes: (m['totalReadingMinutes'] ?? 0) as int,
      booksReadCount: (m['booksReadCount'] ?? 0) as int,
      lastReadingDate:
          m['lastReadingDate'] != null ? (m['lastReadingDate'] as Timestamp).toDate() : null,
      currentStreakDays: (m['currentStreakDays'] ?? 0) as int,
      achievements: ((m['achievements'] ?? {}) as Map).map((k, v) => MapEntry(k as String, v as bool)),
      monthlyGoalMinutes: (m['monthlyGoalMinutes'] ?? 0) as int,
      yearlyGoalBooks: (m['yearlyGoalBooks'] ?? 0) as int,
    );
  }

  Map<String, dynamic> toMap() => {
        'totalReadingMinutes': totalReadingMinutes,
        'booksReadCount': booksReadCount,
        'lastReadingDate': lastReadingDate != null ? Timestamp.fromDate(lastReadingDate!) : null,
        'currentStreakDays': currentStreakDays,
        'achievements': achievements,
        'monthlyGoalMinutes': monthlyGoalMinutes,
        'yearlyGoalBooks': yearlyGoalBooks,
      };
}