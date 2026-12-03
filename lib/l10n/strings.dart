import 'package:flutter/widgets.dart';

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

  /// Rep targets are stored in English ("10 each leg", "30-60 sec").
  String reps(String r) {
    if (!ko) return r;
    return r
        .replaceAll(' each leg', ' (한쪽씩)')
        .replaceAll(' each side', ' (한쪽씩)')
        .replaceAll(' total', ' (총)')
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
  String get tabSpin => _t('Spin', '뽑기');
  String get tabHistory => _t('History', '기록');
  String get tabCollection => _t('Collection', '도감');
  String get tabMe => _t('Me', '내 정보');

  // ---- onboarding ----
  String get skip => _t('Skip', '건너뛰기');
  String stepOf(int n) => _t('Step $n of 3', '$n / 3단계');
  String get obEquipTitle => _t('Where do you train?', '어디서 운동하나요?');
  String get obEquipBody => _t(
    "We'll only draw exercises you can actually do. You can change this anytime.",
    '할 수 있는 운동만 뽑아드려요. 언제든 바꿀 수 있어요.',
  );
  String get obEquipHint =>
      _t('Next: your level, then kg or lb.', '다음: 운동 레벨, 그다음 kg·lb');
  String get obGym => _t('Gym', '헬스장');
  String get obGymSub => _t('Barbells, machines, cables', '바벨, 머신, 케이블');
  String get obHome => _t('Dumbbells at home', '집에서 덤벨로');
  String get obHomeSub => _t('Dumbbells and bodyweight', '덤벨과 맨몸 운동');
  String get obNone => _t('No equipment', '기구 없이');
  String get obNoneSub => _t('Bodyweight only, anywhere', '어디서든 맨몸으로');
  String get obLevelTitle => _t('How experienced are you?', '운동 경력이 어느 정도인가요?');
  String get obLevelBody => _t(
    'Beginners never get heavy or highly technical lifts.',
    '초급이면 무겁거나 어려운 운동은 나오지 않아요.',
  );
  String get obLevelHint => _t('Next: kg or lb.', '다음: kg·lb');
  String get obBeginnerSub =>
      _t('New to the gym or coming back', '처음이거나 오랜만에 다시 시작');
  String get obIntermediateSub =>
      _t('Comfortable with the main lifts', '기본 운동은 익숙해요');
  String get obAdvancedSub =>
      _t('Training seriously for years', '몇 년째 꾸준히 운동해요');
  String get obUnitTitle => _t('Kilograms or pounds?', 'kg와 lb 중 무엇을 쓰나요?');
  String get obUnitBody =>
      _t('Used for every weight you log.', '기록하는 모든 무게에 쓰여요.');
  String get obUnitHint =>
      _t('You can change all of this in Me.', '모두 내 정보에서 바꿀 수 있어요.');
  String get kilograms => _t('Kilograms', '킬로그램');
  String get pounds => _t('Pounds', '파운드');
  String get continueLabel => _t('Continue', '계속');
  String get startSpinning => _t('Start spinning', '시작하기');

  // ---- home ----
  String streakDays(int n) => _t('$n-day streak', '$n일 연속');
  String get startStreak => _t('Start a streak', '연속 기록 시작');
  String get homeTitle => _t("What's today's set?", '오늘은 뭐 할까요?');
  String get dailyEyebrow => _t("TODAY'S COMMON DRAW", '오늘의 공통 뽑기');
  String get dailyTitle =>
      _t('Same 4 exercises for everyone', '오늘은 모두 같은 운동 4개');
  String resetsIn(int h, int m) =>
      _t('Resets in ${h}h ${m}m', '$h시간 $m분 후 바뀌어요');
  String get bodyParts => _t('Body parts', '부위');
  String get allRandom => _t('All random', '전체 랜덤');
  String get exercisesLabel => _t('Exercises', '운동 개수');
  String get fewer => _t('Fewer', '줄이기');
  String get more => _t('More', '늘리기');
  String get spin => _t('Spin', '돌리기');
  String get noMatch =>
      _t('No exercises match these settings.', '이 조건에 맞는 운동이 없어요.');
  String onlyMatch(int n) =>
      _t('Only $n exercises match these settings.', '이 조건에 맞는 운동은 $n개뿐이에요.');

  // ---- result ----
  String get todaysSet => _t("Today's set", '오늘의 세트');
  String get back => _t('Back', '뒤로');
  String dailyCount(int n) =>
      _t("Today's common draw · $n exercises", '오늘의 공통 뽑기 · 운동 $n개');
  String allRandomCount(int n) =>
      _t('All random · $n exercises', '전체 랜덤 · 운동 $n개');
  String partsCount(Iterable<BodyPart> parts, int n) => _t(
    '${parts.map(part).join(', ')} · $n exercises',
    '${parts.map(part).join(', ')} · 운동 $n개',
  );
  String get spinning => _t('Spinning…', '돌리는 중…');
  String aboutMinutes(int n) => _t('~$n min', '약 $n분');
  String get noMatchResult => _t(
    'No exercises match these settings. Try other parts or equipment.',
    '이 조건에 맞는 운동이 없어요. 다른 부위나 장비로 바꿔보세요.',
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

  String respinLeft(int n) => _t('Respin · $n left', '다시 돌리기 · $n번');
  String get startWorkout => _t('Start workout', '운동 시작');
  String get lockHint => _t(
    'Lock the ones you like. Respin changes the rest.',
    '마음에 드는 운동은 잠그세요. 나머지만 다시 돌려요.',
  );
  String get lock => _t('Lock', '잠그기');
  String get unlock => _t('Unlock', '잠금 풀기');

  // ---- workout ----
  String get exitWorkout => _t('Exit workout', '운동 나가기');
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
  String get finish => _t('Finish', '완료');
  String get nextExercise => _t('Next exercise', '다음 운동');
  String get leaveTitle => _t('Leave this workout?', '운동을 그만할까요?');
  String get leaveBody => _t('Finished sets will be saved.', '끝낸 세트는 저장돼요.');
  String get keepGoing => _t('Keep going', '계속하기');
  String get saveExit => _t('Save and exit', '저장하고 나가기');
  String get nothingSaved =>
      _t('No sets finished, so nothing was saved.', '끝낸 세트가 없어서 저장하지 않았어요.');
  String setDone(int n) => _t('Set $n done', '$n세트 완료');
  String setWeight(int n) => _t('Set $n weight', '$n세트 무게');
  String setReps(int n) => _t('Set $n reps', '$n세트 횟수');
  String setSeconds(int n) => _t('Set $n seconds', '$n세트 시간(초)');

  // ---- done ----
  String get workoutComplete => _t('WORKOUT COMPLETE', '운동 완료');
  String get doneTitle => _t("Today's set, done.", '오늘의 세트, 끝!');
  String get time => _t('Time', '시간');
  String get sets => _t('Sets', '세트');
  String volume(String unit) => _t('Volume $unit', '볼륨 $unit');
  String get exercisesStat => _t('Exercises', '운동');
  String get newCard => _t('NEW CARD UNLOCKED', '새 카드 획득');
  String get collectionEyebrow => _t('COLLECTION', '도감');
  String get noNewCard => _t(
    'No new card this time. Spin something new tomorrow.',
    '이번엔 새 카드가 없어요. 내일은 새로운 운동을 돌려보세요.',
  );
  String collectionCount(int got, int total) =>
      _t('Collection $got / $total', '도감 $got / $total');
  String moreNew(int n) => _t(' · +$n more new', ' · 새 카드 $n장 더');
  String get newBest => _t('New best', '최고 기록');
  String get share => _t('Share', '공유');
  String get shareSoon =>
      _t('Share card comes in the next build.', '공유 카드는 다음 버전에 들어가요.');
  String get done => _t('Done', '완료');

  // ---- history ----
  String get history => _t('History', '기록');
  String workoutsThisYear(int n) => _t('$n workouts this year', '올해 $n번 운동');
  String get prevMonth => _t('Previous month', '이전 달');
  String get nextMonth => _t('Next month', '다음 달');
  String get thisMonth => _t('This month', '이번 달');
  String get noWorkoutsYet => _t(
    'No workouts yet. Go to Spin to draw your first one.',
    '아직 운동 기록이 없어요. 뽑기 탭에서 첫 운동을 돌려보세요.',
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
  String cardsOf(int total) => _t('/ $total cards', '/ $total장');
  String get all => _t('All', '전체');

  // ---- me ----
  String get me => _t('Me', '내 정보');
  String get dayStreak => _t('Day streak', '연속 일수');
  String get workouts => _t('Workouts', '운동 횟수');
  String get cards => _t('Cards', '카드');
  String get plusTitle => _t('TodaySet Plus', 'TodaySet 플러스');
  String get plusSub => _t(
    'Unlimited respins, no ads, progress charts',
    '무제한 다시 돌리기, 광고 제거, 성장 그래프',
  );
  String get training => _t('TRAINING', '운동 설정');
  String get equipmentLabel => _t('Equipment', '장비');
  String get levelLabel => _t('Level', '레벨');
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
  String get legalSoon => _t('Links are added before launch.', '출시 전에 연결돼요.');
  String get unitKg => _t('Kilograms (kg)', '킬로그램 (kg)');
  String get unitLb => _t('Pounds (lb)', '파운드 (lb)');
  String get hiddenBody =>
      _t('These never come up in draws.', '이 운동들은 뽑기에 나오지 않아요.');
  String get hiddenEmpty => _t(
    'Nothing hidden. Use "Don\'t show again" on any exercise.',
    '숨긴 운동이 없어요. 운동 상세에서 "다시 안 나오게"를 누르면 여기에 모여요.',
  );
  String get showAgain => _t('Show again', '다시 보이기');

  // ---- plus ----
  String get plusHeadline => _t('Spin as much as you like.', '마음껏 돌리세요.');
  String get benefitRespins => _t('Unlimited respins', '다시 돌리기 무제한');
  String get benefitNoAds => _t('No ads', '광고 없음');
  String get benefitOwnList =>
      _t('Spin from your own exercise list', '내 운동 목록으로 뽑기');
  String get benefitCharts =>
      _t('Progress charts for every exercise', '운동별 성장 그래프');
  String get yearly => _t('Yearly', '연간');
  String get monthly => _t('Monthly', '월간');
  String get yearlyDetail =>
      _t(r'$24.99 / year · $2.08 / month', r'연 $24.99 · 월 $2.08');
  String get monthlyDetail => _t(r'$3.99 / month', r'월 $3.99');
  String get save48 => _t('SAVE 48%', '48% 할인');
  String get purchasesSoon =>
      _t('Purchases are not connected yet.', '결제는 아직 연결되지 않았어요.');
  String get notConnected => _t('Not connected yet.', '아직 연결되지 않았어요.');
  String get restore => _t('Restore purchase', '구매 복원');
  String get terms => _t('Terms', '약관');
  String get privacy => _t('Privacy', '개인정보');
  String get renews => _t(
    'Renews automatically. Cancel anytime in your store settings.',
    '자동으로 갱신돼요. 스토어 설정에서 언제든 해지할 수 있어요.',
  );
  String get close => _t('Close', '닫기');

  // ---- intro ----
  String get introTagline => _t("Spin today's workout.", '오늘 할 운동, 돌려서 정해요.');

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
    '통증, 어지러움, 가슴 통증이나 평소와 다른 숨 가쁨이 느껴지면 바로 멈추세요. 나아지지 않으면 의료 도움을 받으세요.',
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
  String get recent => _t('Recent', '최근 한 운동');
  String get allExercises => _t('All exercises', '전체 운동');
  String get noExerciseMatch => _t('No exercises match.', '맞는 운동이 없어요.');
  String get alreadyInWorkout => _t('Already in this workout', '이미 이번 운동에 있어요');
  String get pickAtLeastOne => _t('Pick at least one', '운동을 골라 주세요');
  String startCount(int n) => _t('Start with $n', '$n개로 시작');
  String addCount(int n) => _t('Add $n', '$n개 추가');
  String get addSet => _t('Add set', '세트 추가');
  String get removeSet => _t('Remove set', '세트 빼기');
  String get change => _t('Change', '바꾸기');
  String source(WorkoutSource x) => switch (x) {
    WorkoutSource.drawn => _t('Spun', '뽑기'),
    WorkoutSource.daily => _t('Daily set', '오늘의 공통'),
    WorkoutSource.manual => _t('Logged', '직접 기록'),
  };

  // ---- sheets ----
  String get compound => _t('Compound', '복합 운동');
  String get lowerBack => _t('Lower-back load', '허리 부담');
  String get notInDraws => _t(
    'Not in draws yet: still being classified.',
    '아직 분류 중이라 뽑기에는 나오지 않아요.',
  );
  String get stepsSoon => _t(
    'How-to steps arrive with the full exercise catalog.',
    '운동 방법 설명은 전체 운동 카탈로그와 함께 들어가요.',
  );
  String get bestRecord => _t('Best', '최고 기록');
  String get lastTime => _t('Last time', '지난 기록');
  String lastTimeOn(DateTime d) =>
      _t('Last time · ${dayMonth(d)}', '지난 기록 · ${dayMonth(d)}');
  String get dontShow => _t("Don't show again", '다시 안 나오게');
  String hiddenToast(String name) =>
      _t("$name won't come up in draws.", '$name은(는) 이제 뽑기에 나오지 않아요.');
  String shownToast(String name) =>
      _t('$name can come up again.', '$name이(가) 다시 나올 수 있어요.');
  String limitTitle(int n) =>
      _t("That's $n respins for today", '오늘 다시 돌리기 $n번을 다 썼어요');
  String get limitBody => _t(
    'Watch a short ad for one more, or go unlimited with Plus.',
    '짧은 광고를 보면 1번 더, 플러스면 무제한이에요.',
  );
  String get watchAd => _t('Watch ad · +1 respin', '광고 보고 1번 더');
  String get seePlus => _t('See Plus', '플러스 보기');
  String get keepSet => _t('Keep this set', '이 세트로 할게요');
  String get swapTitle => _t('Machine taken? Swap it.', '기구를 쓰고 있나요? 바꿔요.');
  String swapBody(String name) => _t(
    "Instead of $name. Same body part, same safety rules. Doesn't use a respin.",
    '$name 대신 할 운동이에요. 같은 부위, 같은 안전 규칙이고 다시 돌리기 횟수는 쓰지 않아요.',
  );
  String noSwap(BodyPart p) => _t(
    'No other ${part(p).toLowerCase()} exercise fits right now.',
    '지금 조건에 맞는 다른 ${part(p)} 운동이 없어요.',
  );
  String get showOthers => _t('Show others', '다른 운동 보기');
  String swapTo(String name) => _t('Swap to $name', '$name(으)로 교체');
}
