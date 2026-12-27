/// Every user-facing string of the app, in one place. English only.
abstract final class Strings {
  static const String appName = 'My Bodybuilding Program';

  static const String startupError = "The app couldn't open its database.";

  // Tabs
  static const String tabToday = 'Today';
  static const String tabProgram = 'Program';
  static const String tabProgress = 'Progress';
  static const String tabProfile = 'Profile';

  // Today
  static const String todayWelcomeTitle = 'Welcome!';
  static const String todayWelcomeBody =
      'Your program is a loop of sessions. '
      "Create the first one and this screen will always tell you what's next.";
  static const String todayCreateFirstSession = 'Create your first session';
  static const String todayComingTitle = 'Your program is ready';
  static const String todayComingBody =
      'Starting a workout from here arrives with the next update.';

  // Progress
  static const String progressEmptyTitle = 'Nothing to show yet';
  static const String progressEmptyBody =
      'Your calendar, charts and bests appear here after your first '
      'workout.';
  static const String calendarTab = 'Calendar';
  static const String exercisesTab = 'Exercises';
  static const String historyTab = 'History';
  static const String previousMonth = 'Previous month';
  static const String nextMonth = 'Next month';
  static const String weekReached = 'Weekly target reached';
  static const String weekMissed = 'Weekly target missed';
  static const String weekCurrent = 'This week';
  static String streakLong(int n) =>
      n == 1 ? '1 week streak' : '$n week streak';
  static String bestStreak(int n) => n == 1 ? 'Best: 1 week' : 'Best: $n weeks';
  static String workoutsIn(String month) => 'Workouts in $month';
  static String timeIn(String month) => 'Time in $month';
  static const String hoursUnit = 'h';
  static const String minutesUnit = 'm';
  static const String searchDone = "Search exercises you've done";
  static const String sortedByLastDone = 'Sorted by last done';
  static String bestValue(String value) => 'best $value';
  static String monthTotals(int workouts, String time) =>
      '${workouts == 1 ? '1 workout' : '$workouts workouts'} · $time';
  static String workoutsOnDay(String day) => 'Workouts on $day';
  static const String noDoneExercises = 'No exercise done yet';
  static String noDoneMatch(String query) => 'Nothing done matches "$query"';
  static const String exerciseInfo = 'Exercise details';
  static String heaviestIn(String unit) => 'Heaviest · $unit';
  static const String mostRepsTitle = 'Most reps';
  static const String longestHoldTitle = 'Longest hold';
  static String allSets(int workouts) =>
      'All sets · ${workouts == 1 ? '1 workout' : '$workouts workouts'}';
  static const String noSetsInRange = 'No sets in this period';
  static const String repsSeries = 'reps';
  static const String timeSeries = 'time';
  static String progressLink(String best, int workouts) =>
      '$best · ${workouts == 1 ? '1 workout' : '$workouts workouts'}';
  static const String seeProgress = 'Progress';
  static const String notDoneYet = 'Not done yet';

  // Workout detail
  static const String deleteWorkout = 'Delete workout';
  static const String deleteWorkoutTitle = 'Delete this workout?';
  static const String deleteWorkoutBody =
      'Its sets are removed from your history, bests and charts.';
  static const String editNote = 'Edit note';
  static const String addNote = 'Add a note';
  static const String noteEmpty = 'No note';
  static const String removeFromWorkout = 'Remove from this workout';
  static String removeLoggedExerciseTitle(String name) =>
      'Remove $name from this workout?';
  static const String removeLoggedExerciseBody =
      'Its sets are removed from your history, bests and charts.';
  static const String workoutDeleted = 'Workout deleted';
  static const String workoutNotFound = 'This workout no longer exists.';

