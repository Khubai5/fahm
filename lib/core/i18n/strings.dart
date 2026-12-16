/// Interface strings in English, Urdu and Roman Urdu.
///
/// Every Urdu string must have a Roman Urdu twin; test/strings_test.dart
/// fails the build if one is missing. All Urdu and Roman Urdu here are
/// DRAFTS pending the content reviewer's approval.
enum UiLanguage { en, ur }

class Tr {
  const Tr(this.en, this.ur, this.urRoman);
  final String en;
  final String ur;
  final String urRoman;
}

class S {
  static const appName = Tr('Fahm', 'فہم', 'Fahm');
  static const tagline = Tr(
    'Understand the Qur\'an, one word at a time',
    'قرآن کو ایک ایک لفظ کر کے سمجھیں',
    'Qur\'an ko aik aik lafz kar ke samjhein',
  );
  static const signUp = Tr(
    'Create account',
    'اکاؤنٹ بنائیں',
    'Account banayein',
  );
  static const logIn = Tr('Log in', 'لاگ اِن', 'Log in');
  static const email = Tr('Email', 'ای میل', 'Email');
  static const password = Tr('Password', 'پاس ورڈ', 'Password');
  static const continueGoogle = Tr(
    'Continue with Google',
    'گوگل کے ساتھ جاری رکھیں',
    'Google ke saath jaari rakhein',
  );
  static const continueApple = Tr(
    'Continue with Apple',
    'ایپل کے ساتھ جاری رکھیں',
    'Apple ke saath jaari rakhein',
  );
  static const checkEmail = Tr(
    'Check your email to confirm your account, then log in.',
    'اپنا اکاؤنٹ تصدیق کرنے کے لیے ای میل دیکھیں، پھر لاگ اِن کریں۔',
    'Apna account tasdeeq karne ke liye email dekhein, phir log in karein.',
  );
  static const chooseLanguage = Tr(
    'Choose your app language',
    'ایپ کی زبان منتخب کریں',
    'App ki zaban muntakhib karein',
  );
  static const english = Tr('English', 'انگریزی', 'Angrezi');
  static const urdu = Tr('Urdu', 'اردو', 'Urdu');
  static const yourProfile = Tr(
    'Your profile',
    'آپ کی پروفائل',
    'Aap ki profile',
  );
  static const displayName = Tr('Display name', 'ظاہری نام', 'Zahiri naam');
  static const username = Tr('Username', 'یوزر نیم', 'Username');
  static const usernameRule = Tr(
    '3 to 20 lowercase letters, numbers or _',
    '3 سے 20 چھوٹے حروف، نمبر یا _',
    '3 se 20 chhote huroof, number ya _',
  );
  static const usernameTaken = Tr(
    'That username is taken',
    'یہ یوزر نیم پہلے سے لیا جا چکا ہے',
    'Yeh username pehle se liya ja chuka hai',
  );
  static const timeZone = Tr('Time zone', 'ٹائم زون', 'Time zone');
  static const chooseMascot = Tr(
    'Choose your companion',
    'اپنا ساتھی منتخب کریں',
    'Apna saathi muntakhib karein',
  );
  static const mascotHint = Tr(
    'You can change this later in your profile.',
    'آپ اسے بعد میں پروفائل میں بدل سکتے ہیں۔',
    'Aap ise baad mein profile mein badal sakte hain.',
  );
  static const boy = Tr('Boy', 'لڑکا', 'Larka');
  static const girl = Tr('Girl', 'لڑکی', 'Larki');
  static const yourLevel = Tr('Your level', 'آپ کا درجہ', 'Aap ka darja');
  static const beginner = Tr('Beginner', 'مبتدی', 'Mubtadi');
  static const intermediate = Tr('Intermediate', 'درمیانہ', 'Darmiyana');
  static const advanced = Tr('Advanced', 'ماہر', 'Mahir');
  static const dailyGoal = Tr('Daily goal', 'روزانہ ہدف', 'Rozana hadaf');
  static const xpPerDay = Tr('XP a day', 'XP روزانہ', 'XP rozana');
  static const next = Tr('Next', 'آگے', 'Aage');
  static const back = Tr('Back', 'پیچھے', 'Peechhe');
  static const finish = Tr(
    'Start learning',
    'سیکھنا شروع کریں',
    'Seekhna shuru karein',
  );
  static const signOut = Tr('Log out', 'لاگ آؤٹ', 'Log out');
  static const placeholder = Tr('Placeholder', 'عارضی', 'Aarzi');
  static const notBuiltYet = Tr(
    'Not built yet. Planned for a later milestone.',
    'ابھی نہیں بنا۔ بعد کے مرحلے میں آئے گا۔',
    'Abhi nahin bana. Baad ke marhale mein aaye ga.',
  );
  // Navigation
  static const navHome = Tr('Home', 'ہوم', 'Home');
  static const navPath = Tr('My Path', 'میرا راستہ', 'Mera Rasta');
  static const navProgress = Tr('Progress', 'پیش رفت', 'Pesh Raft');
  static const navFriends = Tr('Friends', 'دوست', 'Dost');
  static const navLeagues = Tr('Leagues', 'لیگز', 'Leagues');
  static const navProfile = Tr('Profile', 'پروفائل', 'Profile');
  // Dashboard
  static const assalamuAlaikum = Tr(
    'Assalamu alaikum',
    'السلام علیکم',
    'Assalam-o-Alaikum',
  );
  static const streak = Tr('Day streak', 'دن کا تسلسل', 'Din ka tasalsul');
  static const continueLearning = Tr(
    'Continue learning',
    'سیکھنا جاری رکھیں',
    'Seekhna jaari rakhein',
  );
  static const tracks = Tr(
    'Learning tracks',
    'سیکھنے کے سلسلے',
    'Seekhne ke silsile',
  );
  static const friendsActivity = Tr(
    'Friends activity',
    'دوستوں کی سرگرمی',
    'Doston ki sargarmi',
  );
  static const weeklyLeague = Tr(
    'Weekly league',
    'ہفتہ وار لیگ',
    'Hafta-war league',
  );
  static const challenges = Tr(
    'Challenge invitations',
    'چیلنج کی دعوتیں',
    'Challenge ki daawatein',
  );
  static const achievements = Tr('Achievements', 'کامیابیاں', 'Kamyabiyan');
  static const genericError = Tr(
    'Something went wrong. Please try again.',
    'کچھ غلط ہو گیا۔ دوبارہ کوشش کریں۔',
    'Kuch ghalat ho gaya. Dobara koshish karein.',
  );

