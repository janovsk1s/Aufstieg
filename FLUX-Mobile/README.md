# FLUX Mobile · 2.7.0

[Web source](www/) · [Build and test notes](Checks.md)

This learning edition has three tabs and works in short sessions. FLUX Run stays on Windows. The 2.9.0 release is for Windows. The instructions below describe the separate mobile builds.

<p>
<img src="screens/today.png" width="238" alt="Today offers a short round and two quick starts">
<img src="screens/slope.png" width="238" alt="Change the slope with a slider and see why it is negative">
<img src="screens/practice.png" width="238" alt="Choose a short round, mental maths or a longer writing or speaking task">
</p>

## Get it on your phone

**Android.** Copy FLUX-Mobile-2.7.0.apk to your phone, for example over USB. Open the APK from Files and follow the Android installation prompts. If your device asks for approval to install from this particular app, review it first. You can turn that permission back off after installation. Keep your system WebView up to date. The app targets Android 16, declares Android 8 as its minimum and was tested on an Android 14 emulator. [Android’s guide to local distribution](https://developer.android.com/distribute/marketing-tools/alternative-distribution?hl=en) explains device restrictions. FLUX itself requests no Android permissions and opens offline on the first launch.

**iPhone without a website.** Transfer the single HTML file to **Files**. Import it into an offline HTML viewer with JavaScript and local storage. [Frama for iPhone](https://apps.apple.com/at/app/frama-html-viewer-reader/id6834821935) lists support for standalone HTML files, offline play and separate saves per file. Use the same entry in its library every time. Try bookmarking a lesson, closing the viewer and reopening it in airplane mode. This is a third-party option. The single file passed WebKit tests on Windows, but it has not been tested inside Frama or on a physical iPhone.

**iPhone with a Safari Home Screen icon.** The web ZIP is ready for an HTTPS website. No site has been published. Serve the extracted contents together under one permanent HTTPS address. Open that address in Safari. Use **Share → Add to Home Screen**, turn on **Open as Web App** if offered and tap **Add**. Launch the icon while online and check **Settings → Available offline** before switching to airplane mode. If needed, reopen Settings after the first download. Use the same Home Screen icon each time. This edition was checked with WebKit on Windows. It has no App Store listing or signed iOS binary. See [Apple’s instructions](https://support.apple.com/guide/iphone/open-as-web-app-iphea86e5236/27/ios/27) and [MDN’s installation requirements](https://developer.mozilla.org/en-US/docs/Web/Progressive_web_apps/Guides/Making_PWAs_installable).

**One file.** Open the HTML edition in a browser that runs scripts from local files. It contains the lessons, pictures and fonts. Some phone file viewers only display a preview. Storage can be separate for every file or location, so export a backup before moving or replacing the HTML file.

## Pick a session

| Time available | Try this |
| --- | --- |
| A minute | Tap **Math Rush**. Choose a level and **60 seconds**. Use **±** for negative answers. A correct number advances immediately by default. Switch that off to confirm each complete answer yourself. An error stops the clock and shows a method. |
| A short break | **Today → Daily five** mixes short questions. **Practice → Focus on a subject** concentrates on one area. On the result screen, reopen the lessons behind your mistakes. |
| Five minutes | In **Academy**, search **slope** or **Steigung**. Change the height difference from −3 to zero while the horizontal distance stays 3. Work through the example, try the next task alone and explain the result. |
| A longer trip | Open **Practice**. Revise a German or Latvian text, practise a talk in English or work through a business case. Try the follow-up with changed assumptions. Your drafts are local. |

**Today** prioritises an interrupted round or a due review. **Academy** has 147 searchable lessons and 735 short questions across maths, German, English, business and accounting, advanced German grammar and Latvian. Tap the step name to jump between learning, exploring, worked steps, guided work, solo work and application. The path button shows prerequisites and related lessons. Use the bookmark to return later. Settings switches the menus and maths between German and English. The other subjects retain their study language.

**Practice** has 237 short cards. The 93 BRP cases include a second problem with a changed situation. In 46 of these, you can have FLUX check a numerical result. Use **Check number** after entering the whole number or decimal. Compare your reasoning separately with the example. Incorrect results bring the card back sooner. The other 47 follow-ups use self-comparison. The writing, speaking and business sections add 73 longer activities. The English timer supports 4, 3 and 2 minutes. It records no audio.

**What your scores mean.** Solving a lesson independently schedules new questions after 7, 30 and 90 days. A hint, correction or answer carried over from yesterday is practice. A missed check leads to another try tomorrow. The short-card queue is separate and gives missed questions priority when they come due. See [how reviews work](../Academy.md#what-comes-back-later). Use real exam tasks, another reader and a conversation partner to check transfer. These targets do not certify exam readiness or a CEFR level.

## Continue on another device

| Direction | Export first | Import after copying the file privately |
| --- | --- | --- |
| Windows → phone | At home press **L**, then **F6 → Export lessons** | **Today → Settings → Import a file** |
| Phone → Windows | **Today → Settings → Export lessons → Save file** | **L → F6 → Choose a file** |
| Phone → phone, full profile | **Settings → Back up phone** | **Settings → Import a file → Restore backup** |

An **Academy file** contains lesson progress, bookmarks, step, notes, drafts and review dates. Check the preview. **Add new only** leaves existing lessons alone. **Replace matches too** takes the file’s version for each shared lesson. If you have been working on both devices, save both exports first. Undo is available for the latest lesson import and restores the entire lesson state from before that import, including notes. Any lesson edits since that import are lost on undo.

A **phone backup** also includes practice rounds, settings and longer writing. It replaces the phone profile on confirmation. If a viewer blocks file downloads or the picker, use **Settings → Transfer as text** in the HTML edition. Choose **Show lesson export** or **Show phone backup**, select all and copy the text manually. **Paste data → Preview** checks a pasted copy before you confirm. To use lesson text on Windows, save it as a UTF-8 file ending in `.json`.

Keep backups private. Make one before uninstalling, clearing browser data or changing phones. The phone needs no account or API key. There is no automatic cloud sync, analysis service or online tutor in this edition.

## Auf Deutsch

Auf Android die APK aufs Handy kopieren und über **Dateien** installieren. **Heute** bietet eine kurze Runde oder eine fällige Wiederholung an. In der **Academy** findest du Erklärungen, Beispiele und einen Lernpfad. Unter **Üben** kannst du Kopfrechnen, Grammatik, Schreiben, Sprechen und BWRW gezielt trainieren.

Auf dem iPhone kannst du die einzelne HTML-Datei in einen lokalen HTML-Viewer mit JavaScript und dauerhaftem Speicher importieren. Bei gesperrten Downloads findest du in den Einstellungen der HTML-Version **Daten als Text übertragen**.

Über **Einstellungen → Lektionen exportieren** nimmst du den Stand der Academy mit. Am PC öffnest du mit **L** die Bibliothek und mit **F6** die Übertragung. In umgekehrter Richtung wählst du auf dem Handy **Einstellungen → Datei importieren**. **Handy sichern** erstellt eine vollständige Sicherung der Handyversion. Sie enthält auch deine Schreibübungen.