  // Profile
  static const String profileEmptyTitle = 'No stats yet';
  static const String profileEmptyBody =
      'Bodyweight and training stats appear here once you start logging.';
  static String bodyweightWhen(String when) => 'Bodyweight · $when';
  static const String bodyweightTitle = 'Bodyweight';
  static const String noWeighIn = 'No weigh-in yet';
  static const String logWeight = 'Log weight';
  static const String editWeight = 'Edit weigh-in';
  static const String weightKg = 'Weight (kg)';
  static const String weightInvalid = 'Enter a weight between 20 and 400 kg.';
  static const String noteOptional = 'Note (optional)';
  static String vsLastWeek(String change) => '$change kg vs last week';
  static String inDays(String change, int days) => '$change kg in $days days';
  static const String deleteWeighInTitle = 'Delete this weigh-in?';
  static const String noWeighInsBody =
      'Log your weight to follow its trend over time.';
  static const String workoutsTile = 'Workouts';
  static const String timeTrained = 'Time trained';
  static const String setsTile = 'Sets';
  static const String streakBest = 'Streak · best';
  static const String weeksUnit = 'wk';
  static String workoutsMonth(String month) => 'Workouts · $month';
  static String timeMonth(String month) => 'Time · $month';
  static String vsMonth(String diff, String month, String value) =>
      '$diff vs $month ($value)';
  static const String latestPrs = 'Latest PRs';
  static const String heaviest = 'heaviest';
  static String todayAt(String time) => 'Today $time';
  static const String noPrsYet =
      'Your personal records appear here. Add one from an exercise.';

  // Common
  static const String cancel = 'Cancel';
  static const String save = 'Save';
  static const String delete = 'Delete';
  static const String archive = 'Archive';
  static const String restore = 'Restore';
  static const String add = 'Add';
  static const String undo = 'Undo';
  static const String done = 'Done';
  static const String ok = 'OK';
  static const String back = 'Back';
  static const String close = 'Close';
  static const String edit = 'Edit';
  static const String more = 'More';
  static const String reps = 'Reps';
  static const String time = 'Time';
  static const String load = 'Load';
  static const String unit = 'Unit';
  static const String max = 'max';
  static const String bodyweight = 'Body';

  static String exerciseCount(int n) => n == 1 ? '1 exercise' : '$n exercises';
  static String setCount(int n) => n == 1 ? '1 set' : '$n sets';
  static String approxMinutes(int minutes) => '~$minutes min';
  static String rest(String clock) => 'rest $clock';
  static String restChip(String clock) => 'Rest $clock';

  // Program tab
  static const String programExercises = 'Exercises';
  static String programCatalogueCount(int n) => '$n in the catalogue';
  static String programLoop(int n) => 'Sessions · loop of $n';
  static const String programDragToReorder = 'Drag to reorder';
  static String programLoopNote(String last, String first) =>
      'After $last, back to $first';
  static const String programAddSession = 'Add session';
  static const String programNext = 'Next';
  static const String programStartSession = 'Start this session';
  static const String programNoSessionsTitle = 'No sessions yet';
  static const String programNoSessionsBody =
      'Your program is a loop of sessions. Create the first one and Today '
      "will tell you what's next.";
  static const String newSessionTitle = 'New session';
  static const String sessionNameLabel = 'Session name';
  static const String create = 'Create';

  // Session editor
  static const String editSession = 'Edit session';
  static const String deleteSession = 'Delete session';
  static const String duplicateSession = 'Duplicate session';
  static String sessionCopyName(String name) => '$name (copy)';
  static const String sessionDuplicated = 'Session duplicated';
  static const String previewExercise = 'Preview exercise';
  static String deleteSessionTitle(String name) => 'Delete "$name"?';
  static const String deleteSessionBody =
      'The session leaves your program. Past workouts done from it stay in '
      'your history.';
  static const String addExercise = 'Add exercise';
  static const String addSet = 'Add set';
  static const String removeSet = 'Remove set';
  static const String removeExercise = 'Remove exercise';
  static const String expand = 'Show sets';
  static const String collapse = 'Hide sets';
  static const String reorder = 'Reorder';
  static const String sessionEmptyTitle = 'No exercises yet';
  static const String sessionEmptyBody =
      'Add the exercises of this session, then set their sets and rest.';
  static const String setNumber = '#';
  static const String restTime = 'Rest time';
  static const String restBetweenSets = 'Rest between sets';
  static const String targetReps = 'Target reps';
  static const String targetTime = 'Target time';
  static const String toMax = 'To the max';
  static const String toMaxHint = 'As many as possible, no fixed target';
  static const String loadDialogTitle = 'Load';
  static const String loadNoneHint =
      'Leave empty for bodyweight. A negative '
      'value means assisted.';
  static const String noLoad = 'No load';
  static const String seconds = 'seconds';
  static const String minutes = 'min';
  static const String manageUnits = 'Manage units';
  static String unitStep(String step) => 'step $step';

