import 'package:flutter/widgets.dart';

import '../auth/login_provider.dart';
import '../domain/injury.dart';
import '../domain/models.dart';

/// Language setting in Me.
enum AppLanguageChoice { system, en, ko }

/// All UI text in English and Korean. The app locale is set from
/// Me › Language (System / English / 한국어).
class S {
  const S(this.ko);

  final bool ko;

  static S of(BuildContext context) =>
      S(Localizations.maybeLocaleOf(context)?.languageCode == 'ko');

  String _t(String en, String kr) => ko ? kr : en;

  // ---- data labels ----
  String part(BodyPart p) => switch (p) {
    BodyPart.chest => _t('Chest', '가슴'),
    BodyPart.back => _t('Back', '등'),
    BodyPart.shoulders => _t('Shoulders', '어깨'),
    BodyPart.arms => _t('Arms', '팔'),
    BodyPart.legs => _t('Legs', '하체'),
    BodyPart.core => _t('Core', '코어'),
    BodyPart.stretching => _t('Stretching', '스트레칭'),
    BodyPart.cardio => _t('Cardio', '유산소'),
  };

  String partShort(BodyPart p) => ko ? part(p) : p.short;

  String equipment(Equipment e) => switch (e) {
    Equipment.bodyweight => _t('Bodyweight', '맨몸'),
    Equipment.dumbbell => _t('Dumbbell', '덤벨'),
    Equipment.barbell => _t('Barbell', '바벨'),
    Equipment.machine => _t('Machine', '머신'),
    Equipment.cable => _t('Cable', '케이블'),
    Equipment.pullupBar => _t('Pull-up bar', '철봉'),
    Equipment.kettlebell => _t('Kettlebell', '케틀벨'),
    Equipment.band => _t('Band', '밴드'),
    Equipment.other => _t('Other', '기타'),
  };

  String access(EquipmentAccess a) => switch (a) {
    EquipmentAccess.gym => _t('Gym', '헬스장'),
    EquipmentAccess.dumbbells => _t('Dumbbells', '덤벨'),
    EquipmentAccess.bodyweight => _t('Bodyweight', '맨몸'),
  };

  String level(Level l) => switch (l) {
    Level.beginner => _t('Beginner', '초급'),
    Level.intermediate => _t('Intermediate', '중급'),
    Level.advanced => _t('Advanced', '고급'),
  };

  String name(Exercise e) => ko && e.nameKo.isNotEmpty ? e.nameKo : e.name;

  List<String> steps(Exercise e) =>
      ko && e.stepsKo.isNotEmpty ? e.stepsKo : e.steps;
  List<String> tips(Exercise e) =>
      ko && e.tipsKo.isNotEmpty ? e.tipsKo : e.tips;

  /// Rep targets are stored in English ("10 each leg", "30-60 sec").
  String reps(String r) {
    if (!ko) return r;
    return r
        .replaceAll(' each leg', ' (한쪽씩)')
        .replaceAll(' each side', ' (한쪽씩)')
        .replaceAllMapped(RegExp(r'^(.*) total$'), (m) => '총 ${m[1]}')
        .replaceAll(' sec', '초');
  }

  String setsReps(Exercise e) => '${e.sets} × ${reps(e.reps)}';

  String workoutTitle(List<Exercise> exercises) {
    final parts = <BodyPart>[];
    for (final e in exercises) {
      if (!parts.contains(e.part)) parts.add(e.part);
    }
    if (parts.isEmpty) return todaysSet;
    if (parts.length > 2) return _t('Full body day', '전신 데이');
    return '${parts.map(part).join(' + ')}${_t(' day', ' 데이')}';
  }

  // ---- dates ----
  static const List<String> _weekdaysEn = [
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday',
    'Sunday',
  ];
  static const List<String> _weekdaysKo = ['월', '화', '수', '목', '금', '토', '일'];
  static const List<String> _monthsEn = [
    'January',
    'February',
    'March',
    'April',
    'May',
    'June',
    'July',
    'August',
    'September',
    'October',
    'November',
    'December',
  ];

  String weekdayShort(DateTime d) => ko
      ? _weekdaysKo[d.weekday - 1]
      : _weekdaysEn[d.weekday - 1].substring(0, 3).toUpperCase();

  /// "Thursday, Dec 3" / "12월 3일 목요일"
  String longDate(DateTime d) => ko
      ? '${d.month}월 ${d.day}일 ${_weekdaysKo[d.weekday - 1]}요일'
      : '${_weekdaysEn[d.weekday - 1]}, ${_monthsEn[d.month - 1].substring(0, 3)} ${d.day}';

  /// "Wed, Dec 2" / "12월 2일 (수)"
  String shortDate(DateTime d) => ko
      ? '${d.month}월 ${d.day}일 (${_weekdaysKo[d.weekday - 1]})'
      : '${_weekdaysEn[d.weekday - 1].substring(0, 3)}, ${_monthsEn[d.month - 1].substring(0, 3)} ${d.day}';

  /// "Dec 2" / "12월 2일"
  String dayMonth(DateTime d) => ko
      ? '${d.month}월 ${d.day}일'
      : '${_monthsEn[d.month - 1].substring(0, 3)} ${d.day}';

  /// "December 2026" / "2026년 12월"
  String monthYear(DateTime d) =>
      ko ? '${d.year}년 ${d.month}월' : '${_monthsEn[d.month - 1]} ${d.year}';

  String monthOnly(DateTime d) => ko ? '${d.month}월' : _monthsEn[d.month - 1];

  List<String> get weekdayLetters => ko
      ? const ['일', '월', '화', '수', '목', '금', '토']
      : const ['S', 'M', 'T', 'W', 'T', 'F', 'S'];

