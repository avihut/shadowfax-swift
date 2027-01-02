#!/bin/bash
# `mise run absent`: builds Trail Log's three setups as they go to the store, unsigned, for a device, and reads each
# finished app with tools/absent.sh. It also builds each setup with the package left in on purpose, which the check
# has to find: a check that finds nothing is only worth as much as what it is known to find.
set -euo pipefail

out=.build/absent
# Nothing of an earlier build may be in what is read.
rm -rf "$out"
mkdir -p "$out"
failures=

# A word of Trail Log's own debug menu: in the app only where the app's flag is on.
menu='menu.loadSampleTrips'

# build <target> <configuration>: the archive is $out/<target>-<configuration>.xcarchive.
build() {
    echo "absent: building $1, $2"
    xcodebuild archive -project Samples/TrailLog/TrailLog.xcodeproj -scheme "$1" -configuration "$2" \
        -destination 'generic/platform=iOS' -derivedDataPath "$out/DerivedData" -archivePath "$out/$1-$2.xcarchive" \
        CODE_SIGNING_ALLOWED=NO DEVELOPMENT_TEAM= BUNDLE_ID_PREFIX=com.example | xcbeautify --quiet
}

# check <target> <configuration> [--all]: builds, reads, and leaves the check's exit code in $status and what it
# said in $out/<target>-<configuration>.txt.
check() {
    build "$1" "$2"
    status=0
    bash tools/absent.sh ${3:+"$3"} "$out/$1-$2.xcarchive" >"$out/$1-$2.txt" 2>&1 || status=$?
    cat "$out/$1-$2.txt"
}

fail() {
    echo "absent: FAILED: $*"
    failures="$failures
  $*"
}

# matches <grep's arguments>: true on a match, false on none. A search that failed ends the run.
matches() {
    local result=0
    /usr/bin/grep -q "$@" || result=$?
    if [ "$result" -gt 1 ]; then
        echo "absent: FAILED: a search failed: grep $*"
        exit 2
    fi
    return "$result"
}

has_menu() {
    matches -a "$menu" "$out/$1-$2.xcarchive/Products/Applications/$1.app/$1"
}

# left_in <way> <target> <configuration>: the package is in this build, so the check has to find it inside the app's
# binary. A file of the app's own with the package's name, which these builds hold too, proves nothing of that.
left_in() {
    echo "-- left in on purpose: $2, $3"
    check "$2" "$3"
    [ "$status" -eq 1 ] && matches -E "^  (string|symbol)  $2: " "$out/$2-$3.txt" ||
        fail "way $1: the check did not find the package inside the binary of $2, $3 (exit $status)"
}

echo
echo "== 1. A second app target: the store app is TrailLogStore"
check TrailLogStore Release
[ "$status" -eq 0 ] || fail "way 1: the store app holds Shadowfax, or could not be read (exit $status)"
left_in 1 TrailLogTest Release

echo
echo "== 2. One target, linked in the test configurations only: TrailLog"
for config in Release StoreDebug; do
    check TrailLog "$config"
    [ "$status" -eq 0 ] || fail "way 2: the $config app holds Shadowfax, or could not be read (exit $status)"
done
left_in 2 TrailLog Beta

echo
echo "== 3. Linked in every configuration, used behind the app's flag: TrailLogLinked"
check TrailLogLinked Release --all
case $status in
0) third="absent" ;;
1) third="NOT absent: unused leftovers of Shadowfax, listed above. The app's own menu is not in it" ;;
*) third="not read" && fail "way 3: the store app could not be read (exit $status)" ;;
esac
# What is left is of the three parts the app links, so a store build that is meant to hold them passes: the check's
# list of parts, tried on a real build.
held=0
bash tools/absent.sh --may-hold Shadowfax --may-hold ShadowfaxDiagnostics --may-hold ShadowfaxReports \
    "$out/TrailLogLinked-Release.xcarchive" >"$out/held.txt" 2>&1 || held=$?
cat "$out/held.txt"
[ "$held" -eq 0 ] || fail "way 3: with its three parts named as held, the check still finds something (exit $held)"
! has_menu TrailLogLinked Release || fail "way 3: the app's debug menu is in the store app: the flag did not remove it"
left_in 3 TrailLogLinked Beta
has_menu TrailLogLinked Beta || fail "way 3: the menu's word is not found where the menu is, so its absence proves nothing"

echo
if [ -n "$failures" ]; then
    echo "absent: FAILED$failures"
    exit 1
fi
echo "absent: 1. a second app target:            absent"
echo "absent: 2. one target, per configuration:  absent (Release, StoreDebug)"
echo "absent: 3. linked everywhere, behind flag: $third"
echo "absent: left in on purpose, found inside the binary of TrailLogTest (Release), TrailLog (Beta) and" \
    "TrailLogLinked (Beta)"