  // Catalogue
  static const String exercisesTitle = 'Exercises';
  static String searchExercises(int n) => 'Search $n exercises';
  static const String searchExercisesShort = 'Search exercises';
  static const String archived = 'Archived';
  static const String newExercise = 'New exercise';
  static const String newShort = 'New';
  static String noExerciseMatches(String query) =>
      'No exercise matches "$query"';
  static const String noExercises = 'No exercises here';
  static const String noArchivedExercises = 'No archived exercises';
  static const String noArchivedExercisesBody =
      'Exercises you archive are kept here, with their history.';
  static const String noExercisesBody =
      'Try another search or filter, or create your own exercise.';
  static String createNamed(String name) => 'Create "$name"';
  static const String otherMovement = 'Other';
  static const String filterEquipment = 'Equipment';
  static const String swapExercise = 'Swap exercise';
  static String swapReplacing(String name) =>
      'Replacing $name. Sets already logged stay on it.';

  // Exercise detail / edit
  static const String exerciseNotFound = 'This exercise no longer exists.';
  static const String myNotes = 'My notes / setup';
  static const String myNotesHint = 'e.g. seat 4, pin 7';
  static const String myNotesEmpty = 'Add your setup: seat, pin, grip…';
  static const String editNotes = 'Edit my notes';
  static const String editExercise = 'Edit exercise';
  static const String archivedBanner =
      'Archived: hidden from the list and pickers, kept in history.';
  static const String exerciseName = 'Name';
  static const String exerciseDescription = 'Description / form cues';
  static const String exerciseDescriptionHint =
      'Pulleys high, step forward, hug a tree…';
  static const String measure = 'Measure';
  static const String measureLocked =
      "Used in a session or in your history, so the measure can't change.";
  static const String musclesPickLabel =
      'Muscles · tap once = primary, twice = secondary';
  static const String movement = 'Movement';
  static const String noMovement = 'None';
  static const String newMovementEllipsis = 'New movement…';
  static const String equipmentPickLabel =
      'Equipment · the first one picked is the main one';
  static String alsoCalled(String names) => 'Also called: $names';
  static const String photos = 'Photos';
  static const String startPhoto = 'Start';
  static const String endPhoto = 'End (optional)';
  static const String addPhoto = 'Add photo';
  static const String exerciseImages = 'Exercise images';
  static const String imagesPaused = 'Paused. Tap to play.';
  static const String showImages = 'Show images';
  static const String hideImages = 'Hide images';
  static const String camera = 'Camera';
  static const String gallery = 'Gallery';
  static const String removePhoto = 'Remove photo';
  static const String noPhoto = 'No photo: the muscle placeholder is shown';
  static const String photoFailed = "The photo couldn't be loaded.";
  static const String nameRequired = 'Give the exercise a name.';
  static const String neverUsedCanDelete = 'Never used, so it can be deleted.';
  static const String hasHistoryCanArchive =
      'It has history, so it can only be archived.';
  static const String isArchivedCanRestore = 'Archived. Restore it to use it.';
  static String deleteExerciseTitle(String name) => 'Delete "$name"?';
  static const String deleteExerciseBody =
      'It was never done, so it can be deleted for good. It is also removed '
      'from the sessions that plan it.';
  static String archiveExerciseTitle(String name) => 'Archive "$name"?';
  static const String archiveExerciseBody =
      "It has history, so it can't be deleted. It will be hidden from the "
      'catalogue and pickers, and stay in your history and charts. You can '
      'restore it any time.';
  static const String discardChangesTitle = 'Discard changes?';
  static const String discardChangesBody = "Your edits won't be saved.";
  static const String discard = 'Discard';
  static const String keepEditing = 'Keep editing';

  // Settings
  static const String settings = 'Settings';
  static const String appearance = 'Appearance';
  static const String theme = 'Theme';
  static const String themeSystem = 'System';
  static const String themeLight = 'Light';
  static const String themeDark = 'Dark';
  static const String library = 'Library';
  static const String loadUnits = 'Load units';
  static const String muscles = 'Muscles';
  static const String musclesSubtitle = 'Used to tag and filter exercises';
  static String muscleCount(int n) => n == 1 ? '1 muscle' : '$n muscles';
  static const String equipment = 'Equipment';
  static const String equipmentSubtitle = 'Used to tag and filter exercises';
  static const String movements = 'Movements';
  static const String movementsSubtitle = 'Group exercises in the catalogue';
  static const String workoutSection = 'Workout';
  static const String defaultRest = 'Default rest';
  static const String timerSound = 'Timer sound';
  static const String timerVibration = 'Timer vibration';
  static const String keepScreenOn = 'Keep screen on';
  static const String duringWorkouts = 'During workouts';
  static const String streakSection = 'Streak';
  static const String weeklyTarget = 'Weekly target';
  static const String workoutsPerWeek = 'Workouts per week';