  // ---- tabs ----
  String get tabHome => _t('Home', '홈');

  // ---- home dashboard ----
  List<String> get weekdayLettersMon => ko
      ? const ['월', '화', '수', '목', '금', '토', '일']
      : const ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
  String readyToday(List<BodyPart> parts) {
    final names = parts.take(2).map(part).join(ko ? '·' : ' & ');
    return _t('$names ready today', '오늘은 $names 운동하기 좋아요');
  }

  String get goLight => _t('Go light today', '오늘은 가볍게 해요');
  String get thisWeek => _t('this week', '이번 주');
  String get statWorkouts => _t('Workouts', '운동');
  String get statSets => _t('Sets', '세트');
  String get statVolume => _t('Volume', '볼륨');
  String get statTime => _t('Time', '시간');
  String get hoursUnit => _t('h', '시간');
  String ringLabel(int w, int wGoal, int sets, int setGoal) => _t(
    '$w of $wGoal workouts and $sets of $setGoal sets this week',
    '이번 주 운동 $wGoal회 중 $w회, 세트 $setGoal개 중 $sets개',
  );
  String get muscleReadiness => _t('Muscle readiness', '부위별 회복');
  String get readinessHint => _t('From your last sets', '최근 세트 기준');
  String get partReady => _t('Ready', '회복 완료');
  String get weeklyVolume => _t('Weekly volume', '주간 볼륨');
  String vsLastWeek(int pct) {
    final sign = pct > 0 ? '+' : '';
    return _t('$sign$pct% vs last week', '지난주 대비 $sign$pct%');
  }

  String daysAgo(int n) => n <= 0
      ? _t('Today', '오늘')
      : n == 1
      ? _t('Yesterday', '어제')
      : _t('$n days ago', '$n일 전');
  String get newBestTag => _t('NEW BEST', '신기록');
  String drawPartDay(BodyPart p) =>
      _t('Draw a ${part(p).toLowerCase()} day', '${part(p)} 운동 뽑기');
  String get drawASet => _t('Spin a set', '운동 뽑기');
  String get logShort => _t('Log manually', '직접 기록');
  String get noStatsYet => _t(
    'Your weekly numbers show up here after your first workout.',
    '첫 운동을 마치면 이번 주 통계가 여기에 나와요.',
  );
  String get spinSheetTitle => _t("Today's draw", '오늘의 뽑기');
  String activeDays(int n) => _t(n == 1 ? '1 day' : '$n days', '$n일 운동');
  String get partBalance => _t('Part balance', '부위 균형');
  String get last4Weeks => _t('Last 4 weeks', '최근 4주');
  String lagging(BodyPart p) => _t(
    '${part(p)} ${p == BodyPart.legs || p == BodyPart.arms || p == BodyPart.shoulders ? 'are' : 'is'} falling behind',
    '${part(p)} 운동이 부족해요',
  );
  String get balanced => _t('Nicely balanced', '부위별로 고르게 하고 있어요');
  String get balanceEmpty => _t(
    'Log a few workouts to see your balance.',
    '운동을 몇 번 기록하면 부위 균형이 보여요.',
  );
  String drawPart(BodyPart p) => _t('Draw ${part(p).toLowerCase()}', '${part(p)} 뽑기');
  String get tipOfDay => _t("TODAY'S TIP", '오늘의 팁');
  String get activity => _t('Activity', '운동 기록');
  String weeksBack(int n) => _t('Last $n weeks', '최근 $n주');
  String get currentStreak => _t('Current streak', '현재 연속');
  String get longestStreak => _t('Longest streak', '최장 연속');
  String dayCount(int n) => _t(n == 1 ? '1 day' : '$n days', '$n일');
  String get heatLess => _t('Less', '적음');
  String get heatMore => _t('More', '많음');
  String heatmapLabel(int weeks, int active) => _t(
    'Workouts in the last $weeks weeks: $active days',
    '최근 $weeks주 동안 $active일 운동',
  );
  String get streakTitle => _t('STREAK', '연속 기록');
  String streakBest(int n) => _t('Best: ${dayCount(n)}', '최고 기록: ${dayCount(n)}');
  String get streakNewBest => _t('New personal best!', '최고 연속 기록 경신!');
  String get streakKeep => _t(
    'Train tomorrow to keep it going.',
    '내일도 운동하면 이어져요.',
  );
  String exercisesTotal(int n) => _t('$n exercises', '운동 $n개');
  String triedCount(int n) => _t('$n tried', '해 본 운동 $n개');
  String get bestStreak => _t('Best streak', '최장 연속');

  // ---- profile, body weight, injuries ----
  String injuryArea(InjuryArea a) => switch (a) {
    InjuryArea.neck => _t('Neck', '목'),
    InjuryArea.shoulder => _t('Shoulder', '어깨'),
    InjuryArea.elbow => _t('Elbow', '팔꿈치'),
    InjuryArea.wrist => _t('Wrist', '손목'),
    InjuryArea.lowerBack => _t('Lower back', '허리'),
    InjuryArea.hip => _t('Hip', '골반·고관절'),
    InjuryArea.knee => _t('Knee', '무릎'),
    InjuryArea.ankle => _t('Ankle', '발목'),
  };
  String sexName(Sex x) => switch (x) {
    Sex.male => _t('Male', '남성'),
    Sex.female => _t('Female', '여성'),
    Sex.other => _t('Other', '기타'),
  };
  String injuryWarning(Set<InjuryArea> areas) {
    final names = areas.map(injuryArea).join(', ');
    return _t(
      'Loads your injured area ($names). Kept out of draws and suggestions.',
      '다친 부위($names)에 부담이 가는 운동이에요. 뽑기와 추천에서 빠져요.',
    );
  }

