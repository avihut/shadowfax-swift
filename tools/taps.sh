#!/bin/bash
# Presses Trail Log's controls in a simulator, as a finger does (mise.toml, `taps`), from the repo's folder:
#   taps.sh <simulator's name> [<part>, such as 1/4]
# A test that fails runs once more, alone, once the others are done, with Trail Log installed anew. Green then, the run
# is green and says so: `SECOND TRY:` in what it prints, and a warning on the run's page. Failed twice is failed, and a
# crash of Trail Log fails the run at once. A test runner that never began is started once more, once. The run fails
# whenever any of this can't be read.
set -euo pipefail

sim=$1 part=${2:-}
# Empty for all of the tests, else what tells xcodebuild which to run.
only=
if [ -n "$part" ]; then
    only=$(sh tools/taps-part.sh "$part")
fi
udid=$(sh tools/simulator.sh "$sim")
# The results and the pictures the tests attached stay in .build/taps/ until the next run.
out=.build/taps
rm -rf "$out"
mkdir -p "$out"
# A crash report written from now on is this run's.
began=.build/taps-began
: >"$began"
log=.build/xcodebuild-taps.log
attempt_log=.build/xcodebuild-taps-attempt.log
rm -f "$log"

green=     # set by the last line of all: a run that stops anywhere before it has failed
tries=0    # tests given a second try
restarts=0 # times the runner was started once more
status=0   # of the last xcodebuild

red() {
    echo "::error::taps: $1"
    exit 1
}

# A line of the run's, and the same words as a warning on its page.
warn() {
    echo "$1"
    echo "::warning::${1//'%'/%25}"
}

# The summary or the tests of the result named $2.
result() {
    xcrun xcresulttool get test-results "$1" --path "$out/$2.xcresult"
}

# How many tests the first result says ran. A skipped one did not, and a second try is no second test.
ran() {
    result summary result | jq -er '.passedTests + .failedTests + .expectedFailures'
}

# $1 is `test` or `test-without-building`, and the rest is added to it.
xcode() {
    local action=$1
    shift
    # No parallel testing: it would run the taps in clones of the simulator. A test that takes over 10 minutes is
    # stopped and has failed.
    NSUnbufferedIO=YES xcodebuild "$action" -project Samples/TrailLog/TrailLog.xcodeproj -scheme TrailLog \
        -destination "id=$udid" -parallel-testing-enabled NO -derivedDataPath .build/DerivedData \
        -test-timeouts-enabled YES -default-test-execution-time-allowance 600 \
        -maximum-test-execution-time-allowance 600 "$@" $SIM_BUILD
}

# The folder the pictures of the result named $1 go to: `pictures` for the first, `pictures-second` for the second try.
pictures() {
    if [ "$1" = result ]; then echo "$out/pictures"; else echo "$out/pictures-$1"; fi
}

# The pictures the tests attached are taken out of the result, once.
take_pictures() {
    local folder
    folder=$(pictures "$1")
    [ -d "$out/$1.xcresult" ] && [ ! -d "$folder" ] || return 0
    xcrun xcresulttool export attachments --path "$out/$1.xcresult" --output-path "$folder" >/dev/null
}

# One run of xcodebuild: the result's name, `test` or `test-without-building`, and which tests. `status` is how it ended.
attempt() {
    local name=$1 action=$2 ended
    shift 2
    rm -f "$attempt_log"
    set +e
    xcode "$action" -resultBundlePath "$out/$name.xcresult" "$@" |
        { tee -a "$log" "$attempt_log" || true; } | xcbeautify --quiet
    ended=("${PIPESTATUS[@]}")
    set -e
    status=${ended[0]}
    [ "${ended[2]}" -eq 0 ] || red "xcbeautify failed"
}

