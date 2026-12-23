#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
mkdir -p "$work/classes" "$work/test" "$work/probe"
compiler=(javac)
packer=(jar)
if ! command -v javac >/dev/null; then compiler=(java -m jdk.compiler/com.sun.tools.javac.Main); fi
if ! command -v jar >/dev/null; then packer=(java -m jdk.jartool/sun.tools.jar.Main); fi
"${compiler[@]}" -source 8 -target 8 -d "$work/classes" java/dragonprobe/DragonProbe.java
printf 'Premain-Class: dragonprobe.DragonProbe\n\n' > "$work/manifest"
"${packer[@]}" cfm "$work/DragonProbe.jar" "$work/manifest" -C "$work/classes" .
"${compiler[@]}" -source 8 -target 8 -cp "$work/DragonProbe.jar" -d "$work/test" tests/DragonProbeTest.java
java -ea "-javaagent:$work/DragonProbe.jar=$work/probe" -cp "$work/test" dragonprobe.DragonProbeTest "$work/probe"
if [[ "${1:-}" == --package ]]; then cp "$work/DragonProbe.jar" Natives/resources/DragonProbe.jar; fi