  String get obProfileTitle => _t('About you', '기본 정보');
  String get obProfileBody => _t(
    'Used for your weight chart. Everything is optional and stays on this phone.',
    '체중 변화 그래프에 쓰여요. 모두 선택 사항이고, 이 기기에만 저장돼요.',
  );
  String get obProfileHint => _t('You can change this later in Me.', '내 정보에서 언제든 바꿀 수 있어요.');
  String get obInjuryTitle => _t('Any injuries?', '다친 곳이 있나요?');
  String get obInjuryBody => _t(
    "Pick an area or describe it. Exercises that load it won't be drawn.",
    '부위를 고르거나 직접 적어 주세요. 그 부위에 부담이 가는 운동은 뽑지 않아요.',
  );
  String get obInjuryHint => _t(
    'This is not medical advice. Follow your doctor or physio.',
    '의학적 조언이 아니에요. 의사나 물리치료사의 안내를 따르세요.',
  );
  String get skipForNow => _t('Skip for now', '입력 안 하기');
  String get bodyWeight => _t('Body weight', '체중');
  String get heightLabel => _t('Height', '키');
  String get birthYearLabel => _t('Birth year', '출생 연도');
  String get sexLabel => _t('Sex', '성별');
  String get notSet => _t('Not set', '입력 안 함');
  String get injuriesLabel => _t('Injuries', '부상 부위');
  String get injuryNoteLabel => _t('Describe it (optional)', '직접 적기 (선택)');
  String get injuryNoteHint => _t('e.g. left knee meniscus', '예: 왼쪽 무릎 연골');
  String detectedAreas(Set<InjuryArea> areas) => _t(
    'Also avoiding: ${areas.map(injuryArea).join(', ')}',
    '함께 제외할 부위: ${areas.map(injuryArea).join(', ')}',
  );
  String get noInjuries => _t('No injuries', '다친 곳 없음');
  /// "운동 [3개]를 뽑기에서 빼고 있어요." split so the count can be colored.
  (String, String, String) injuryBlockedParts(int n) => ko
      ? ('운동 ', '$n개', '를 뽑기에서 빼고 있어요.')
      : ('', '$n exercises', ' are kept out of draws.');
  String get injuriesSaved => _t('Injuries saved', '부상 부위를 저장했어요');
  String injuryAreaCount(int n) => _t('$n areas', '$n곳');
  String get profileAndBody => _t('Body', '몸 상태');
  String get pickerDone => _t('Done', '확인');
  String get pickerClear => _t('Clear', '지우기');
  String get pickerSelect => _t('Select', '선택');
  String get logWeight => _t('Log weight', '체중 기록');
  String get weightTrend => _t('Weekly weight', '주간 체중 변화');
  String weightChange(String delta, String unit) =>
      _t('$delta $unit since first entry', '첫 기록 대비 $delta $unit');
  String get noWeightYet => _t(
    'Log your weight to see the weekly trend.',
    '체중을 기록하면 주간 변화가 보여요.',
  );
  String get weightHistory => _t('Entries', '체중 기록 목록');
  String get save => _t('Save', '저장');
  String get saved => _t('Saved', '저장됐어요');
  String get cancel => _t('Cancel', '취소');
  String get delete => _t('Delete', '삭제');
  String get enterNumber => _t('Enter a number', '숫자를 입력해 주세요');
  String weightChartLabel(String first, String last, String unit, int weeks) => _t(
    'Weekly average weight over $weeks weeks: from $first to $last $unit',
    '$weeks주 동안 주 평균 체중: $first에서 $last $unit',
  );

  /// Final consonant (받침) index of the last Hangul syllable: 0 = none,
  /// 8 = ㄹ, null = not Hangul (then both particle forms are shown).
  static int? _jong(String word) {
    final t = word.trimRight();
    if (t.isEmpty) return null;
    final c = t.codeUnitAt(t.length - 1);
    if (c < 0xAC00 || c > 0xD7A3) return null;
    return (c - 0xAC00) % 28;
  }

  /// 이/가
  static String _subject(String w) => switch (_jong(w)) {
    null => '이(가)',
    0 => '가',
    _ => '이',
  };

  /// 은/는
  static String _topic(String w) => switch (_jong(w)) {
    null => '은(는)',
    0 => '는',
    _ => '은',
  };

  /// 으로/로 (ㄹ 받침도 로)
  static String _toward(String w) => switch (_jong(w)) {
    null => '(으)로',
    0 || 8 => '로',
    _ => '으로',
  };

  // ---- account ----
  String providerName(LoginProvider p) => switch (p) {
    LoginProvider.kakao => _t('Kakao', '카카오'),
    LoginProvider.google => 'Google',
    LoginProvider.apple => 'Apple',
  };
  String continueWith(LoginProvider p) =>
      _t('Continue with ${providerName(p)}', '${providerName(p)}로 시작하기');
  String get loginTitle => _t('Keep every set', '운동 기록을 계정에 보관해요');
  String get loginBody => _t(
    'Sign in so your workouts stay with you, even on a new phone.',
    '로그인하면 폰을 바꿔도 운동 기록이 그대로 남아요.',
  );
  String get otherLoginMethods => _t('Other ways to sign in', '다른 방법으로 로그인');
  String get loginTerms => _t(
    'By continuing you agree to the Terms and the Privacy Policy.',
    '계속하면 이용약관과 개인정보 처리방침에 동의하게 돼요.',
  );
  String get loginFailed =>
      _t("Couldn't sign in. Please try again.", '로그인하지 못했어요. 다시 시도해 주세요.');
  String get account => _t('ACCOUNT', '계정');
  String get signedInAs => _t('Signed in as', '로그인 계정');
  String accountValue(LoginProvider? p, String? email) {
    if (email != null && email.isNotEmpty) return email;
    if (p == null) return _t('Signed in', '로그인됨');
    return _t('${providerName(p)} account', '${providerName(p)} 계정');
  }

