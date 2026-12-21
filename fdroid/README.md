# F-Droid build

What it takes to publish Bare in the official F-Droid repository, and the
build that does it. Nothing here changes the GitHub or Play builds.

## How

F-Droid builds every app from source on its own server. fdroiddata already
carries an F-Droid build of Chromium (`org.chromium.chrome.fdroid`, merged in
fdroiddata!58624), made by
[chromium-fdroid](https://github.com/AcideFluorhydrique/chromium-fdroid): it
trims the Chromium tree, builds the toolchain from source, and uses microG in
place of Play services. `fdroid/build.sh` runs that build with Bare's patch
series on top, so the F-Droid recipe needs no build logic of Bare's own:

1. chromium-fdroid's prebuild for the Chromium version `BUILDING.md` pins,
   with the commit checked.
2. `patches/*.patch`, then `fdroid/patches/*.patch`.
3. uBlock Origin's crx, checked against its `.sha256`.
4. Bare's GN configuration from `docs/build-from-source.md` and the
   versionCode from `tools/version.py`.

`fdroid/metadata/org.barebrowser.yml` is the draft recipe for fdroiddata.

## Checked so far

- All 438 patches apply to Chromium 159.0.8154.112.
- chromium-fdroid's source changes (Cast, FIDO, Play services checks, first
  run, Credential Manager, language splits) still apply on top of them. Its
  XR module removal clashed with 0000092; a small chromium-fdroid change
  accepts Bare's form and adds `EXTRA_GN_ARGS`, which this build needs.
- A full build has not run yet: about 20 hours per ABI on 4 cores.

## The F-Droid build differs in

- **No update check.** `fdroid/patches/0001-no-update-check.patch` turns it
  off and hides its rows, as the Play build does: F-Droid delivers updates,
  and a GitHub APK, signed by Bare's key, could not replace an F-Droid
  install anyway.
- **Signing.** F-Droid signs with its own key, so switching between the
  GitHub or Play APK and the F-Droid one means reinstalling.
- **Play services.** microG replaces them, as in the F-Droid Chromium.
- **Not an official build** by default (`BARE_OFFICIAL=1` switches it on;
  untested): chromium-fdroid's toolchain is proven without ThinLTO.

## What F-Droid reviewers may ask about

- The signed uBlock Origin crx in the tree: the author's unmodified GPL-3.0
  release with a checked digest; rebuilding it would change the extension id.
- `proprietary_codecs` with FFmpeg's free H.264/AAC code.
- The NonFreeNet anti-feature: component updater, Widevine provisioning and
  the Chrome Web Store (from `docs/network-behaviour.md`).

## Maintenance

A Bare release on a Chromium version chromium-fdroid has not seen needs its
`reports/<version>/` there first, so recipe updates are manual for now. The
chromium-fdroid side is maintained there; this directory changes only when
the build or the patches here need it.
