# FLUX Mobile 2.7.0 · Build and test record

Checked on 13 December 2026 on Windows. The [phone guide](README.md) covers installation and the separate lesson export and phone backup. The [Windows test record](../Aufstieg-Spielprojekt/Spieltest.md) covers the desktop build.

## Local test builds

These files refer to the mobile build tests. Only the source for this edition is included here.

| Local file | Bytes | SHA-256 |
| --- | ---: | --- |
| FLUX-Mobile-2.7.0.apk | 2 676 819 | `b4c28e72b8efaa36ea981a0eab784a048b6a6f6d82e79c2f912b346544304519` |
| FLUX-Mobile-2.7.0-Web.zip | 2 587 236 | `b0d2c6303878c549cf7248384cf7ea5daafaa25b604edcdab19797ca7490dd9b` |
| FLUX-Mobile-2.7.0.html | 4 483 813 | `6d3ec26610adf926a3bc5f9ad3631af0fd8a4795f709c5500aea1cd7b5fe2542` |

Android package `at.flux.academy`, version code 20700. The local certificate SHA-256 is `5d8120b0e8eb502a512fe3350053443b182bf347e0626663f4881df697a1e07b`. This is the signing certificate fingerprint. The APK digest changes with each build.

## Tests

| Area | Result |
| --- | --- |
| Android | Installed and opened offline on a dedicated Android 14 x86-64 emulator with a 900 × 1920 display, WebView 113.0.5672.136 and airplane mode. Verified the installed APK digest against the release. Both a clean install and updating a populated test profile worked. |
| Packaging | Signature v2 and v3 verified, alignment checked, zero requested Android permissions. Unpacked all 24 assets in both the APK and the web ZIP and compared them byte by byte with the assembled phone source. No Godot player, runner code, player profile or signing key in those assets. |
| Practice | 4 692 rules and 6 000 generated calculations checked independently per browser engine. Includes six maths levels, signed numbers, comma decimals, accented letters, hints, review dates and all 46 automatically checked changed cases. |
| Layout | 3 010 rendered states per engine. Chromium at 320 × 568 in German checked 23 138 controls. WebKit at 375 × 667 in English checked 22 754. No clipped content or horizontal overflow in those checks. Each engine also checked the keypad on ten portrait, landscape and tablet sizes including simulated safe areas. |
| Offline files | Opened the self-contained HTML from disk with no web requests. Both engines saved and restored writing, numerical drafts, profile backups and manual text transfers. The installable edition cached 23 resources in each engine, then loaded again after the test origin was shut down and the browser taken offline. |
| Native interaction | Exercised the Android Back button, sign key, automatic answers, a wrong answer with the timer stopped, app switching, process restarts and the Android save and open dialogs. A partially typed 55 survived a restart after the first digit. Both the original rate and the changed volume were marked correctly. |
| Windows exchange | Six lessons from an isolated Windows profile with a half-entered day-90 answer loaded into each phone engine. Completed the answer, exported it back and checked the result, earlier assisted attempt, note, bookmark and review history in Godot. Tested invalid files, replacement and undo. Also checked an Android document exported through Files directly in Godot. |

The Android tests used an emulator. Browser tests used Playwright Chromium and WebKit on Windows. The iPhone file viewer, Safari Home Screen install and specific physical phones remain unverified. Review dates were simulated. No claim about learning outcomes is based on these software tests.

## Rebuild locally

From the FLUX-Mobile directory, use Python 3.10 or later. This run used Python 3.13, Playwright 1.66.0 for checks, Temurin JDK 17, Android SDK Platform 36 and Build Tools 36.0.0. Set `JAVA_HOME` and either `ANDROID_HOME` or `FLUX_SDK`. Set `FLUX_BUILD` to choose another output folder. The default is `build`.

```text
python build_web.py
python build_android.py
python tests/verify.py
python tests/rotation.py
python tests/offline.py
```

[prepare.py](prepare.py) assembles lessons from the adjacent Windows project. Edit the authored JSON there and regenerate the site and the APK together. [build_web.py](build_web.py) generates the cache identifier from all files, inlines the single-file edition and includes the font licences. The tests need the Chromium and WebKit binaries for Python Playwright. [icons.py](icons.py) is only needed after changing the launcher mark.

[build_android.py](build_android.py) signs on Windows with a key stored outside the project in `%LOCALAPPDATA%\FLUX\AndroidSigning`. The locally generated key password is protected for the current Windows user with DPAPI. Keep that folder private and preserve the original identity for future updates. For a managed signing setup the build also supports `FLUX_KEYSTORE` and `FLUX_SIGN_PW` for alias `flux`. Never bundle the signing files. The compiler reports a deprecation note for compatibility APIs, including support for the older Back button.

The Android shell serves packaged files through a restricted WebView. [Local content](https://developer.android.com/develop/ui/views/layout/webapps/load-local-content), [the Android document picker](https://developer.android.com/guide/topics/providers/document-provider), [AtomicFile](https://developer.android.com/reference/android/util/AtomicFile) and [apksigner](https://developer.android.com/tools/apksigner) describe those platform features. There is no remote URL to configure.

## Repeat the exchange test

With the same output folder and Godot 4.5.1 available, start in the adjacent Aufstieg-Spielprojekt directory. The two game runs create isolated transfer fixtures under the work directory. No personal save is needed.

```text
godot --path . -- --testlauf --academy-test
godot --path . -- --testlauf --academy-test --english
python ../FLUX-Mobile/tests/transfer.py
godot --headless --path . --script res://tests/phone_transfer_tests.gd -- --testlauf
```

The optional `--native` check also reads a test export named `android.json` in the build folder. Its fixture is an otherwise fresh profile with the slope lesson bookmarked and solved solo.