  // Reminders (Settings)
  static const String remindersSection = 'Reminders';
  static const String trainingReminder = 'Training reminder';
  static const String weighInReminder = 'Weigh-in reminder';
  static const String reminderOff = 'Off';
  static const String reminderTime = 'Time';
  static const String reminderDays = 'Days';
  static const String remindAfter = 'Remind me after';
  static const String remindAfterSubtitle = 'Days without a weigh-in';
  static const String remindAfterTitle = 'Days without a weigh-in';
  static const String everyDay = 'Every day';
  static String dayCount(int n) => n == 1 ? '1 day' : '$n days';
  static String weighInSummary(int days, String time) =>
      'After ${dayCount(days)} · $time';
  static const String notificationsOffTitle = 'Notifications are off';
  static const String notificationsOffBody =
      'Reminders need notifications. Allow them for My Bodybuilding Program '
      'in Android settings (Apps › My Bodybuilding Program › Notifications), '
      'then turn the reminder on again.';

  // Reminder notifications
  static String reminderTrainingTitle(String session) => 'Time for $session';
  static const String reminderTrainingBody =
      'Your next session is ready. Tap to open Today.';
  static const String reminderTrainTitle = 'Time to train';
  static const String reminderTrainBody =
      'Create your first session and start your program.';
  static const String reminderWeighInTitle = 'Time to weigh in';
  static String reminderWeighInBody(int days) => days == 1
      ? 'Your last weigh-in was yesterday.'
      : 'Your last weigh-in was $days days ago.';
  static const String reminderFirstWeighInBody =
      'Log your bodyweight to follow your trend.';

  static const String about = 'About';
  static const String version = 'Version';

  // Load units
  static const String unitsNeverConverted =
      'Loads are never converted between units.';
  static const String addUnit = 'Add unit';
  static const String newUnit = 'New unit';
  static const String editUnit = 'Edit unit';
  static const String unitName = 'Name';
  static const String unitNameHelper = 'Shown after the value, e.g. "5 level"';
  static const String unitStepLabel = 'Step';
  static const String unitDecimals = 'Decimals';
  static String unitPreview(String text) => 'Preview: $text';
  static String unitBuiltIn(String step, String decimals) =>
      'Built in · step $step · $decimals';
  static String unitSummary(String step, String decimals, String usage) =>
      'Step $step · $decimals · $usage';
  static String decimals(int n) => n == 1 ? '1 decimal' : '$n decimals';
  static String usedInExercises(int n) =>
      n == 0 ? 'not used yet' : 'used in ${exerciseCount(n)}';
  static const String unitInUse = 'This unit is in use; archive it instead.';

  // Muscles
  static const String addMuscle = 'Add muscle';
  static const String newMuscle = 'New muscle';
  static const String renameMuscle = 'Rename muscle';
  static const String muscleName = 'Name';
  static const String addEquipment = 'Add equipment';
  static const String newEquipment = 'New equipment';
  static const String renameEquipment = 'Rename equipment';
  static const String addMovement = 'Add movement';
  static const String newMovement = 'New movement';
  static const String renameMovement = 'Rename movement';
  static const String hidden = 'Hidden';
  static const String hide = 'Hide';
  static const String show = 'Show';
  static const String hiddenFromFilters = 'Hidden from filters and pickers';

  // Workout notifications
  static const String notifyRestOverTitle = 'Rest is over';
  static const String notifyHoldOverTitle = 'Time is up';
  static const String notifyPaused = 'Paused';
  static const String notifyInProgress = 'Workout in progress';
  static String notifyRest(String session) => '$session · rest';
  static String exerciseSetOf(String exercise, int n, int of) =>
      '$exercise · set $n of $of';

  // Relative days
  static const String today = 'today';
  static const String yesterday = 'yesterday';
  static String daysAgo(int n) => '$n days ago';

