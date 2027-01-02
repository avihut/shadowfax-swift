#!/bin/sh
# Prints the id of the simulator named $1 on the newest installed iOS that the selected Xcode's SDK can run and an
# iPhone 17 can have. Says on stderr which iOS it took. Used by `mise run sim` and `mise run taps`.
# It makes one, an iPhone 17, only for this project's names, Shadowfax and "Shadowfax ...". Any other name has to be
# there already: making it would hide a wrong choice of iOS.
set -eu
die() {
    echo "simulator: $*" >&2
    exit 1
}
# TRIAL: SIM_IOS_MAX, where it is set, stands for the SDK's version, and SIM_TYPE for the iPhone 17.
sdk=${SIM_IOS_MAX:-$(xcrun --sdk iphonesimulator --show-sdk-version)}
runtimes=$(xcrun simctl list runtimes available -j) || die "can't read the list of iOS versions"
devices=$(xcrun simctl list devices available -j) || die "can't read the list of simulators"
# Else a list that came back empty or broken would read as "no such simulator", and a second one would be made.
printf '%s' "$devices" | jq -e '.devices | objects' >/dev/null || die "can't read the list of simulators"

# Versions are compared by major.minor, as numbers. An iOS may be for some other iPhone only (there is such a 27.2).
# Of two with the same version, the one that already has the simulator wins.
runtime=$(printf '%s' "$runtimes" | jq -er --arg sdk "$sdk" --arg name "$1" --arg type "${SIM_TYPE:-iPhone-17}" --argjson devices "$devices" '
    def number: split(".")[:2] | map(tonumber);
    [.runtimes[]
        | select(.identifier | contains(".SimRuntime.iOS-"))
        | select((.version | number) <= ($sdk | number))
        | select(any(.supportedDeviceTypes[]; .identifier == "com.apple.CoreSimulator.SimDeviceType." + $type))]
    | max_by([(.version | number), any($devices.devices[.identifier][]?; .name == $name)])
    | .identifier') || die "found no installed iOS for an iPhone 17 that SDK $sdk can run"
echo "simulator: ${runtime##*.}" >&2

udid=$(printf '%s' "$devices" |
    jq -r --arg runtime "$runtime" --arg name "$1" 'first(.devices[$runtime][]? | select(.name == $name) | .udid) // empty')
if [ -z "$udid" ]; then
    case $1 in
    Shadowfax | "Shadowfax "*) udid=$(xcrun simctl create "$1" "iPhone 17" "$runtime") ;;
    *) die "there is no \"$1\" on ${runtime##*.}, and only a Shadowfax one is made" ;;
    esac
fi
echo "$udid"