  // Learning path
  static const start = Tr('Start', 'شروع کریں', 'Shuru karein');
  static const review = Tr('Review', 'دہرائیں', 'Dohraein');
  static const lockedHint = Tr(
    'Finish the earlier lessons to unlock this one.',
    'اسے کھولنے کے لیے پچھلے اسباق مکمل کریں۔',
    'Ise kholne ke liye pichhle asbaq mukammal karein.',
  );
  static const lessonComingSoon = Tr(
    'Lesson content is being prepared and reviewed.',
    'سبق کا مواد تیار اور جانچا جا رہا ہے۔',
    'Sabaq ka mawad tayyar aur jaancha ja raha hai.',
  );
  static const pathComingSoon = Tr(
    'This track\'s path will appear once its lessons are ready.',
    'اس سلسلے کا راستہ اسباق تیار ہونے پر نظر آئے گا۔',
    'Is silsile ka rasta asbaq tayyar hone par nazar aaye ga.',
  );
  static const chest = Tr(
    'Treasure chest',
    'خزانے کا صندوق',
    'Khazane ka sandooq',
  );
  static const chestReady = Tr(
    'Reached! Opening chests arrives with rewards.',
    'پہنچ گئے! صندوق کھولنا انعامات کے ساتھ آئے گا۔',
    'Pohanch gaye! Sandooq kholna inamaat ke saath aaye ga.',
  );
  static const milestone = Tr('Milestone', 'سنگِ میل', 'Sang-e-meel');

