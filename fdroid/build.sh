#!/bin/bash
# Build Bare for F-Droid on the F-Droid build of Chromium that fdroiddata
# already ships (org.chromium.chrome.fdroid, from
# https://github.com/AcideFluorhydrique/chromium-fdroid): the same source
# trimming, toolchain built from source and microG in place of Play services,
# plus Bare's patch series. That repository is the recipe's srclib, used
# read-only at a pinned commit: what Bare needs on top of it
# (fdroid/chromium-fdroid.patch: EXTRA_GN_ARGS and Bare's conditional XR
# module) is applied to the copy in cfd/, not to chromium-fdroid itself.
#
# Run from the root of this repository (fdroidserver's build directory):
#   CHROMIUM_FDROID=$$ChromiumFdroid$$ fdroid/build.sh prebuild <cpu>
#   CHROMIUM_FDROID=$$ChromiumFdroid$$ fdroid/build.sh build    <cpu>
#   fdroid/build.sh args <cpu>   (prints Bare's GN args, for the reports
#                                 workflow; needs no CHROMIUM_FDROID)
# <cpu> is arm or arm64 (Bare ships no x86 build). Writes
# cfd/fdroid-out/ChromePublic-unsigned.apk in the Bare checkout.
#
# Bare's own steps (docs/build-from-source.md):
#   - Chromium at the version and commit BUILDING.md pins
#   - git apply patches/*.patch, then fdroid/patches/*.patch (the F-Droid
#     build has no GitHub update check: F-Droid delivers updates, as Play
#     does for the Play build)
#   - uBlock Origin's crx from third_party/ublock_origin, checked against its
#     .sha256 (unmodified upstream release, GPL-3.0, mere aggregation)
#   - Bare's GN args and versionCode (tools/version.py gn <cpu>)
#
# Environment: CHROMIUM_FDROID (the srclib checkout), what its
# fdroid/build.sh takes (ANDROID_NDK, DEPOT_TOOLS, JOBS, ...), and
#   BARE_OFFICIAL=1  is_official_build = true, as Bare's own releases are
#                    built (ThinLTO: more RAM and time; untested here)
set -euo pipefail

cmd=${1:?prebuild, build or args} cpu=${2:?arm or arm64}
case "$cpu" in arm|arm64) ;; *) echo "bad cpu: $cpu (Bare: arm or arm64)"; exit 1 ;; esac

bare=$(cd "$(dirname "$0")/.." && pwd)
cd "$bare"
case "$cmd" in prebuild|build|args) ;; *) echo "bad command: $cmd"; exit 1 ;; esac
if [ "$cmd" != args ]; then
  tools=${CHROMIUM_FDROID:?set CHROMIUM_FDROID to the chromium-fdroid srclib}
  [ -x "$tools/fdroid/build.sh" ] || { echo "$tools: not a chromium-fdroid checkout"; exit 1; }
fi
for f in VERSION BUILDING.md tools/version.py patches; do
  [ -e "$bare/$f" ] || { echo "not a Bare checkout: no $f in $bare"; exit 1; }
done
cr_version=$(grep -oP '^- Chromium version: `\K[0-9.]+(?=`)' BUILDING.md)
cr_commit=$(grep -oP '^- Chromium commit: `\K[0-9a-f]{40}(?=`)' BUILDING.md)
echo >&2 "== Bare $(grep -oP '^versionName \K\S+' <(python3 -I tools/version.py)) on Chromium $cr_version ($cr_commit)"
work=$bare/cfd
export PACKAGE_NAME=org.barebrowser
# chromium-fdroid's lists follow its newest Chromium: DEPS entries that Bare's
# older Chromium does not have yet are skipped, not an error.
export SKIP_DEPS_ALLOW_MISSING=1