  // Today
  static const String workoutInProgress = 'Workout in progress';
  static String lastWorkoutWhen(String when) => 'Last workout $when';
  static const String noWorkoutYet = 'No workout yet';
  static String nextSessionOf(int place, int count) =>
      'Next session · $place of $count';
  static const String neverDone = 'never done';
  static const String start = 'Start';
  static const String otherSession = 'Other session';
  static const String freeWorkout = 'Free workout';
  static const String skip = 'Skip';
  static String skipped(String name) => '$name skipped';
  static String thisWeek(int done, int target) => 'This week · $done / $target';
  static String streakWeeks(int n) => n == 1 ? '1 week' : '$n weeks';
  static const String noStreak = 'No streak';
  static String inProgressFor(String clock) => 'In progress · $clock';
  static String exerciseProgress(int n, int of, int sets) =>
      'Exercise $n / $of · ${sets == 1 ? '1 set' : '$sets sets'} logged';
  static String upNextIn(String session) => 'Up next in $session';
  static String setOfWith(int n, int of, String target) =>
      'set $n of $of · $target';
  static const String allSetsDone = 'Everything is logged';
  static const String resume = 'Resume';
  static const String startAnotherSession = 'Start another session';
  static const String pointerFollows =
      'The program continues after the session you actually do.';
  static String sessionSummary(String duration, int sets, int bests) =>
      '$duration · ${setCount(sets)}'
      '${bests == 0 ? '' : ' · $bests ${bests == 1 ? 'best' : 'bests'}'}';
  static const String nothingLoggedDiscarded =
      'Nothing was logged, so the workout was discarded.';
  static const String sessionHasNoExercises =
      'This session has no exercises yet.';

  // Session preview
  static const String previewInfo = 'Changes here apply to this workout only.';
  static const String startWorkout = 'Start workout';
  static String lastTime(String sets) => 'Last: $sets';
  static const String editSets = 'Edit sets';
  static const String swap = 'Swap';
  static const String remove = 'Remove';
  static const String workoutAlreadyRunning =
      'A workout is already in progress.';

  // Player
  static String elapsedAndLeft(String elapsed, int minutesLeft) =>
      '$elapsed · ~$minutesLeft min left';
  static const String pause = 'Pause';
  static const String listView = 'Exercise list';
  static const String leaveWorkout = 'Leave workout';
  static String exerciseOf(int n, int of) => 'Exercise $n / $of';
  static const String formCues = 'Form cues';
  static const String note = 'Note';
  static const String setupNote = 'Setup note';
  static const String addSetupNote = 'Add setup note';
  static String useLoad(String load) => 'Use $load';
  static const String showExerciseDetails = 'Show exercise details';
  static const String changeUnit = 'Change unit';
  static String target(String value) => 'Target $value';
  static String lastShort(String value) => 'last $value';
  static const String noTarget = 'No target';
  static String lastLong(String value) => 'Last $value';
  static const String nextExercise = 'Next exercise';
  static const String lastExercise = 'Last exercise of the workout';
  static const String restLabel = 'Rest';
  static String ofTotal(String clock) => 'of $clock';
  static String setLogged(int n, String value) => 'Set $n · $value';
  static String loggedOn(String exercise) => '$exercise · logged';
  static String nextSetOf(int n, int of) => 'Next · set $n of $of';
  static const String nextUpExercise = 'Next · exercise';
  static String setRemoved(int n) => 'Set $n removed';
  static const String editSet = 'Edit set';
  static const String markNotDone = 'Mark as not done';
  static const String deleteSet = 'Delete set';
  static const String getReady = 'Get ready';
  static const String hold = 'Hold';
  static const String stop = 'Stop';
  static const String log = 'Log';
  static String targetAndLast(String target, String? last) =>
      last == null ? 'target $target' : 'target $target · last $last';
  static String bestTime(String? best) =>
      best == null ? 'as long as you can' : 'best $best';
  static const String timedHelp =
      'Stop early logs the time held. At 0:00 the set is logged and the '
      'rest starts.';
  static const String timedMaxHelp = 'Stop logs the time held.';
  static String setN(int n) => 'Set $n';
  static const String allDoneTitle = 'All sets are logged';
  static const String allDoneBody = 'Finish the workout, or add something.';
  static const String finishWorkout = 'Finish workout';
  static const String noExercisesInWorkout = 'No exercises yet';
  static const String noExercisesInWorkoutBody =
      'Add the exercises you want to do in this workout.';
  static const String paused = 'Paused';
  static const String pausedExplanation =
      'Workout clock and rest timer are frozen.';
  static String nextIs(String what) => '$what next';
  static const String finish = 'Finish';
  static const String discardWorkoutTitle = 'Discard this workout?';
  static const String discardWorkoutBody =
      'Its logged sets are deleted. The program does not move on.';
  static const String restRunning = 'Rest running';
  static const String tapToGo = 'Go to the next exercise';
  static const String everythingLogged = 'Everything is logged';