  String get signOut => _t('Sign out', '로그아웃');
  String get signOutTitle => _t('Sign out?', '로그아웃할까요?');
  String get signOutBody => _t(
    'Your workouts are backed up to your account and come back when you sign in again. They are removed from this phone.',
    '운동 기록은 계정에 백업돼 있어서 다시 로그인하면 돌아와요. 이 폰에서는 지워져요.',
  );
  String signOutPending(int n) => _t(
    "$n changes haven't reached the server yet and will be lost. Connect to the internet first if you can.",
    '아직 서버에 올라가지 않은 기록 $n개는 사라져요. 가능하면 인터넷에 연결한 뒤 로그아웃하세요.',
  );
  String get signOutHealthLocal => _t(
    "Body weight and injuries aren't backed up (your choice), so they are removed with the rest.",
    '체중·부상 정보는 백업하지 않도록 설정돼 있어서 함께 지워져요.',
  );
  String get deleteAccount => _t('Delete account', '계정 삭제');
  String get deleteAccountTitle => _t('Delete your account?', '계정을 삭제할까요?');
  String get deleteAccountBody => _t(
    "Your account and every workout saved on the server are deleted for good, and so are the records on this phone. This can't be undone.",
    '계정과 서버에 저장된 모든 운동 기록이 영구 삭제되고, 이 폰의 기록도 지워져요. 되돌릴 수 없어요.',
  );
  String get accountDeleted => _t('Your account was deleted.', '계정을 삭제했어요.');
  String get loadingAccount =>
      _t('Loading your records…', '계정의 기록을 불러오는 중…');