prebuild() {
  # chromium-fdroid's scripts go into the build directory, so that the
  # Chromium tree they fetch (cfd/src) is inside it and fdroidserver's
  # scanner sees it.
  rm -rf "$work"
  mkdir "$work"
  (cd "$tools" && tar --exclude=./.git --exclude=./src --exclude=./cfd -cf - .) | tar -C "$work" -xf -
  echo "== fdroid/chromium-fdroid.patch on the copy in cfd/"
  # From the top of this checkout: git apply inside cfd/ would read the
  # patch's paths from the top too and skip them all.
  (cd "$bare" && git apply --directory=cfd fdroid/chromium-fdroid.patch)
  # The per-version lists chromium-fdroid's build reads (reports/<version>/:
  # prune-list.txt, cipd-pins.json), from fdroid/reports/ here when the
  # srclib has none for Bare's Chromium version.
  if [ -d "$bare/fdroid/reports/$cr_version" ]; then
    mkdir -p "$work/reports/$cr_version"
    cp "$bare/fdroid/reports/$cr_version"/* "$work/reports/$cr_version/"
  fi
  for f in prune-list.txt cipd-pins.json; do
    [ -f "$work/reports/$cr_version/$f" ] ||
      { echo "no reports/$cr_version/$f (chromium-fdroid's scan.yml and sync-trim.yml make it)"; exit 1; }
  done
  "$work/fdroid/build.sh" prebuild "$cr_version" "$cpu"

  head=$(git -C "$work/src" rev-parse HEAD)
  [ "$head" = "$cr_commit" ] || { echo "tag $cr_version is $head, BUILDING.md pins $cr_commit"; exit 1; }

  echo "== Bare's patch series ($(ls "$bare"/patches/*.patch | wc -l) files)"
  git -C "$work/src" apply "$bare"/patches/*.patch
  echo "== F-Droid patches (fdroid/patches)"
  git -C "$work/src" apply "$bare"/fdroid/patches/*.patch

  echo "== uBlock Origin"
  sums=$(ls "$bare"/third_party/ublock_origin/uBlockOrigin-*.crx.sha256)
  [ "$(echo "$sums" | wc -l)" = 1 ] || { echo "expected one uBlock Origin crx: $sums"; exit 1; }
  (cd "$bare" && sha256sum -c "${sums#"$bare"/}")
  mkdir -p "$work/src/chrome/browser/resources/bare"
  cp "${sums%.sha256}" "$work/src/chrome/browser/resources/bare/ublock_origin.crx"
}

args() {
  # Bare's release configuration (docs/build-from-source.md) minus what
  # chromium-fdroid's build.sh sets itself; enable_vr goes off again (its
  # variant turns it on for vanilla Chromium; Bare's 0000008 makes the build
  # work without).
  cat <<ARGS
is_desktop_android = true
is_java_debug = false
proprietary_codecs = true
ffmpeg_branding = "Chrome"
use_mlkit_for_aicore = false
enable_glic_internal_resources = false
enable_reporting = false
enable_service_discovery = false
enable_mdns = false
enable_arcore = false
enable_cardboard = false
enable_openxr = false
enable_vr = false
disable_fieldtrial_testing_config = true
clang_use_default_sample_profile = false
ARGS
  # Bare's releases are official builds, where Chromium's clang plugin does not
  # check raw_ptr/raw_span fields; this build is not, so turn the checks off
  # as an official build does (Bare's own code is written for that).
  if [ "${BARE_OFFICIAL:-}" != 1 ]; then
    printf '%s\n' 'enable_check_raw_ptr_fields = false' 'enable_check_raw_ref_fields = false' \
      'enable_check_container_fields = false'
  fi
  if [ "${BARE_OFFICIAL:-}" = 1 ]; then
    printf '%s\n' 'is_official_build = true' 'chrome_pgo_phase = 0'
  fi
  python3 -I "$bare/tools/version.py" gn "$cpu"
}

build() {
  args > "$work/bare-args.gn"
  cat "$work/bare-args.gn"
  EXTRA_GN_ARGS=$work/bare-args.gn "$work/fdroid/build.sh" build "$cr_version" "$cpu"
}

"$cmd"