# A crash report of Trail Log's, and not of its test runner's or of Apple's own programs.
of_trail_log() {
    case ${1##*/} in TrailLog-*.ips) return 0 ;; esac
    grep -qE '"bundleID" *: *"com\.example\.traillog"' "$1"
}

# Adds to the list of reports those macOS wrote for a simulator's app. They are of any app on the Mac: only a new one
# that names this simulator is this run's.
macos_reports() {
    local folder
    for folder in "$HOME/Library/Logs/DiagnosticReports" \
        "$HOME/Library/Developer/CoreSimulator/Devices/$udid/data/Library/Logs/CrashReporter"; do
        [ ! -d "$folder" ] ||
            find "$folder" -type f -name '*.ips' -newer "$began" -exec grep -l "$udid" {} + >>.build/taps-reports ||
            true # grep finds nothing, most times
    done
}

# Fails the run if a report on the list is Trail Log's, and keeps that report with the results.
judge_reports() {
    local report
    while IFS= read -r report; do
        if of_trail_log "$report"; then
            mkdir -p "$out/crash-reports"
            cp "$report" "$out/crash-reports/"
            red "Trail Log crashed: ${report##*/}"
        fi
    done <.build/taps-reports
}

# Fails the run if Trail Log crashed. Its report is looked for in the result named $1, in its attachments, and where
# macOS writes them.
no_crash() {
    local folder
    [ -d "$out/$1.xcresult" ] || red "xcodebuild left no result, $1.xcresult"
    rm -rf .build/taps-diagnostics
    xcrun xcresulttool export diagnostics --path "$out/$1.xcresult" --output-path .build/taps-diagnostics >/dev/null ||
        red "the diagnostics of $1.xcresult can't be read, so a crash of Trail Log can't be ruled out"
    take_pictures "$1" ||
        red "the attachments of $1.xcresult can't be read, so a crash of Trail Log can't be ruled out"
    folder=$(pictures "$1")
    mkdir -p "$folder"
    find .build/taps-diagnostics "$folder" -type f -name '*.ips' >.build/taps-reports ||
        red "the result's files can't be searched for a crash of Trail Log"
    macos_reports
    judge_reports
}

# The runner ended before any test began: the one failure that is not a test's and may be tried again.
never_began() {
    # A log that is lost or empty says nothing about whether a test started.
    [ "$status" -ne 0 ] && [ -s "$attempt_log" ] && ! grep -aq "Test Case '-\[.*\]' started" "$attempt_log" &&
        result summary "$1" 2>/dev/null |
        jq -e '(.testFailures | length) > 0 and
            all(.testFailures[]; .failureText | contains("crashed while preparing to run tests"))' >/dev/null
}

# `attempt`, with the one more start of a runner that never began, and then the look for a crash.
run_tests() {
    local why
    attempt "$@"
    # shortcut: only the words seen so far. A runner that never began and says it another way leaves the run red.
    if [ "$restarts" -eq 0 ] && never_began "$1"; then
        no_crash "$1"
        restarts=1
        why=$(result summary "$1" | jq -r '.testFailures[0].failureText | gsub("[\r\n]+"; " ")')
        warn "SECOND START: the test runner never began: $why"
        mv "$out/$1.xcresult" "$out/$1-never-began.xcresult"
        [ ! -d "$(pictures "$1")" ] || mv "$(pictures "$1")" "$(pictures "$1-never-began")"
        attempt "$@"
    fi
    no_crash "$1"
}

# The failed tests run once more, alone. Returns only if every one of them passes then.
second_try() {
    local summary tests failed listed test message filters passed
    # 65 is xcodebuild's code for tests that failed.
    [ "$status" -eq 65 ] || red "xcodebuild ended with $status, not as for a failed test"
    summary=$(result summary result) || red "the result can't be read"
    tests=$(result tests result) || red "the result's tests can't be read"
    failed=$(jq -r '.. | objects | select(.nodeType? == "Test Case" and .result == "Failed") | .nodeIdentifier' \
        <<<"$tests" | sort) || red "the result's tests can't be read"
    # Every failure is one of a test's, every failed test has one, and the counts agree. A runner that broke off, or
    # anything else beside the tests, is no test's.
    jq -e --arg failed "$failed" '($failed | split("\n") | map(select(. != ""))) as $failed
        | [.testFailures[].testIdentifierString] as $named
        | ($failed | length) > 0 and .failedTests == ($failed | length)
        and all($named[]; . as $test | $failed | index($test))
        and all($failed[]; . as $test | $named | index($test))
        and all($failed[]; test("^[A-Za-z0-9_]+/test[A-Za-z0-9_]*\\(\\)$"))' <<<"$summary" >/dev/null ||
        red "a failure is not a test's, or the counts don't add up: no second try"
    jq -e 'all(.testFailures[]; .failureText | test("crash|is not running|lost connection to the app"; "i") | not)' <<<"$summary" >/dev/null ||
        red "a failure's words speak of a crash, or of an app that is gone: no second try"
    # A run that broke off would leave tests that never ran, and a second try of the failed ones would not miss them.
    xcode test-without-building -enumerate-tests -test-enumeration-style flat -test-enumeration-format json \
        -test-enumeration-output-path "$out/listed.json" $only >/dev/null ||
        red "the tests can't be listed, so it can't be told whether all ran"
    listed=$(jq -e '[.values[].enabledTests[]] | length' "$out/listed.json") || red "the list of tests can't be read"
    jq -e --argjson listed "$listed" '.totalTestCount == $listed' <<<"$summary" >/dev/null ||
        red "$listed tests are listed and the result does not hold as many: no second try"

    filters=
    for test in $failed; do
        tries=$((tries + 1))
        message=$(jq -r --arg test "$test" \
            '[.testFailures[] | select(.testIdentifierString == $test)][0].failureText | gsub("[\r\n]+"; " ")' \
            <<<"$summary")
        warn "SECOND TRY: $test: $message"
        filters="$filters -only-testing:TrailLogTaps/${test%??}" # without the ()
    done
    # Started anew, as the first run was.
    xcrun simctl uninstall "$udid" com.example.traillog
    run_tests second test-without-building $filters

    summary=$(result summary second) || red "the second try's result can't be read"
    tests=$(result tests second) || red "the second try's tests can't be read"
    passed=$(jq -r '.. | objects | select(.nodeType? == "Test Case" and .result == "Passed") | .nodeIdentifier' \
        <<<"$tests" | sort) || red "the second try's tests can't be read"
    if [ "$status" -ne 0 ] || [ "$passed" != "$failed" ] ||
        ! jq -e --argjson tries "$tries" '.failedTests == 0 and .passedTests + .expectedFailures == $tries' \
            <<<"$summary" >/dev/null; then
        for test in $failed; do
            grep -qxF "$test" <<<"$passed" || echo "::error::taps: failed twice: $test"
        done
        red "the second try did not pass every test that failed"
    fi
}

# Prints a line for each attachment whose name begins with $1 and "-", after $2, and then their count, as $3.
said() {
    local all
    all=$(grep -ho "\"suggestedHumanReadableName\" *: *\"$1-[^\"_]*" "$out"/pictures*/manifest.json | sed "s/.*\"$1-//")
    [ -z "$all" ] || printf "$2: %s\n" $all
    echo "$3: $(grep -c . <<<"$all")"
}

after() {
    set +e
    local bundle
    for bundle in "$out"/*.xcresult; do
        take_pictures "$(basename "$bundle" .xcresult)"
    done
    if [ -d "$out/result.xcresult" ]; then
        echo "taps: ran $(ran) tests"
        # A switch that didn't take a tap is tapped once more (RowTaps, flip), and a menu read too late is opened anew
        # (ShortMenuTaps), and the run stays green. This says how often that happened, from the attachment each leaves,
        # so that a zero is said too.
        if compgen -G "$out/pictures*/manifest.json" >/dev/null; then
            said lost-tap "LOST TAP" "lost taps"
            said late LATE "late readings"
        else
            echo "lost taps and late readings: not counted, the run left no attachments"
        fi
    fi
    echo "second tries: $tries"
    echo "runner restarts: $restarts"
    kill "$recorder" 2>/dev/null && wait "$recorder" 2>/dev/null
    # Every task shares the simulator: leave it shut down.
    xcrun simctl shutdown "$udid" >/dev/null 2>&1
    # macOS's bash exits 0 when `set -u` stops a script that has an EXIT trap.
    [ -n "$green" ] || exit 1
}

# What the Mac does meanwhile is noted in .build/taps/, for the next false red. It reads a copy of what xcodebuild
# prints, which is not in that folder, and nothing it does changes how this script ends.
sh tools/taps-record.sh "$log" "$out" $$ >/dev/null &
recorder=$!
trap after EXIT
xcrun simctl bootstatus "$udid" -b >/dev/null
# A fresh simulator lays iOS's introduction to its keyboard over the screen the first time a test types. This says
# that it has been shown. The taps that type still put it away, and note that it came.
xcrun simctl spawn "$udid" defaults write com.apple.keyboard.preferences DidShowContinuousPathIntroduction -bool true ||
    echo "taps: the keyboard's introduction could not be marked as shown"
# Start without the last run's Trail Log.
xcrun simctl uninstall "$udid" com.example.traillog

run_tests result test $only
if [ "$status" -ne 0 ]; then
    second_try
else
    result summary result | jq -e '.failedTests == 0' >/dev/null ||
        red "xcodebuild passed and its result says a test failed, or can't be read"
fi
# A renamed class would else leave a green run of no test.
count=$(ran) || red "the result can't be read"
[ "$count" -gt 0 ] || red "no test ran"
# macOS writes a crash report a while after the crash, 23 s in the one seen. A run about to be green looks once more,
# well after that.
sleep 60
: >.build/taps-reports
macos_reports
judge_reports
green=yes
