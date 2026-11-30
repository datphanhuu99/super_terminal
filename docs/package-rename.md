# Package rename: `com.termux` → `com.superterminal`

| What | Value |
|---|---|
| Install id (`applicationId`, `TermuxConstants.TERMUX_PACKAGE_NAME`) | `com.superterminal` |
| Java class namespace (gradle `namespace`, `TermuxConstants.TERMUX_APP_CLASS_NAMESPACE`) | `com.termux` (unchanged) |
| `$PREFIX` | `/data/data/com.superterminal/files/usr` |
| Display name | Super Terminal |

## What was changed

- `app/build.gradle`: `applicationId "com.superterminal"`, `manifestPlaceholders.TERMUX_PACKAGE_NAME`.
- `TermuxConstants.TERMUX_PACKAGE_NAME = "com.superterminal"`.
- New `TermuxConstants.TERMUX_APP_CLASS_NAMESPACE = "com.termux"`. Component **class names**
  (`TermuxActivity`, `TermuxService`, `RunCommandService`, `SettingsActivity`, file receivers,
  `BuildConfig`) are built from it, because upstream built them from the package name and they
  would otherwise point at non-existent classes such as `com.superterminal.app.TermuxActivity`.
- Plugin activity/service class names use their original Java namespaces
  (`com.termux.api`, `com.termux.boot`, `com.termux.window`, `com.termux.styling`,
  `com.termux.tasker`, `com.termux.widget`). Plugin **package ids** follow the new name
  (`com.superterminal.api`, …), so plugins must be rebuilt with the same rename and signing key.
- `strings.xml` entities `TERMUX_PACKAGE_NAME` (app, termux-shared) and `TERMUX_PREFIX_DIR_PATH`.
- `res/xml/shortcuts.xml`: `targetPackage` and the failsafe extra name.
- Intent actions/extras such as `com.superterminal.RUN_COMMAND` change too; scripts or apps that
  send `com.termux.RUN_COMMAND` must be updated.

## ⚠️ Shell does not work yet

`app/build.gradle` still downloads the **official** bootstrap zips, whose binaries have
`/data/data/com.termux/files/usr` compiled in. The app installs and the UI (including the
external display feature) runs, but `bash`, `apt`, `pkg` fail until:

1. **Bootstrap** is rebuilt for the new prefix with
   [termux-packages](https://github.com/termux/termux-packages):
   set the app package variable in `scripts/properties.sh` to `com.superterminal`
   (`TERMUX_APP__PACKAGE_NAME` in recent versions, `TERMUX_APP_PACKAGE` in older ones), then
   `./scripts/run-docker.sh ./scripts/build-bootstraps.sh --architectures aarch64`.
   This compiles a few hundred packages: run it on a strong machine or GitHub Actions, not here.
2. `downloadBootstraps` in `app/build.gradle` points at the new zips (URL + sha256), or the zips
   are placed in `app/src/main/cpp/` manually.
3. **Package repo**: every package installed later via `pkg` must also be built for the new prefix
   and hosted in an apt repo you control (official repo packages will not work).

## Install notes

- `com.superterminal` installs **alongside** official Termux (different package id).
- Termux plugins from F-Droid/GitHub will not talk to it (different package + signature).