  // Training bests (computed from the logged sets)
  static const String newBest = 'New best';
  static const String nice = 'Nice!';
  static const String heaviestLoad = 'heaviest load';
  static const String mostReps = 'most reps';
  static const String longestHold = 'longest hold';
  static String previousBest(String value) => 'Previous best: $value';
  static String wasBest(String value) => 'was $value';
  static String repsCount(int n) => n == 1 ? '1 rep' : '$n reps';
  static const String best = 'Best';
  static const String bests = 'Bests';

  // Personal records (PRs): logged by hand, apart from training
  static const String pr = 'PR';
  static const String personalRecord = 'Personal record';
  static const String personalRecords = 'Personal records';
  static const String bestPr = 'Best PR';
  static const String addPr = 'Add PR';
  static const String editPr = 'Edit PR';
  static const String deletePr = 'Delete PR';
  static const String deletePrTitle = 'Delete this PR?';
  static const String deletePrBody =
      'It leaves your personal records. Your training history is not '
      'affected.';
  static const String prSaved = 'PR saved';
  static const String prDeleted = 'PR deleted';
  static const String noPrYet = 'No PR yet';
  static const String noPrBody =
      'A PR is an attempt you make on purpose, when you want. It stays '
      'apart from your training sets and their bests.';
  static String prHistory(int n) => 'History · $n';
  static const String prDate = 'Date';
  static const String prLoadOptional = 'Load (optional)';
  static const String prReps = 'Reps';
  static const String prTime = 'Time';
  static const String prTimeHelper = 'Minutes:seconds, or seconds';
  static const String prRepsOrLoadHelper = 'A load, reps, or both.';
  static const String prRepsOrLoadNeeded = 'Enter a load, reps or both.';
  static const String prRepsInvalid = 'Enter a whole number of reps.';
  static const String prLoadInvalid = 'Enter a number.';
  static const String prTimeNeeded = 'Enter the time held.';
  static const String prTimeInvalid = 'Enter a time such as 1:20.';
  static const String prOtherUnits = 'In other units';

  // List view
  static String exercisesOf(String session) => '$session · exercises';
  static String doneOf(String elapsed, int done, int of) =>
      '$elapsed · $done / $of done';
  static String setsDone(int done, int of) => '$done / $of sets';
  static const String skippedLabel = 'Skipped';
  static const String goToExercise = 'Go to exercise';
  static const String unskip = 'Do it after all';
  static String removeExerciseTitle(String name) => 'Remove $name?';
  static const String removeExerciseBody =
      'Its logged sets are removed from this workout too.';

  // Leave / resume / update
  static const String leaveTitle = 'Leave workout?';
  static const String elapsed = 'elapsed';
  static const String setsLogged = 'sets logged';
  static const String exercisesLabel = 'exercises';
  static const String finishNow = 'Finish now';
  static const String keepGoing = 'Keep going';
  static const String discardWorkout = 'Discard workout';
  static const String resumeTitle = 'Resume workout?';
  static String resumeBody(String session, String when, int sets) =>
      '$session, started $when. ${setCount(sets)} saved.';
  static const String finishWithLogged = "Finish with what's logged";
  static const String updateProgramTitle = 'Update the program?';
  static String updateProgramBody(String session) =>
      'You changed $session during this workout:';
  static const String keepProgram = 'No, keep it';
  static const String update = 'Update';
  static String changeSwapped(String from, String to) => '$from → $to';
  static String changeAdded(String name) => 'Added $name';
  static String changeRemoved(String name) => 'Removed $name';
  static String changeSkipped(String name) =>
      'Skipped $name (kept in the program)';
  static String changeSets(String name, String from, String to) =>
      '$name: $from → $to';
  static const String changeReordered = 'Exercises in a new order';

  // Summary
  static const String workoutComplete = 'Workout complete';
  static const String duration = 'Duration';
  static const String sets = 'Sets';
  static const String exercisesTile = 'Exercises';
  static String newBests(int n) => 'New bests · $n';
  static const String workoutNote = 'Workout note';
  static const String workoutNoteHint = 'Felt strong, shoulder OK…';
  static const String nextSessionLabel = 'Next session:';
  static String freeWorkoutName(List<String> muscles) =>
      muscles.isEmpty ? freeWorkout : '$freeWorkout · ${muscles.join(', ')}';
  static const String workoutName = 'Workout name';
  static const String saveAsSession = 'Save as a new session';
  static const String savedAsSession = 'Saved as a new session';
  static String addedToProgram(String name) => '$name added to the program';
}