  // ---- backup ----
  String get backupLabel => _t('Backup', '백업');
  String get backupSyncing => _t('Backing up…', '백업 중…');
  String get backupFailed =>
      _t('Offline · tap to retry', '연결 안 됨 · 눌러서 다시 시도');
  String get backupWaiting => _t('Waiting', '대기 중');
  String backupAt(DateTime t) => _t(
    'Backed up ${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}',
    '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')} 백업됨',
  );
  String get healthBackup => _t('Back up weight & injuries', '체중·부상 백업');
  String get onLabel => _t('On', '켜짐');
  String get offLabel => _t('Off', '꺼짐');
  String get healthSyncTitle =>
      _t('Back up body weight and injuries too?', '체중·부상 정보도 백업할까요?');
  String get healthSyncBody => _t(
    'Body weight and injury details are health information, so they are backed up only if you agree separately.\n\n'
    '• What: body-weight entries, injured areas and your injury note\n'
    '• Why: to keep them when you change phones\n'
    '• Where: TodaySet server (Supabase, Seoul region), until you turn this off or delete your account\n\n'
    'You can say no: they then stay on this phone only, and are removed when you sign out. '
    'Turning it off later deletes them from the server.',
    '체중과 부상 정보는 건강 정보라서 따로 동의하실 때만 백업해요.\n\n'
    '• 항목: 체중 기록, 부상 부위, 부상 메모\n'
    '• 목적: 폰을 바꿔도 기록을 유지하기 위해\n'
    '• 보관: TodaySet 서버(Supabase, 서울 리전), 백업을 끄거나 계정을 삭제할 때까지\n\n'
    '동의하지 않아도 앱은 그대로 쓸 수 있어요. 대신 이 폰에만 저장되고 로그아웃하면 지워져요. '
    '나중에 백업을 끄면 서버에서 삭제해요.',
  );
  String get healthSyncAgree => _t('Agree and back up', '동의하고 백업');
  String get healthSyncKeepLocal => _t('Keep on this phone', '이 폰에만 저장');
  String get healthSyncTurnOff =>
      _t('Turn off and delete from server', '백업 끄고 서버에서 삭제');
  String get healthSyncKeepOn => _t('Keep backing up', '계속 백업');
  String get healthSyncOnDone =>
      _t('Weight and injuries are backed up too', '체중·부상 정보도 백업해요');
  String get healthSyncOffDone => _t(
    'Deleted weight and injuries from the server',
    '서버의 체중·부상 정보를 삭제했어요',
  );
  String get networkNeeded => _t(
    'This needs the internet. Connect and try again.',
    '인터넷 연결이 필요해요. 연결한 뒤 다시 시도해 주세요.',
  );
  String get actionFailed =>
      _t('Something went wrong. Please try again.', '문제가 생겼어요. 다시 시도해 주세요.');

  // ---- confirmations ----
  String get deleteWeightTitle =>
      _t('Delete this weight entry?', '이 체중 기록을 삭제할까요?');
  String get discardTitle =>
      _t('Leave without saving?', '저장하지 않고 나갈까요?');
  String get discardBody => _t(
    "Changes you haven't saved will be lost.",
    '저장하지 않은 변경 사항은 사라져요.',
  );
  String get keepEditing => _t('Keep editing', '계속 수정');
  String get leave => _t('Leave', '나가기');
  String get discardPicksTitle =>
      _t('Discard your picks?', '고른 운동을 버릴까요?');
  String discardPicksBody(int n) =>
      _t('$n picked exercises will be cleared.', '고른 운동 $n개가 사라져요.');
  String get leaveResultTitle =>
      _t('Leave this set?', '뽑은 운동을 버릴까요?');
  String get leaveResultBody => _t(
    "This draw won't be kept, and used respins don't come back.",
    '돌아가면 지금 결과는 사라지고, 사용한 다시 뽑기 횟수도 돌아오지 않아요.',
  );
  String get stay => _t('Stay', '머무르기');
  String get exitNoSetsBody => _t(
    "You haven't finished any sets, so nothing will be saved.",
    '아직 완료한 세트가 없어서 아무것도 저장되지 않아요.',
  );
  String get finishEarlyTitle => _t('Finish the workout?', '운동을 마칠까요?');
  String finishEarlyBody(int n) => _t(
    "$n sets aren't marked done and won't be saved.",
    '완료 표시하지 않은 세트 $n개는 저장되지 않아요.',
  );
  String get pressBackToExit =>
      _t('Press back again to exit', '한 번 더 누르면 앱이 종료돼요');
  String get openSpin => _t('Spin a workout', '운동 뽑기');
  String get tabHistory => _t('History', '기록');
  String get tabCollection => _t('Collection', '도감');
  String get tabMe => _t('Me', '내 정보');

  // ---- onboarding ----
  String get skip => _t('Skip', '건너뛰기');
  String stepOf(int n, int total) => _t('Step $n of $total', '$total단계 중 $n단계');
  String get obEquipTitle => _t('Where do you train?', '어디서 운동하나요?');
  String get obEquipBody => _t(
    "We'll only draw exercises you can actually do. You can change this anytime.",
    '할 수 있는 운동만 뽑아드려요. 언제든 바꿀 수 있어요.',
  );
  String get obEquipHint =>
      _t('Next: your level, units and profile.', '다음 단계: 운동 수준, 무게 단위, 기본 정보');
  String get obGym => _t('Gym', '헬스장');
  String get obGymSub => _t('Barbells, machines, cables', '바벨, 머신, 케이블');
  String get obHome => _t('Dumbbells at home', '집에서 덤벨로');
  String get obHomeSub => _t('Dumbbells and bodyweight', '덤벨과 맨몸 운동');
  String get obNone => _t('No equipment', '기구 없이');
  String get obNoneSub => _t('Bodyweight only, anywhere', '어디서든 맨몸으로');
  String get obLevelTitle => _t('How experienced are you?', '운동 경력이 어느 정도인가요?');
  String get obLevelBody => _t(
    'Beginners never get heavy or highly technical lifts.',
    '초급을 고르면 고중량이나 기술이 어려운 운동은 나오지 않아요.',
  );
  String get obLevelHint => _t('Next: kg or lb.', '다음 단계: 무게 단위');
  String get obBeginnerSub =>
      _t('New to the gym or coming back', '처음이거나 오랜만에 다시 시작');
  String get obIntermediateSub =>
      _t('Comfortable with the main lifts', '기본 운동은 익숙해요');
  String get obAdvancedSub =>
      _t('Training seriously for years', '몇 년째 꾸준히 운동해요');
  String get obUnitTitle => _t('Kilograms or pounds?', '무게 단위를 골라 주세요');
  String get obUnitBody =>
      _t('Used for every weight you log.', '운동 무게와 체중 기록에 모두 쓰여요.');
  String get obUnitHint =>
      _t('You can change all of this in Me.', '모두 내 정보에서 바꿀 수 있어요.');
  String get kilograms => _t('Kilograms', '킬로그램');
  String get pounds => _t('Pounds', '파운드');
  String get continueLabel => _t('Continue', '다음');
  String get startSpinning => _t('Start spinning', '시작하기');

  // ---- home ----
  String streakDays(int n) => _t('$n-day streak', '$n일 연속');
  String get startStreak => _t('Start a streak', '연속 기록 시작');
  String get homeTitle => _t("What's today's set?", '오늘은 뭐 할까요?');
  String get dailyEyebrow => _t("TODAY'S COMMON DRAW", '모두의 오늘 세트');
  String get dailyTitle =>
      _t('Same 4 exercises for everyone', '오늘은 모두가 같은 운동 4개를 해요');
  String resetsIn(int h, int m) =>
      _t('Resets in ${h}h ${m}m', '$h시간 $m분 후 바뀌어요');
  String get bodyParts => _t('Body parts', '운동 부위');
  String get allRandom => _t('All random', '전체 랜덤');
  String get exercisesLabel => _t('Exercises', '운동 개수');
  String get fewer => _t('Fewer', '줄이기');
  String get more => _t('More', '늘리기');
  String get spin => _t('Spin', '뽑기');
  String get noMatch =>
      _t('No exercises match these settings.', '이 조건에 맞는 운동이 없어요.');
  String onlyMatch(int n) =>
      _t('Only $n exercises match these settings.', '이 조건에 맞는 운동은 $n개뿐이에요.');

  // ---- result ----
  String get todaysSet => _t("Today's set", '오늘의 운동');
  String get back => _t('Back', '뒤로');
  String dailyCount(int n) =>
      _t("Today's common draw · $n exercises", '모두의 오늘 세트 · 운동 $n개');
  String allRandomCount(int n) =>
      _t('All random · $n exercises', '전체 랜덤 · 운동 $n개');
  String partsCount(Iterable<BodyPart> parts, int n) => _t(
    '${parts.map(part).join(', ')} · $n exercises',
    '${parts.map(part).join(', ')} · 운동 $n개',
  );
  String get spinning => _t('Spinning…', '뽑는 중…');
  String aboutMinutes(int n) => _t('~$n min', '약 $n분');
  String get noMatchResult => _t(
    'No exercises match these settings. Try other parts or equipment.',
    '이 조건에 맞는 운동이 없어요. 다른 부위나 장비로 바꿔 보세요.',
  );
  String onlyFit(int n) =>
      _t('Only $n exercises fit your settings.', '조건에 맞는 운동이 $n개뿐이에요.');
  String restingNote(List<BodyPart> parts) {
    final names = parts.map(part).join(ko ? ', ' : ' and ');
    if (ko) return '$names 운동을 최근에 해서 오늘은 덜 나와요.';
    return parts.length > 1
        ? '$names were trained recently, so they come up less today.'
        : '$names was trained recently, so it comes up less today.';
  }

  String respinLeft(int n) => _t('Respin · $n left', '다시 뽑기 ($n)');
  String get startWorkout => _t('Start workout', '운동 시작');
  String get lockHint => _t(
    'Lock the ones you like. Respin changes the rest.',
    '마음에 드는 운동은 잠가 두세요. 나머지만 다시 뽑아요.',
  );
  String get lock => _t('Lock', '잠그기');
  String get unlock => _t('Unlock', '잠금 풀기');

  // ---- workout ----
  String get exitWorkout => _t('Exit workout', '운동 종료');
  String get howTo => _t('How to do it', '운동 방법');
  String get swap => _t('Swap', '교체');
  String workoutInfo(Exercise e) => _t(
    '${part(e.part)} · ${e.sets} sets · ${e.reps}',
    '${part(e.part)} · ${e.sets}세트 · ${reps(e.reps)}',
  );
  String get colSet => _t('SET', '세트');
  String get colLast => _t('LAST TIME', '지난 기록');
  String get colReps => _t('REPS', '횟수');
  String get colSec => _t('SEC', '초');
  String get rest => _t('Rest', '휴식');
  String get ready => _t('Ready', '준비');
  String get finish => _t('Finish', '운동 완료');
  String get nextExercise => _t('Next exercise', '다음 운동');
  String get leaveTitle => _t('Leave this workout?', '운동을 끝낼까요?');
  String get leaveBody => _t('Finished sets will be saved.', '완료한 세트는 저장돼요.');
  String get keepGoing => _t('Keep going', '계속하기');
  String get saveExit => _t('Save and exit', '저장하고 나가기');
  String get nothingSaved =>
      _t('No sets finished, so nothing was saved.', '완료한 세트가 없어서 저장하지 않았어요.');
  String setDone(int n) => _t('Set $n done', '$n세트 완료');
  String setUndo(int n) =>
      _t('Undo set $n to edit it', '$n세트 체크 취소하고 수정');
  String get setReopened => _t(
    'Fix the numbers, then check it again.',
    '값을 고친 뒤 다시 체크하세요.',
  );
  String get todayLabel => _t('Today', '오늘');
  String get workoutDate => _t('Workout date', '운동한 날짜');
  String get pastWorkoutNote => _t(
    'Logging a past day · time is estimated from your sets',
    '지난 날짜 기록 · 운동 시간은 세트 수로 계산해요',
  );
  String setWeight(int n) => _t('Set $n weight', '$n세트 무게');
  String setReps(int n) => _t('Set $n reps', '$n세트 횟수');
  String setSeconds(int n) => _t('Set $n seconds', '$n세트 시간(초)');

  // ---- done ----
  String get workoutComplete => _t('WORKOUT COMPLETE', '운동 완료');
  String get doneTitle => _t("Today's set, done.", '오늘 운동 끝!');
  String get time => _t('Time', '시간');
  String get sets => _t('Sets', '세트');
  String volume(String unit) => _t('Volume $unit', '볼륨 $unit');
  String get exercisesStat => _t('Exercises', '운동');
  String get newBest => _t('New best', '최고 기록');
  String get share => _t('Share', '공유');
  String get shareSoon =>
      _t('Share card comes in the next build.', '공유 카드는 다음 버전에 들어가요.');
  String get done => _t('Done', '완료');

  // ---- history ----
  String get history => _t('History', '기록');
  String workoutsThisYear(int n) => _t('$n workouts this year', '올해 운동 $n회');
  String get prevMonth => _t('Previous month', '이전 달');
  String get nextMonth => _t('Next month', '다음 달');
  String get thisMonth => _t('This month', '이번 달');
  String get noWorkoutsYet => _t(
    'No workouts yet. Tap the spin button below to draw your first one.',
    '아직 운동 기록이 없어요. 아래 뽑기 버튼으로 첫 운동을 뽑아 보세요.',
  );
  String get noWorkoutsMonth =>
      _t('No workouts in this month.', '이 달에는 운동 기록이 없어요.');
  String sessionSub(int count, int minutes) =>
      _t('$count exercises · $minutes min', '운동 $count개 · $minutes분');
  String minutes(int n) => _t('$n min', '$n분');
  String setsCount(int n) => _t('$n sets', '$n세트');
  String get best => _t('BEST', '최고');
  String weightsIn(String unit) => _t(
    'Weights in $unit · tap an exercise for its records',
    '무게 단위 $unit · 운동을 누르면 기록을 볼 수 있어요',
  );

  // ---- collection ----
  String get collection => _t('Collection', '도감');
  String get all => _t('All', '전체');

  // ---- me ----
  String get me => _t('Me', '내 정보');
  String get dayStreak => _t('Day streak', '연속 운동일');
  String get workouts => _t('Workouts', '운동 횟수');
  String get cards => _t('Cards', '카드');
  String get plusTitle => _t('TodaySet Plus', 'TodaySet 플러스');
  String get plusSub =>
      _t('Unlimited respins, no ads', '다시 뽑기 무제한, 광고 제거');
  String get plusActiveTitle => _t('Plus is on', '플러스 이용 중');
  String plusActiveUntil(DateTime d) => _t(
    'Renews or ends ${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}',
    '${d.year}.${d.month.toString().padLeft(2, '0')}.${d.day.toString().padLeft(2, '0')} 갱신 또는 종료',
  );
  String get training => _t('TRAINING', '운동 설정');
  String get equipmentLabel => _t('Equipment', '장비');
  String get levelLabel => _t('Level', '운동 수준');
  String get units => _t('Units', '단위');
  String get hiddenExercises => _t('Hidden exercises', '숨긴 운동');
  String get app => _t('APP', '앱');
  String get language => _t('Language', '언어');
  String languageName(AppLanguageChoice c) => switch (c) {
    AppLanguageChoice.system => _t('System', '기기 설정'),
    AppLanguageChoice.en => 'English',
    AppLanguageChoice.ko => '한국어',
  };
  String get legal => _t('Terms and privacy', '약관·개인정보');
  String get legalSoon => _t('Links are added before launch.', '출시 전에 추가될 예정이에요.');
  String get unitKg => _t('Kilograms (kg)', '킬로그램 (kg)');
  String get unitLb => _t('Pounds (lb)', '파운드 (lb)');
  String get hiddenBody =>
      _t('These never come up in draws.', '이 운동들은 뽑기에 나오지 않아요.');
  String get hiddenEmpty => _t(
    'Nothing hidden. Use "Don\'t show again" on any exercise.',
    '숨긴 운동이 없어요. 운동 상세에서 "뽑기에서 빼기"를 누르면 여기에 모여요.',
  );
  String get showAgain => _t('Show again', '다시 나오게');

  // ---- plus ----
  String get plusHeadline => _t('Spin as much as you like.', '마음껏 뽑으세요.');
  String get benefitRespins => _t('Unlimited respins', '다시 뽑기 무제한');
  String get benefitNoAds => _t('No ads', '광고 없음');
  String get yearly => _t('Yearly', '연간');
  String get monthly => _t('Monthly', '월간');
  String perYear(String price) => _t('$price / year', '연 $price');
  String perMonth(String price) => _t('$price / month', '월 $price');
  String savePercent(int pct) => _t('SAVE $pct%', '$pct% 할인');
  String get priceUnavailable =>
      _t('Price unavailable', '가격을 불러오지 못했어요');
  String get subscribe => _t('Subscribe', '구독하기');
  String get manageSubscription => _t('Manage subscription', '구독 관리');
  String get storeUnavailable => _t(
    "Google Play isn't available right now. Check your connection and Play Store sign-in.",
    'Google Play에 연결할 수 없어요. 인터넷과 Play 스토어 로그인을 확인해 주세요.',
  );
  String get plusPurchased => _t('Welcome to Plus!', '플러스가 시작됐어요!');
  String get plusRestored => _t('Plus restored', '플러스를 복원했어요');
  String get plusNothingToRestore =>
      _t('No subscription to restore', '복원할 구독이 없어요');
  String get plusPending => _t(
    'Payment pending. Plus starts once it goes through.',
    '결제 대기 중이에요. 결제가 완료되면 플러스가 시작돼요.',
  );
  String get plusOtherAccount => _t(
    'This subscription belongs to another TodaySet account. Sign in with that account.',
    '이 구독은 다른 TodaySet 계정에 연결돼 있어요. 그 계정으로 로그인해 주세요.',
  );
  String get plusFailed => _t(
    "Couldn't finish. You weren't charged twice; we'll check again on the next start.",
    '완료하지 못했어요. 중복 결제는 없고, 다음에 앱을 열 때 다시 확인해요.',
  );
  String get respinUnlimited => _t('Respin', '다시 뽑기');
  String get notConnected => _t('Not connected yet.', '아직 연결되지 않았어요.');
  String get restore => _t('Restore purchase', '구매 복원');
  String get terms => _t('Terms', '약관');
  String get privacy => _t('Privacy', '개인정보');
  String get renews => _t(
    'Paid through Google Play. Renews automatically at the price shown until you cancel; '
        'cancel anytime in Google Play › Payments & subscriptions, at least a day before the renewal date.',
    'Google Play로 결제돼요. 해지하기 전까지 표시된 가격으로 자동 갱신되며, '
        'Google Play › 결제 및 구독에서 언제든 해지할 수 있어요(갱신일 하루 전까지).',
  );
  String get close => _t('Close', '닫기');

  // ---- intro ----
  String get introTagline => _t("Spin today's workout.", '오늘 할 운동, 뽑아서 정해요.');

  // ---- health notice ----
  String get healthNotice => _t('Health notice', '건강 안내');
  String get healthTitle => _t('Before you start', '시작하기 전에');
  String get healthIntro => _t(
    'TodaySet picks exercises at random within your settings. It is not medical advice, and it does not know your health.',
    'TodaySet은 설정한 조건 안에서 운동을 무작위로 골라 줄 뿐이에요. 의학적 조언이 아니고, 사용자의 건강 상태를 알지 못해요.',
  );
  String get healthDoctor => _t(
    "Talk to a doctor first if you have a heart condition, high blood pressure or an injury, are pregnant, or haven't exercised in a long time.",
    '심장 질환, 고혈압, 부상이 있거나 임신 중이거나 오랫동안 운동을 쉬었다면 먼저 의사와 상의하세요.',
  );
  String get healthSkip => _t(
    "Skip any exercise that doesn't suit you. You can swap it, or hide it from draws.",
    '몸에 맞지 않는 운동은 하지 마세요. 교체하거나 뽑기에서 뺄 수 있어요.',
  );
  String get healthForm => _t(
    "Use a weight you can control with good form. If you're unsure how to do a movement, ask a qualified trainer.",
    '바른 자세로 다룰 수 있는 무게만 쓰세요. 동작이 확실하지 않으면 전문 트레이너에게 물어보세요.',
  );
  String get healthStop => _t(
    "Stop right away if you feel pain, dizziness, chest pain or unusual shortness of breath. Get medical help if it doesn't pass.",
    '통증, 어지러움, 가슴 통증이나 평소와 다른 숨 가쁨이 느껴지면 바로 멈추세요. 나아지지 않으면 의료진의 도움을 받으세요.',
  );
  String get healthAgree => _t('I understand, continue', '이해했어요, 계속하기');
  String get healthFoot =>
      _t('You can read this again anytime in Me.', '내 정보에서 언제든 다시 볼 수 있어요.');

  // ---- logging your own workout ----
  String get logWorkout => _t('Log a workout', '직접 기록하기');
  String get pickExercises => _t('Pick exercises', '운동 고르기');
  String get changeExercise => _t('Change exercise', '운동 바꾸기');
  String get addExercise => _t('Add exercise', '운동 추가');
  String get searchExercises => _t('Search exercises', '운동 이름 검색');
  String get clearSearch => _t('Clear', '지우기');
  String get allParts => _t('All', '전체');
  String get recent => _t('Recent', '최근에 한 운동');
  String get allExercises => _t('All exercises', '전체 운동');
  String get noExerciseMatch => _t('No exercises match.', '맞는 운동이 없어요.');
  String get alreadyInWorkout => _t('Already in this workout', '이미 이번 운동에 있어요');
  String get pickAtLeastOne => _t('Pick at least one', '운동을 골라 주세요');
  String startCount(int n) => _t('Start with $n', '$n개로 시작');
  String addCount(int n) => _t('Add $n', '$n개 추가');
  String get addSet => _t('Add set', '세트 추가');
  String get removeSet => _t('Remove set', '세트 삭제');
  String get change => _t('Change', '바꾸기');
  String source(WorkoutSource x) => switch (x) {
    WorkoutSource.drawn => _t('Spun', '뽑기'),
    WorkoutSource.daily => _t('Daily set', '모두의 세트'),
    WorkoutSource.manual => _t('Logged', '직접 기록'),
  };

  // ---- sheets ----
  String get compound => _t('Compound', '다관절 운동');
  String get lowerBack => _t('Lower-back load', '허리 부담');
  String get notInDraws => _t(
    'Not in draws: stretching, cardio and skill moves are for logging your own workout.',
    '스트레칭·유산소·고난도 기술 동작은 뽑기에 나오지 않아요. 직접 기록할 때 쓸 수 있어요.',
  );
  String get formTips => _t('Form tips', '자세 팁');
  String get dataCredit => _t('Exercise data by RepDB (repdb.co)', '운동 데이터: RepDB (repdb.co)');
  String get credits => _t('Exercise data', '운동 데이터');
  String get creditsValue => 'RepDB';
  String get videoCredits => _t('Exercise videos', '운동 영상');
  String get videoCreditsValue => 'Gym visual';
  String get linkFailed => _t("Couldn't open the link.", '링크를 열 수 없어요.');
  String get stepsSoon => _t(
    'No how-to steps for this exercise yet.',
    '이 운동은 아직 방법 설명이 없어요.',
  );
  String get bestRecord => _t('Best', '최고 기록');
  String get lastTime => _t('Last time', '지난 기록');
  String lastTimeOn(DateTime d) =>
      _t('Last time · ${dayMonth(d)}', '지난 기록 · ${dayMonth(d)}');
  String get dontShow => _t("Don't show again", '뽑기에서 빼기');
  String hiddenToast(String name) =>
      _t("$name won't come up in draws.", '$name${_topic(name)} 이제 뽑기에 나오지 않아요.');
  String shownToast(String name) =>
      _t('$name can come up again.', '$name${_subject(name)} 다시 뽑기에 나와요.');
  String limitTitle(int n) =>
      _t("That's $n respins for today", '오늘 다시 뽑기 $n번을 다 썼어요');
  String get limitBody => _t(
    'Watch a short ad for one more, or go unlimited with Plus.',
    '짧은 광고를 보면 1번 더, 플러스면 무제한이에요.',
  );
  String get watchAd => _t('Watch ad · +1 respin', '광고 보고 1번 더');
  String get adLoading => _t('Loading ad…', '광고 불러오는 중…');
  String get adSkipped => _t(
    'Watch to the end to get one more respin.',
    '광고를 끝까지 보면 1번 더 받을 수 있어요.',
  );
  String get adUnavailable => _t(
    "Couldn't load an ad. Try again in a moment.",
    '광고를 불러오지 못했어요. 잠시 후 다시 시도해 주세요.',
  );
  String get adPrivacyOptions => _t('Ad privacy choices', '광고 개인정보 설정');
  String get seePlus => _t('See Plus', '플러스 보기');
  String get keepSet => _t('Keep this set', '이 세트로 할게요');
  String get swapTitle => _t('Machine taken? Swap it.', '기구가 사용 중인가요? 바꿔 드릴게요.');
  String swapBody(String name) => _t(
    "Instead of $name. Same body part, same safety rules. Doesn't use a respin.",
    '$name 대신 할 운동이에요. 같은 부위·같은 안전 기준으로 고르고, 다시 뽑기 횟수는 줄지 않아요.',
  );
  String noSwap(BodyPart p) => _t(
    'No other ${part(p).toLowerCase()} exercise fits right now.',
    '지금 조건에 맞는 다른 ${part(p)} 운동이 없어요.',
  );
  String get showOthers => _t('Show others', '다른 운동 보기');
  String swapTo(String name) => _t('Swap to $name', '$name${_toward(name)} 교체');
}
