enum Mascot { boy, girl }

enum Level { beginner, intermediate, advanced }

class Profile {
  const Profile({
    required this.id,
    required this.username,
    required this.displayName,
    required this.timeZone,
    required this.uiLanguage,
    required this.mascot,
    required this.mascotLook,
    required this.level,
    required this.dailyGoalXp,
  });

  final String id;
  final String username;
  final String displayName;
  final String timeZone;
  final String uiLanguage; // 'en' or 'ur'
  final Mascot mascot;
  final String mascotLook;
  final Level level;
  final int dailyGoalXp;

  factory Profile.fromRow(Map<String, dynamic> r) => Profile(
        id: r['id'] as String,
        username: r['username'] as String,
        displayName: r['display_name'] as String,
        timeZone: r['time_zone'] as String,
        uiLanguage: r['ui_language'] as String,
        mascot: Mascot.values.byName(r['mascot'] as String),
        mascotLook: r['mascot_look'] as String,
        level: Level.values.byName(r['level'] as String),
        dailyGoalXp: r['daily_goal_xp'] as int,
      );

  Map<String, dynamic> toRow() => {
        'id': id,
        'username': username,
        'display_name': displayName,
        'time_zone': timeZone,
        'ui_language': uiLanguage,
        'mascot': mascot.name,
        'mascot_look': mascotLook,
        'level': level.name,
        'daily_goal_xp': dailyGoalXp,
      };
}

/// Mirrors the database check on app.profiles.username.
final usernamePattern = RegExp(r'^[a-z0-9_]{3,20}$');

const dailyGoalOptions = [10, 20, 30, 50];