  // Lesson player
  static const lessonIntro = Tr('Today\'s Ayah', 'آج کی آیت', 'Aaj ki Ayat');
  static const arabicSource = Tr(
    'Arabic text: Tanzil Project (tanzil.net)',
    'عربی متن: تنزیل پروجیکٹ (tanzil.net)',
    'Arabi matn: Tanzil Project (tanzil.net)',
  );
  static const wordCard = Tr('Word', 'لفظ', 'Lafz');
  static const englishMeaning = Tr(
    'English meaning',
    'انگریزی معنی',
    'Angrezi maani',
  );
  static const urduMeaning = Tr('Urdu meaning', 'اردو معنی', 'Urdu maani');
  static const grammar = Tr('Grammar', 'قواعد', 'Qawaid');
  static const pronunciation = Tr('Pronunciation', 'تلفظ', 'Talaffuz');
  static const audioUnavailable = Tr(
    'Audio unavailable right now',
    'آڈیو ابھی دستیاب نہیں',
    'Audio abhi dastiyab nahin',
  );
  static const listenAyah = Tr('Listen to the Ayah', 'آیت سنیں', 'Ayat sunein');
  static const listenWord = Tr('Listen', 'سنیں', 'Sunein');
  static const recitation = Tr('Recitation', 'تلاوت', 'Tilawat');
  static const continueBtn = Tr('Continue', 'جاری رکھیں', 'Jaari rakhein');
  static const check = Tr('Check', 'جانچیں', 'Jaanchein');
  static const correct = Tr('Correct!', 'درست!', 'Durust!');
  static const notQuite = Tr(
    'Not quite. The answer is:',
    'درست نہیں۔ صحیح جواب:',
    'Durust nahin. Sahih jawab:',
  );
  static const whatMeansEn = Tr(
    'What does this word mean?',
    'اس لفظ کا مطلب کیا ہے؟',
    'Is lafz ka matlab kya hai?',
  );
  static const whatMeansUr = Tr(
    'Choose the Urdu meaning',
    'اردو معنی منتخب کریں',
    'Urdu maani muntakhib karein',
  );
  static const matchPairs = Tr(
    'Match each word to its meaning',
    'ہر لفظ کو اس کے معنی سے ملائیں',
    'Har lafz ko us ke maani se milaein',
  );
  static const arrangeWords = Tr(
    'Put the words of the Ayah in order',
    'آیت کے الفاظ ترتیب سے رکھیں',
    'Ayat ke alfaz tarteeb se rakhein',
  );
  static const lessonComplete = Tr(
    'Lesson complete',
    'سبق مکمل',
    'Sabaq mukammal',
  );
  static const score = Tr('Score', 'اسکور', 'Score');
  static const xpEarned = Tr('XP earned', 'حاصل شدہ XP', 'Hasil shuda XP');
  static const streakUp = Tr(
    'Your streak grew!',
    'آپ کا تسلسل بڑھ گیا!',
    'Aap ka tasalsul barh gaya!',
  );
  static const reset = Tr(
    'Start again',
    'دوبارہ شروع کریں',
    'Dobara shuru karein',
  );
  static const wordSources = Tr(
    'Word meanings: Quranic Arabic Corpus (English); Hafiz Nazar Ahmad, Aasaan Urdu Tarjuma (Urdu)',
    'الفاظ کے معنی: قرآنک عربک کارپس (انگریزی)؛ حافظ نذر احمد، آسان اردو ترجمہ (اردو)',
    'Alfaz ke maani: Quranic Arabic Corpus (Angrezi); Hafiz Nazar Ahmad, Aasaan Urdu Tarjuma (Urdu)',
  );

  /// Every string, for the Roman Urdu completeness test.
  static const all = <Tr>[
    appName,
    tagline,
    signUp,
    logIn,
    email,
    password,
    continueGoogle,
    continueApple,
    checkEmail,
    chooseLanguage,
    english,
    urdu,
    yourProfile,
    displayName,
    username,
    usernameRule,
    usernameTaken,
    timeZone,
    chooseMascot,
    mascotHint,
    boy,
    girl,
    yourLevel,
    beginner,
    intermediate,
    advanced,
    dailyGoal,
    xpPerDay,
    next,
    back,
    finish,
    signOut,
    placeholder,
    notBuiltYet,
    navHome,
    navPath,
    navProgress,
    navFriends,
    navLeagues,
    navProfile,
    assalamuAlaikum,
    streak,
    continueLearning,
    tracks,
    friendsActivity,
    weeklyLeague,
    challenges,
    achievements,
    genericError,
    start,
    review,
    lockedHint,
    lessonComingSoon,
    pathComingSoon,
    chest,
    chestReady,
    milestone,
    audioUnavailable,
    listenAyah,
    listenWord,
    recitation,
  ];
}

/// The single rule for showing Urdu: Urdu followed by Roman Urdu in brackets.
String withRoman(String ur, String urRoman) {
  assert(urRoman.trim().isNotEmpty, 'Urdu text "$ur" has no Roman Urdu');
  return '$ur ($urRoman)';
}

extension TrResolve on Tr {
  String resolve(UiLanguage lang) =>
      lang == UiLanguage.en ? en : withRoman(ur, urRoman);
}
