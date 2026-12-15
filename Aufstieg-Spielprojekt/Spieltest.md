# FLUX · Windows 2.9.0

[Aktueller Prüfbericht](../reports/brp/final/RESULTS.md) · [Leistung und Spiele](../reports/brp/final/GAMES.md) · [Download](https://github.com/janovsk1s/Aufstieg/releases/tag/v2.9.0)

Die folgenden Abschnitte dokumentieren frühere Tests und ihre damaligen lokalen Dateien.

# FLUX · Lokale Windows-Ausgabe 2.7.0

Am 13. Dezember 2026 mit Godot 4.5.1 Standard unter Windows getestet. Alle Probeläufe nutzten getrennte Testprofile. Die Dateien der Version 2.6.0 bleiben erhalten.

| Prüfung | Ergebnis |
| --- | --- |
| Test der Academy-Daten | 5 014 Prüfungen ohne Fehler. Enthalten sind 147 Lektionen, 735 Aufgaben, Lernpfade, Fälligkeit, Eingaben und Tutor-Antworten mit Testdaten. |
| Layout | Je Oberfläche 3 370 Ansichten und 45 744 Steuerelemente geprüft. Alle 541 Diagrammzustände zusätzlich mit OpenGL gezeichnet. |
| Windows-Export | Deutsch mit 3 840 × 2 160 und Englisch mit 1 600 × 900. Je 525 Elemente in 23 Ansichten und 17 beim Fortsetzen. Übung, Hilfe, Anwendung, Rückkehr und drei simulierte Folgetermine bestanden. |
| Handy | Ein- und Ausgabe mit Vorschau und Rücknahme. Deutsch und Englisch mit sechs Lektionen, angefangenem Entwurf und drei simulierten Folgeterminen in beide Richtungen getestet. Eine aus Android exportierte Datei zusätzlich in Godot geprüft. [Details](../FLUX-Mobile/Checks.md) |
| Spielstand | Einen mit der 2.6.0-EXE angelegten Teststand in 2.7.0 mit --learning --weiter fortgesetzt. |
| Lokale Installation | 58 Prüfungen für ZIP und EXE einschließlich Hash, Zurücksetzen und manipulierter Testkopie bestanden. |
| Schutz des Laufspiels | sprint/laufwerk.gd, sprint/kurs.gd, flux/jagd.gd, flux/strecken.gd, flux/reaktion.gd und flux/echo.gd stimmen byteweise mit 10a9dec7 überein. |

Die simulierten Tage prüfen die Logik. Es gab keinen 90-Tage-Versuch mit Lernenden. Tutor-Anfragen wurden mit Testantworten geprüft. Kein produktiver API-Aufruf und keine Veröffentlichung.

| Datei | Bytes | SHA-256 |
| --- | ---: | --- |
| FLUX-2.7.0.exe | 162 072 272 | `5e391aaed30c4946be04c508c31acab9e75c862d5d0da9702af864efca347a44` |
| FLUX-Freunde-2.7.0.zip | 92 344 218 | `8f9eb3ac7b528044916ba841009b7e314aaa6049ed86a301739d23c80a58f9d7` |

```text
godot --headless --path . --script res://tests/academy_tests.gd -- --testlauf
godot --headless --path . --script res://tests/academy_layout_tests.gd -- --testlauf --english
godot --path . --script res://tests/academy_layout_tests.gd -- --testlauf --all-graphs
godot --path . -- --testlauf --academy-test
godot --path . -- --testlauf --academy-test --weiter
godot --headless --path . --script res://tests/install_tests.gd -- --testlauf --bundle --current
```

# FLUX · Test der lokalen Windows-Ausgabe 2.6.0

Am 13. Dezember 2026 unter Windows x86-64 mit Godot 4.5.1 Standard, OpenGL-Kompatibilitätsrenderer und NVIDIA GeForce RTX 5070 geprüft. Dieses Update bleibt lokal. Die Programme verwendeten getrennte Testprofile. Die EXE ist nicht digital signiert.

## Ergebnis

**149 Läufe der ausgelieferten Windows-Fassung bestanden.** Alle 149 Protokolle enthalten `ENDE  0`. Bei der Prüfung der Protokolle traten keine gemeldeten Fehler oder Warnungen auf. Die Tastaturtests zählten 45 393 Bedienelemente in 7 202 Ansichten einschließlich Wiederholungen. Vierzehn Läufe aus dem ZIP bestätigten die Größe des gerenderten Bildes mit 3 840 × 2 160 Pixeln.

| Gruppe | Läufe | Bedienelemente | Ansichten |
| --- | ---: | ---: | ---: |
| Deutsch, bisherige Abläufe | 44 | 12 503 | 1 804 |
| Englisch, bisherige Abläufe | 40 | 13 250 | 1 871 |
| Missionen, Zeiterfassung und Vollgas-Vorbereitung | 7 | 10 138 | 2 134 |
| Spielstände aus 2.5.0 in 2.6.0 fortgesetzt | 9 | 137 | 14 |
| Persönliche Checks, AURORA und Suchflug mit Rückrufen, je zwei Sprachen und zwei Starts | 12 | 1 662 | 274 |
| Grafikausgabe aus dem entpackten ZIP | 35 | 7 695 | 1 102 |
| Signaltest und Vollgas-Finale in Echtzeit aus dem ZIP | 2 | 8 | 3 |

Mit der unveränderten 2.5.0 entstanden neun Teststände für Sprint, FLUX Run, Endlos, Fachspiele, Prüfungstraining, Wiederholungen, Anzeige, Sprachwahl und Dauerflug. Die neun vorbereitenden Läufe der alten Version sind in der Summe nicht enthalten. Die sechs Dateien [Laufwerk](sprint/laufwerk.gd), [Kurs](sprint/kurs.gd), [Jagd](flux/jagd.gd), [Strecken](flux/strecken.gd), [Reaktion](flux/reaktion.gd) und [Echo](flux/echo.gd) stimmen Byte für Byte mit dem Git-Stand `10a9dec7` überein.

## Quellprojekt und Lernlogik

Die Hauptserie umfasste zusätzlich **55 Läufe ohne Grafik** im Quellprojekt. Ein gesonderter [Installationstest](tests/install_tests.gd) prüfte die aktuelle EXE und das ZIP mit 58 erfolgreichen Prüfungen in einem Testordner. Es wurde kein privates Release installiert oder veröffentlicht. Die Schreibhilfe lief mit simulierten Antworten. Es gab keine kostenpflichtige Modellanfrage.

- [Persönliche Checks](tests/checks_tests.gd) und [Aufgabenbank](tests/check_bank_tests.gd) prüften unter anderem die getrennten ersten Antworten und Begründungen, neue Aufgaben nach 7, 30 und 90 Tagen, Unterbrechungen, überfällige Termine und den Ausschluss unterstützter Versuche. Die Layoutprüfung der Checks und der deutschen Grammatik durchlief je Sprache 993 Ansichten mit 5 545 Bedienelementen.
- [Alltagseinsätze](tests/fieldwork_tests.gd) durchliefen je Sprache 214 Ansichten mit 1 208 Bedienelementen. Geprüft wurden die Auswahl zweier Belege, die veränderte Situation und der freiwillige Bericht am Folgetag.
- [Tempo](tests/pace_tests.gd) prüfte die Schwelle für eine kürzere Frist, den Ausgleich nach einem Fehler und die Trennung von festen und adaptiven Rekorden. [Signaltest](tests/signal_tests.gd) und [Relay](tests/relay_tests.gd) liefen ebenfalls fehlerfrei. Die Tests messen das Verhalten der Software. Ein Lernzuwachs oder ein Sprachniveau lässt sich daraus nicht ableiten.
- Im Signaltest mit echter Uhr lieferten programmierte Tasteneingaben mit 240 ms Verzögerung nach acht Proberunden 47 richtige Antworten und einen absichtlich falschen Tastendruck. Drei unterbrochene Signale wurden ersetzt. Der Median der richtigen Antworten lag bei 241 ms. Das ist eine Kontrolle der Zeitmessung und kein persönlicher Ausgangswert.

## AURORA, Grafik und Ton

- Beim [Vollgas-Finale](flux/probe.gd) in 4K mit 120 Bildern pro Sekunde als Obergrenze erreichte der programmierte Läufer drei Kronen ohne Treffer. Von 8 651 gemessenen Bildabständen lag der Median bei 8,34 ms, das 95. Perzentil bei 8,39 ms und das 99. bei 8,43 ms.
- Die [Flugsimulation](tests/aurora_tests.gd) erzeugte 500 Strecken. Ein programmierter Pilot erreichte mit den normalen Links- und Rechtsbefehlen alle 500 Ziele. Ohne Lenken gelangen 26 Ankünfte und kein später Sturmflug. Wie schwer sich das für Menschen anfühlt, muss im Spiel erprobt werden.
- Die Tests umfassten 23 040 [Rechenaufgaben](tests/aurora_numbers_tests.gd), 5 120 Ziehungen aus 20 [Suchgeschichten](tests/aurora_contacts_tests.gd) und 10 240 [Messaufgaben](tests/aurora_readings_tests.gd). Das sind erzeugte Varianten. Die [Oberflächenprüfung](tests/aurora_layout_tests.gd) erfasste je Sprache 1 461 Ansichten mit 7 287 Bedienelementen.
- Für die [Rückrufe](tests/returns_tests.gd) gab es 15 221 Prüfungen über 140 Sternkarten, 800 Aufgabenteile und alle 116 Ausgangsfälle. Dazu gehörten das Wiederöffnen des ursprünglichen Lösungswegs, Korrekturen und die Freischaltung von [Comet](../Comet.png). Eigene Tests deckten 23 040 [Rechenvarianten](tests/return_numbers_tests.gd), 7 680 [Messvarianten](tests/return_beacon_tests.gd), 240 Namensfolgen und je 24 Funkaufträge für [Deutsch](tests/return_german_tests.gd) sowie [Englisch und Lettisch](tests/return_radio_tests.gd) ab.
- Die [Sternkarten und Rückrufe](tests/return_layout_tests.gd) durchliefen je Sprache 1 733 Ansichten mit 8 909 Bedienelementen. Für den [Eingabetest](tests/return_keys_tests.gd) gingen je Sprache 265 programmierte Tastenanschläge direkt an die Bedienoberfläche. Geprüft wurden unter anderem Umlaute, lettische Buchstaben, Dezimalkommas, die Rücktaste und Eingaben, die mit der richtigen Zahl beginnen.
- [Echtzeitprobe](tests/aurora_profile.gd) bei 3 840 × 2 160, 3D-Skalierung 1, ohne VSync und ohne Bildbegrenzung. In einem Flug mit Lenkhilfe und eingebettetem Fenster ergaben 3 749 Bildabstände nach der ersten halben Sekunde einen Median von 4,219 ms. Das 95. Perzentil lag bei 4,271 ms, das 99. bei 4,345 ms. Die Werte hängen von Rechner und Szene ab und messen keine Eingabeverzögerung am Monitor.
- Nach dem 4., 16. und 32. Hangarbesuch meldete die Engine am Startbild jeweils 121 Knoten, 225 Ressourcen, null verwaiste Knoten und 561 857 563 Byte Texturspeicher. Nach dem 4., 8. und 16. erneuten Start eines Fluges lagen die drei Zähler gleich und der Texturspeicher stabil bei 572 348 779 Byte. Das ist nur der von Godot erfasste Texturspeicher.
- Bei der [Pixelprüfung](tests/anzeige_tests.gd) blieben alle 959 Kanten des Testmusters in der Menüebene erhalten. In der 3D-Ebene entsprachen die Kanten der gewählten Auflösung von 720p bis zur nativen Ausgabe. Der [Jahreszeitentest](tests/season_tests.gd) bestätigte den freien Blickbereich in der Mitte.
- Der Suchflug im Video zeigt eine zusammenhängende Lieferung mit [programmierten Tasteneingaben](tests/aurora_film.gd) im echten Spiel. Die Aufzeichnung entstand getrennt von der Echtzeitprobe bei festen 60 Bildern pro Sekunde. Alle 2 140 Bilder und die Stereotonspur des MP4 wurden nach der Umwandlung vollständig dekodiert.

## Lokale Dateien

| Datei | Byte | SHA-256 |
| --- | ---: | --- |
| FLUX-2.6.0.exe | 161 173 704 | `2dd6bbaf25e70651f30090beb10629a2958b03de443b2c0f4dc81d4f9caa4f43` |
| FLUX-Freunde-2.6.0.zip | 92 044 359 | `7a31a9e46ace45d84785578e2ea82b3f240f1afb1ab565e3f55fa71a8a59d9ff` |
| FLUX-Aurora.mp4 | 96 059 754 | `9c0fc3a2951b5f88cd041dd5eb1e5990159549d944c882a7f3b1a0a6d75d18ab` |

Das ZIP enthält genau eine `FLUX.exe`, deren Prüfsumme der Einzeldatei entspricht. Die lokalen Verknüpfungen starten die EXE mit `-- --aurora`, `-- --german-grammar` oder `-- --flux-endless`. Die Prüfsummen von EXE und ZIP der Ausgabe 2.5.0 sind unverändert.

## Neue Tests wiederholen

Im Projektordner mit Godot 4.5.1 starten. Für eine Fortsetzung mit `--weiter` zunächst den gleichen Test ohne diesen Schalter ausführen. Für Englisch in beiden Aufrufen nach dem Trenner `--` zusätzlich `--english` angeben. Die letzten drei Beispiele benötigen ein Grafikgerät.

```powershell
godot --headless --path . --script res://tests/pace_tests.gd -- --testlauf
godot --headless --path . --script res://tests/checks_tests.gd -- --testlauf
godot --headless --path . --script res://tests/fieldwork_tests.gd -- --testlauf
godot --headless --path . --script res://tests/aurora_tests.gd -- --testlauf
godot --headless --path . --script res://tests/aurora_search_tests.gd -- --testlauf
godot --headless --path . --script res://tests/returns_tests.gd -- --testlauf
godot --headless --path . --script res://tests/return_keys_tests.gd -- --testlauf
godot --headless --path . --script res://tests/return_layout_tests.gd -- --testlauf --english
godot --headless --path . -- --testlauf --checks
godot --headless --path . -- --testlauf --checks --weiter
godot --headless --path . -- --testlauf --aurora-test
godot --headless --path . -- --testlauf --aurora-test --weiter
godot --headless --path . -- --testlauf --aurora-test --hunt
godot --headless --path . -- --testlauf --aurora-test --hunt --weiter
godot --path . --resolution 3840x2160 --disable-vsync --script res://tests/aurora_profile.gd -- --testlauf --uhd --english
godot --path . --script res://tests/anzeige_tests.gd -- --testlauf
godot --path . --script res://tests/season_tests.gd -- --testlauf
```

---

# FLUX · Test der lokalen Windows-Ausgabe 2.5.0

Am 13. Dezember 2026 unter Windows x86-64 mit Godot 4.5.1 Standard, OpenGL-Kompatibilitätsrenderer und NVIDIA GeForce RTX 5070 geprüft. Die Datei enthält die Spieldaten und ist nicht digital signiert. Alle unten aufgeführten Programmprüfungen liefen mit eigenen Testständen.

## Ergebnis

**129 Programmläufe der endgültigen Windows-Fassung bestanden.** Die Texte endeten jeweils mit `ENDE  0`. In den zugehörigen Diagnoseausgaben gab es keine Skriptfehler oder Warnungen. Die Tastaturprüfung zählte 42 387 Bedienelemente in 6 747 Ansichten, einschließlich Wiederholungen. Neun Läufe bestätigten 3 840 × 2 160 Pixel.

| Gruppe | Läufe | Bedienelemente | Ansichten |
| --- | ---: | ---: | ---: |
| Deutsch, ohne Grafik | 44 | 12 427 | 1 804 |
| Englisch, ohne Grafik | 40 | 13 199 | 1 871 |
| Aus dem entpackten ZIP mit Grafikausgabe | 27 | 6 456 | 915 |
| Echtzeit mit simulierten Eingaben | 2 | 38 | 9 |
| Missionen, Zeiterfassung und Vollgas-Vorbereitung | 7 | 10 138 | 2 134 |
| Spielstände aus 2.4.0 in 2.5.0 fortgesetzt | 9 | 129 | 14 |

Für den Versionswechsel legte die unveränderte 2.4.0 neun Teststände an. Sprint, normale Strecke, Endlos, Fachspiele, Prüfungstraining, Wiederholungen, Anzeige, Sprachwahl und Dauerflug wurden in 2.5.0 fortgesetzt. Die neun vorbereitenden Läufe der alten Version sind in der Summe nicht enthalten. Beim Entwicklungstest wurde einmal nur der zweite Tag eines bereits abgeschlossenen Szenarios gestartet. Die erwarteten offenen Aufgaben fehlten. Mit einer neuen Testfolge aus Erstlauf und genau einer Fortsetzung ließ sich das Speichern in beiden Sprachen bestätigen.

## Bewegung, Wetter und Bildausgabe

- Die Dateien für Laufbewegung, Sprintkurs, Steuerung des freien Laufs, feste Strecken, Reaktionsauswertung und Geist stimmen mit dem Ausgangsstand `10a9dec` überein. Die [Physikprüfung](tests/physik_tests.gd) erfasste 2 160 Abschnitte mit 8 640 Hindernissen bei 20, 30, 60 und 120 Bildern pro Sekunde.
- Der [Endlostest](tests/ausdauer_tests.gd) fand 2 000 unterschiedliche Folgen in 2 000 Starts. Das ist eine Stichprobe. Erneute Teilfolgen bleiben bei endlicher Auswahl möglich. Im lokalen Grafiktest blieben nach 200 Neustarts 992 Knoten, 188 Ressourcen und null verwaiste Knoten. Die erfassten Texturen belegten dabei etwa 177 MiB. Das ist keine Messung des gesamten RAM- oder VRAM-Verbrauchs.
- Aufnahmen in Fjord, Caldera und Wien überprüften Landschaften, Beleuchtung, Hindernisse und Gegner. Der [Wettertest](tests/season_tests.gd) verglich die Partikel bei feststehender Kamera in allen vier Jahreszeiten mit der jeweils ausgeschalteten Ebene. Im zentralen Prüffeld von rund 260 × 210 Pixeln bei 1 600 × 900 gab es keine Abweichung über 0,06 je Farbkanal. Im Randbereich waren Änderungen sichtbar. Diese Stichprobe belegt keine freie Sicht in jeder Spielsituation.
- Ein Testbild bei 3 840 × 2 160 bestätigte getrennte Auflösungen für Text und 3D bei Nativ, 2160p, 1440p, 1080p, 900p und 720p. Die mitgelieferten Menüillustrationen besitzen eine feste Auflösung.
- Der Echtzeittest im Sprint lief 65,08 Sekunden bei 1 600 × 900, mit fünf gelösten Toren. Der Median der Bildzeiten lag bei 8,33 ms, das 95. Perzentil bei 8,38 ms. Auf der sechsten Vollgasstrecke bei 3 840 × 2 160 waren es 8,34 und 8,37 ms. Der simulierte Lauf erreichte das Ziel in 72,582 Sekunden mit neun Kontern und 66 ausgewichenen Gegnern. Die Ergebnisse stammen aus eingebetteten Testfenstern mit automatischen Eingaben und abgeschalteter Audioausgabe. Sie messen weder die Zeit von der Tastatur bis zum Monitor noch eine menschliche Reaktionsgeschwindigkeit.

## Lernfunktionen

- [Rechenspiele](tests/rechnen_tests.gd) prüften 776 Runden einschließlich 720 Rush-Aufgaben über 24 Themen- und Stufenkombinationen. [Relay](tests/relay_tests.gd) prüfte 21 600 Aufgaben. Der Exporttest bestätigte die Übergabe der nächsten Formel im selben Eingabeereignis, einschließlich der Rücknahme beim Weitertippen einer passenden Anfangsziffer.
- Die [Übungstests](tests/lab_tests.gd) führten 57 726 Prüfbedingungen aus. Darunter waren 3 000 unterschiedliche Tagesrätsel mit allen sechs Stationsfolgen vor und nach der Meldung. Die übrigen Prüfungen betreffen Übergaben, geänderte Werte, Entscheidungspaare, lettische Sätze und Schreibaufgaben sowie spätere Abrufe.
- Der [Layouttest](tests/lab_layout_tests.gd) prüfte pro Sprache 486 Zustände und 3 742 Bedienelemente mit allen 80 lettischen Sätzen, zehn Schreibthemen und 24 Entscheidungsfällen. Es gab keine gemeldeten Überläufe oder fehlenden Tab-Ziele. Diese Quelltests sind in der obigen Summe für die Windows-EXE nicht enthalten.
- [Übungsdurchlauf](learning/lab_probe.gd) und [Prüfungstraining](learning/studio_probe.gd) prüften angefangene Antworten, Hilfen, eigene Beobachtungen, freiwillig gespeicherte Texte und getrennte Fortschrittsanzeigen. Das ist eine technische und inhaltliche Plausibilitätsprüfung. Ein unabhängiges lettisches Lektorat, ein Test mit Lernenden und ein Nachweis von Lerngewinnen stehen aus.

## Netzfunktionen und Grenzen

- Der [Installationstest](tests/install_tests.gd) bestand 58 Prüfungen mit der tatsächlichen EXE und dem ZIP in einem Testordner. Größen- und Hashfehler, zusätzliche Archiveinträge, andere Quellen, manipulierte Zieldateien und ein Rücksprung zur Ausgangsversion wurden geprüft.
- Die [öffentliche Netzprobe](tests/updates_tests.gd) las über HTTPS die Metadaten von GitHub CLI und eine kleine Prüfsummenliste. Beide Anfragen endeten mit HTTP 200. Private Abrufe, Weiterleitungen, Fehler und Versionsvergleiche liefen mit Testantworten. Es wurde kein privates Release installiert oder veröffentlicht.
- Der Test für Schreibhilfe verwendete erfundene Antworten und keine kostenpflichtige Anfrage. Er prüfte den ausgewählten Text, Abbruch, fehlerhafte Zugänge, fremde Zitate und die Rückkehr zum unveränderten Entwurf. Die Qualität echter Modellantworten ist offen.

## Lokale Dateien

| Datei | Byte | SHA-256 |
| --- | ---: | --- |
| FLUX-2.5.0.exe | 160 316 104 | `b9692c456ca4679062a416587d3bf61b66b098c7da905734ae7126d1c27fae43` |
| FLUX-Freunde-2.5.0.zip | 91 612 948 | `a907b5b68cc9b7f81af6a4f5181079bb9b201f5268d044fb88178ee2e2e0e63c` |

Das Archiv enthält genau eine `FLUX.exe`, deren SHA-256 mit der Einzeldatei übereinstimmt. Die Werte beziehen sich auf die konkrete lokale Ausgabe. Bei einem neuen Export können sie abweichen.

## Tests wiederholen

Mit Godot im Projektordner starten. Die Tests schreiben isolierte Stände in den Ordner `work` zwei Ebenen über dem Projekt. Für die EXE liegt der Ordner eine Ebene über dem EXE-Verzeichnis. Vor einem Durchlauf mit `--weiter` immer den zugehörigen Erstlauf im gleichen Testverzeichnis mit gleicher Sprache durchführen. Für Englisch nach dem Trenner `--` bei beiden Läufen zusätzlich `--english` angeben.

```powershell
godot --headless --path . --script res://tests/lab_tests.gd -- --testlauf
godot --headless --path . --script res://tests/lab_layout_tests.gd -- --testlauf
godot --headless --path . --script res://tests/lab_layout_tests.gd -- --testlauf --english
godot --path . --script res://tests/season_tests.gd -- --testlauf
godot --headless --path . --script res://tests/relay_tests.gd -- --testlauf
godot --headless --path . --script res://tests/ausdauer_tests.gd -- --testlauf
godot --headless --path . -- --testlauf --lab
godot --headless --path . -- --testlauf --lab --weiter
godot --headless --path . -- --testlauf --fachspiele --relay
godot --headless --path . -- --testlauf --fachspiele --relay --weiter
godot --headless --path . -- --testlauf --flux-test --foes
godot --headless --path . -- --testlauf --flux-test --foes --weiter
godot --path . --script res://tests/surfaces.gd -- --testlauf --fjord --winter --uhd --all
```

---

# Aufstieg · Wien 2091 · Test der Windows-Ausgabe 2.4.0

Am 12. Dezember 2026 unter Windows mit Godot 4.5.1 und dem Kompatibilitätsrenderer geprüft. Die Ausgabe für Windows x86-64 enthält ihre Spieldaten und ist nicht digital signiert. Alle Durchläufe verwendeten separate Testprofile. Die bereits laufende ältere Ausgabe und der persönliche Lernstand blieben unangetastet.

## Freigabe 2.4.0

**113 Durchläufe mit der endgültigen Windows-Datei bestanden.** Keine fehlgeschlagenen Prüfbedingungen, Skriptfehler oder Warnungen in diesen Protokollen. Die Tastaturnavigation wurde mit 65 069 Bedienelementen in 14 526 Ansichten abgeglichen. Die Zahlen enthalten Wiederholungen in verschiedenen Sprachen, Auflösungen und Zuständen.

| Gruppe | Läufe | Bedienelemente | Ansichten |
|---|---:|---:|---:|
| Teststände aus 2.3.2 | 10 | 222 | 27 |
| Deutsche Grundfunktionen | 33 | 11 948 | 3 262 |
| Englische Grundfunktionen | 33 | 11 949 | 3 262 |
| Sprachwechsel, Lernfortschritt, Stoff, Prüfungstraining, Tastatur | 16 | 25 995 | 4 282 |
| Aus dem Freunde-Archiv entpackte Datei | 18 | 14 920 | 3 682 |
| Echtzeit mit simulierten Eingaben | 3 | 35 | 11 |

Nach der Ablage der EXE unter dem endgültigen Namen bestanden drei weitere Starts mit dem englischen Startmenü, dem Sprachwechsel und der Wiederaufnahme. Sie umfassen 311 Bedienelemente in 27 Ansichten und sind in den 113 Läufen oben nicht mitgezählt.

Die 18 Archivtests liefen aus einem Pfad mit Leerzeichen und Umlaut. Das ZIP enthält nur `Aufstieg.exe`. Die entpackte Datei stimmt mit der eigenständigen EXE überein. Auflösungen von 960 × 540, 1 280 × 720, 1 680 × 1 050, 1 920 × 1 080 und 3 840 × 2 160 wurden in Fensterläufen außerhalb der benutzten Desktopfläche geprüft. Einige Tests arbeiteten ohne Grafikausgabe. Ausgewählte Aufnahmen wurden zusätzlich auf Lesbarkeit überprüft.

| Datei | Größe in Byte | SHA-256 |
|---|---:|---|
| [Aufstieg-2.4.0.exe](https://github.com/janovsk1s/Aufstieg/releases/download/v2.4.0/Aufstieg-2.4.0.exe) | 118 794 536 | `7EA076E1A9E4265461DA9B015476D5CD41251F8E68D10001F3187E6466505732` |
| [Aufstieg-Freunde.zip](https://github.com/janovsk1s/Aufstieg/releases/download/v2.4.0/Aufstieg-Freunde.zip) | 55 157 925 | `0BAD385E6230F9E5DE0E251C90E9778693C61A0327127F7F1E1D111F5D9AC483` |

## Was geprüft wurde

- **Sprache und Übernahme.** Der [Sprachtest](probe_language.gd) prüfte die F2-Taste, die Schaltfläche, Namenskürzel und den Neustart. 4 068 Prüfungen im ersten Prozess und 16 nach erneutem Start. Alle 34 Mathemissionen, die englischen Abrufe, 51 Praxispaare und 936 Antwortanordnungen einschließlich älterer Texte wurden abgeglichen. Das Ändern der Sprache bewahrte Eingabefelder, Notizen und laufende Aufgaben. Für die Übernahme aus 2.3.2 dienten die zehn Gruppen Stadt, Sprint, Dauerlauf, Dauerflug, Zeituhr, FLUX, FLUX Endlos, Minutenflug, Anzeige und Wechsel zwischen Fachspielen.
- **Heute und späterer Abruf.** Der [Lerntest](learning/probe.gd) erzeugte fällige Fälle mit simulierten Tagen. Die erste Begegnung mit der zweiten Aufgabe, eine Ansicht der Lösung oder eine sofortige Korrektur steigerten den späteren Trefferstand nicht. Eine gespeicherte Herleitung blieb beim Neustart erhalten. Ein späterer Test begann ohne Text. Zusätzlich geprüft wurden Budget, fehlerhaftes Datum, Handbuchfrist und getrennte Zeitvergleiche. Der Test wechselte zwischen Ergebnissen, Torverlauf, Neuversuch und dem Lernplan.
- **Sprint und Rechenfehler.** 324 Aufgaben, 166 mit getippter Zahl, 648 Hinweise, 332 zahlenmäßig gleichwertige Eingaben und 972 Rückmeldungen. Alle 77 Themen kamen im Auswahltest vor. Der [Banktest](tests/bank_tests.gd) kontrollierte unter anderem die 37 geänderten Fragen in neuen und alten Spielständen. Der richtige Zahlenwert liegt 54-mal unten, 55-mal in der Mitte und 57-mal oben. Im [Test neuer Rechnungen](tests/gate_practice_tests.gd) bestanden 59 192 Prüfungen mit 10 500 Parametersätzen. Die 30 Methoden für 35 Tore haben je zwei Kontexte. Die Generierung vermeidet den alten Zahlenwert und die letzten drei Zielzahlen derselben Methode. Die Übung ließ im Lauf gespeicherte Punkte, Antworten und Wiederholungen unverändert.
- **Prüfungstraining.** Die [Übungstests](learning/studio_probe.gd) behandelten 35 Matheaufgaben, die zehn englischen Themen, 45 BWRW-Fälle und vier Deutschpakete. Geprüft wurden Eingabe und Abgabe, Sprachhilfe, Markierung auf dem Koordinatengitter, zufällige Anordnung, Zeitmessung, Entwürfe, Vergleich und Wiederaufnahme. Der [Alltagscheck](tests/mixed_tests.gd) hatte 2 646 Parameterkombinationen und 1 200 Testserien. Die offenen Antworten führen zu keiner automatischen Prüfungsnote.
- **Fälle, Praxis und Prüfsaal.** In jeder Sprache wurden alle 77 Missionen mit 462 protokollierten Schritten, die 93 Planfelder und 186 Praxisaufgaben mit 108 Zahleneingaben und 78 offenen Antworten bearbeitet. Der Prüfsaal lehnte einen Mathesatz vor Mai 2024 ab. Geprüft wurden drei unterschiedliche gültige Protokolle und die Regeln für das Deutschraster mit zwei Texten, acht Einträgen und dem möglichen Sprachausgleich.
- **Kopfrechnen und Werkstatt.** Die Tests prüften die Erhaltung der Rechenart nach Fehlern, Abruf an späteren Tagen, das Hilfeangebot, Eingabegrenzen und den Vorrang der Trefferquote. Beim ersten englischen Test der Flugstatistik suchte das Prüfsystem noch nach deutschen Wörtern. Die Prüferwartung wurde an die Sprache angepasst und um schnellere Zeiten bei weniger Treffern sowie verlangsamte Antworten ergänzt. Der abschließende Lauf bestand in beiden Sprachen.
- **FLUX und Bewegung.** Die 16 zu Beginn der Lernüberarbeitung erfassten Dateien für Bewegung, Strecken, Gegner und Reaktionslogik hatten danach dieselben Prüfsummen. Gegenüber 2.3.2 betrafen die Änderungen an fünf dieser Dateien ausschließlich sprachabhängige Schilder, Texte und die Zeitdarstellung. In beiden Tempostufen gelangen 18 von 18 Medaillen. Der simulierte Endloslauf erreichte 32 000 m und Welle 92 mit 833 von 833 gewerteten Reaktionen.
- **Echtzeit.** Das über die Engine gesteuerte FLUX-Finale bei 3 840 × 2 160 mit Vollgas verzeichnete 9 Konter und 66 Ausweichmanöver, keine Kollision und eine Zielzeit von 72 583 ms. Bei maximal 120 Bildern pro Sekunde betrug der Median der gemessenen Bildabstände 8,33 ms. Im englischen Sprint bei 1 280 × 720 waren es ebenfalls 8,33 ms, alle fünf Tore wurden gelöst. Diese Einzelmessungen auf einer RTX 5070 beschreiben Bildabstände, keine physische Reaktionslatenz.
- **Signaltest.** Die [Logiktests](tests/signal_tests.gd) prüften unter anderem Wartezeiten, gleichmäßige Verteilung, gehaltene Tasten, Unterbrechungen, falsche Eingaben und Zeitüberschreitungen. Der Echtzeitlauf löste über die Engine nach der Bildausgabe 47 richtige und eine absichtlich falsche Reaktion aus. Das Ergebnis enthielt genau diese 48 Messungen. Der Median von 241 ms entspricht der programmierten Eingabe ab 240 ms und ist kein Messwert einer Person.

## Wiederholen und Grenzen

Die zusätzlichen 32 Prüfläufe mit GDScript und eine Prüfung der Skalierung mit sichtbarer Grafikausgabe bestanden ebenfalls. Für die gezielten Logiktests im Projektmodus zum Beispiel `godot --headless --path . --script res://tests/gate_practice_tests.gd -- --testlauf` verwenden. Die Skripte für Signaltest, Wiederholung, Alltagscheck und Fragenbank folgen demselben Muster. Der Anzeigetest benötigt eine echte Grafikausgabe.

Für die Windows-Läufe `Aufstieg-2.4.0.exe -- --testlauf` verwenden. Die Gruppen aus dem unten dokumentierten früheren Test bleiben verfügbar. Neu sind `--language`, `--learning` und `--studio`, jeweils anschließend nochmals mit `--weiter`. `--english` schaltet die Testgruppe auf Englisch und trennt ihre Dateien mit dem Präfix `en-probe-`. Der Sprachwechseltest beginnt ohne diesen Schalter. `--learning --real-keys` prüft die tatsächliche Weitergabe simulierter Eingaben nach dem Bildaufbau. Alle diese Schalter gehören hinter `-- --testlauf`. Ein beschreibbares Verzeichnis `work` eine Ebene über dem EXE-Ordner ist für diese Tests vorgesehen.

Die fachliche Durchsicht der vier neuen Aufgabenbanken, die Tests gegen hinterlegte Lösungen und die automatisierten Rechenkontrollen ersetzen keine Untersuchung mit Lernenden. Kein Test belegt einen realen Lernzuwachs, eine erreichbare Note, die Wirkung der 3D-Szene oder die körperliche Eingabeverzögerung. Siehe [Forschungsbericht](../Learning-review.md) und [Lernprinzipien](Lernprinzipien.md).

---

## Historisches Prüfprotokoll der Windows-Ausgabe 2.3.2

Die folgenden Angaben und Prüfsummen beziehen sich auf die frühere Fassung. Der oben verlinkte Download enthält 2.4.0.

Am 12. Dezember 2026 unter Windows mit der Godot-4.5.1-Laufzeit geprüft. Die eigenständige 64-Bit-EXE enthält ihre Spieldaten. Sie ist nicht digital signiert. Alle Tests arbeiteten mit getrennten lokalen Spielständen. Der normale Lernstand und die persönlichen Prüfungsprotokolle wurden dafür nicht verwendet.

## Freigabe

Alle **102 Durchläufe** der Windows-Ausgabe endeten mit Status 0. Die ersten 58 umfassten 39 Funktionsprüfungen und 19 Übernahmetests mit den Versionen 1.0, 2.0, 2.1, 2.2, 2.3.0 und 2.3.1. Hinzu kamen 41 Läufe mit der entpackten Kopie und drei Echtzeitläufe. Die Protokolle enthalten keine fehlgeschlagenen Prüfbedingungen, Warnungen oder Skriptfehler.

Die [Prüfung der Tab-Reihenfolge](probe.gd) verglich die interaktiven Elemente mit den über die Tastatur erreichbaren Zielen. In den ersten 58 Läufen wurden 22 896 Bedienelemente in 5 097 Bildschirmzuständen geprüft. Das sind Beobachtungen mit Wiederholungen, etwa bei neuen Aufgaben im selben Menü.

| Bereich | Geprüftes Verhalten |
|---|---|
| Einstieg und Fortsetzen | Die Fassungen 1.0 und 2.0 erzeugten separate Testspielstände. Aus 1.0 blieben Entwürfe, Prüfprotokoll, Wochenstunden, Post und Ladenerfolg erhalten. Ein Rivale konnte an einem späteren simulierten Tag besiegt werden. Aus 2.0 wurden ein Sprint, ein Minutenrennen und vier zurückgelegte Entwürfe wieder aufgenommen. |
| [Nur Tastatur](probe_tasten.gd) | 959 Tastendrücke über den Eingabekanal der Engine in 28 Ansichten. Der Test erreichte 505 aktive Bedienelemente. Geprüft wurden auch Shift + Tab, Pfeile, Regler, das Scrollen zu verdeckten Zeilen, Pausendialoge, mehrzeiliger Text mit „qwe flux“, fünf Tore mit Q / W / E und die getrennte Eingabe von Zahlen. |
| [FLUX](flux/probe.gd) | Im Normaltempo 732 Tastendrücke in 59 Ansichten, mit Vollgas 725 in 60 Ansichten. Beide Läufe prüften den geheimen Einstieg, eine Niederlage, Pause, Neustart, sechs Siege, 18 Medaillen, Moduswechsel, zwei Kürzel und den Geist des Rekords. Ein neuer Prozess lud jeweils die richtige Tempostufe. Eine angefangene Rechenantwort blieb erhalten. |
| Zeit pro Aufgabe | 7 200 simulierte Sekunden Pause veränderten die aktive Zeit nicht. Ein großer Zeitsprung stoppte beim vorgegebenen Ziel. Enter im Moment des Stopps schickte keinen Text ab. Die Rückkehr stellte den Eingabefokus wieder her. Eine korrigierte erste Fehlantwort blieb als Fehler erkennbar. Nachzeit änderte das ursprüngliche Ziel nicht. |
| Zurücklegen | Ein neuer Prozess nahm vier unterschiedlich weit bearbeitete Entwürfe wieder auf. Geprüft wurden ein deutscher Text, ein Handelstag, ein englisches Gespräch und eine Ausgabe der Zeitung. Eine offene Zeitentscheidung und der eingegebene Text blieben erhalten. |
| Ringflug | Aufwärmen, Countdown, Vorzeichen, Ziffernblock, Eingabefeld, rechnerische Fehler, Zeitablauf, Rekord, neue Zahlen im Nachtraining und ein gespeicherter Flug wurden überprüft. Zwölf simulierte Durchgänge prüften das Gruppieren nach Thema, Zeitmodus und Stufe. |
| Rechenweg und Anwendung | Die fotografierte Steigung mit Δy = −3, Δx = 3 und der falschen Antwort 1 wurde nachgestellt. W öffnete die Wertetabelle und das Steigungsdreieck, A eine neue Aufgabe mit Wasser im Tank. Freie Eingabe, Q/W/E, Korrektur, Ergebnisliste und Nachtraining wurden getrennt geprüft. Bei allen 42 Gruppen wurden angezeigte Formel, Lösungsweg und Bedienung beim Übergang zur nächsten Aufgabe kontrolliert. |
| Automatische Eingabe | Richtige Zahlen einschließlich Vorzeichen und Kommazahlen lösen nach einer kurzen Schreibpause aus. In den schnellen Spielen sind es 220 ms, in der Praxisprobe 450 ms. Zügig eingegebene 95, 145, 0,5 und 35 zählten nicht als 9, 14, 0 bzw. 3. Ein korrekter Treffer 35 ms vor Ablauf blieb gültig. Ein bereits vollständig im alten Minutenrennen gespeichertes Ergebnis wurde nach dem Öffnen genau einmal zu seiner ursprünglichen Zeit gewertet. |
| Dauerflug | Der Test erreichte in drei Zehnergruppen 24 gewertete Ringe mit 22 Treffern. Der neue Prozess lud die angefangene Eingabe mit Minuszeichen, das Zeitkonto und den bisherigen Stand. Geprüft wurden das Auswerten, die letzten zehn Ringe und die Erklärungen. |
| Eine Minute | Ein Treffer nach 1,75 s sparte 4,25 s. Der nächste Ring begann mit 10,25 s. Beim Neustart blieben Zeitguthaben, drei aktive Sekunden und die getippte Zahl erhalten. Eine falsche Antwort sparte keine Zeit. Ein Timeout verbrauchte das beanspruchte Guthaben. |
| Ruhiger Himmel | Während der Eingabe blieben Kamera, Hintergrund und Ziel unbewegt. F blendete die räumliche Szene ohne Verlust der Eingabe oder Zeit aus. Das nächste Fach behielt seinen eigenen Hintergrund. Ein simuliertes Verlassen des Fensters pausierte den Flug. Aus 4 200 generierten Formeln wurde die breiteste in jeder der 42 Kombinationen aus Thema, Stufe und Variante dargestellt und auf einzeilige Passung geprüft. |
| Sprint | Start, Wechsel der Spur, Sprung, Rutschen, Boost, Rivalenrennen, Zahlen, Auswahltore, Markierung als geraten, Auslassen, Pause und Rückkehr. 324 Aufgaben mit je drei Rückmeldesituationen wurden auf Textüberlauf geprüft. |
| [Praxisprobe](probe_praxis.gd) | P öffnete die Stoffliste, Q / W / E / R wechselten das Fach. Alle 93 Aufgabenpaare mit Tastatur durchlaufen. 108 Zahleneingaben mit zusätzlicher Ziffer und Korrektur, 78 offene Antworten, F6 für manuelle Zahlenabgabe, Stoppuhr, Muster, Merken, Übernahme in den Dauerlauf und Rückkehr zur richtigen Zeile. Die Hörübung trennte Ansage und Auftrag und zeigte den Text beim Vergleich. Fürs Öffnen der Lösung gab es kein Siegel. |
| Lernlogik | 166 von 324 Aufgaben mit direkter Zahleneingabe. 648 Hinweise zu falschen Auswahlmöglichkeiten, davon 332 auch für entsprechende Zahleneingaben überprüft. Der Layouttest deckte 972 Rückmeldungen ab. 1 125 simulierte Torentscheidungen erreichten alle 77 Themen. Die Testtage prüften die Stufen 1, 3, 7, 14 und 30 Tage. Der Sprint vergab keine Stadtsiegel oder Prüfungsnachweise. |
| Dauerlauf | Dreizehn Tore in drei Runden, zwei unabhängige Zwischenstände für Sprint und Dauerlauf. Geprüft wurden das Fortsetzen einer negativen Dezimalzahl, „Nur Bekanntes“, Zeitprofil, Raten, Überspringen, Auswertung und die Rückkehr zur Antwort. |
| FLUX Endlos | Eine Simulation erreichte 32 000 Meter und Welle 92 ohne Kollision. Die 833 gewerteten Angriffe wurden mit der ersten Reaktion bestanden. Die Strecke hielt maximal 58 Elemente im aktiven Bereich. Kürzel und getrennte Bestweiten blieben beim Neustart erhalten. |
| Bild und Updates | Fensterwahl, Kantenglättung und Schärfung blieben nach Neustart erhalten. Der Updater kontaktierte beim Start keinen Server. Lokale Daten prüften ungültige Adressen, veraltete oder instabile Versionen, fehlende Prüfsummen, 404, ungültiges JSON, falsche Inhalte gleicher Länge und einen verifizierten Testdownload. |
| Fachspiele | 54 Korrekturen in 18 Ausgaben. Zwölf Anrufe mit 48 Rückfragen und zwölf Abschlusssätzen. Beim Handel wurden alle drei Standorte mit 128, 128 bzw. 130 Verkäufen und 444, 444 bzw. 450 € Endkasse sowie ein Verlustfall getestet. |
| Navigation | Zwölf Wege durch die Spiele. Die vier Fachspiele und ein angefangener Sprint wurden in einem getrennten Prozess wieder aufgerufen. |
| Stadt und Plan | 77 Fälle, je ein Fehlversuch mit Hilfe, Transfer und zwei Abrufe an späteren Testtagen. 462 protokollierte Schritte und 93 Planfelder. Getrennte Prüfung von Datenvalidierung, Selbstauskunft, Rückmeldung und Freischaltungen. |
| Prüfsaal | Getrennte Nachweise, drei simulierte Protokolle mit ausreichender Reserve, ein negativer Matheversuch und mündliche Proben mit zu kurzer Sprechzeit. Mehrfach benutzte Klausurkennungen wurden gesperrt. Keine echten Prüfungssätze verwendet. |

Das damalige Archiv zum Weitergeben enthielt genau eine Datei. Die in den Ordner „Wien für Freunde“ entpackte EXE hatte dieselbe SHA-256-Prüfsumme wie die getestete Anwendung. Weitere **41 Testläufe** vom entpackten Spiel bestanden. Sie prüften 9 849 Bedienelemente in 1 476 Ansichten. Überprüft wurden Fenstergrößen von 960 × 540, 1 680 × 1 050 und 1 920 × 1 080 sowie native Ausgabe in 3 840 × 2 160. Alle 13 4K-Proben kontrollierten die tatsächlich aus der Engine gelesenen Pixelmaße. Die Fenster liefen für den Test außerhalb der benutzten Desktopfläche. Diese Prüfung kann die Schärfe am tatsächlichen Monitor nicht beurteilen.

Die Versionen 2.3.1 und 2.3.2 erhalten die bisherigen Fallkennungen. Zusätzliche Sprintfragen stehen jeweils am Ende ihres Themas. Je sechs Übernahmetests mit Spielständen aus 2.3.0 und 2.3.1 prüften Stadtfälle, Sprint, Dauerlauf, Dauerflug, FLUX Endlos und Anzeigeoptionen. Die Reihenfolge der Stadtantworten blieb bei Hinweis und Neustart erhalten.

Für die Übernahme aus Version 2.1 dienten die alten FLUX-Testdaten mit sechs offenen Levels, zwei Kürzeln und 18 Medaillen. Im neuen Profil waren die Strecken offen und die Zeiten leer. Die alte Tabelle war über T und A erreichbar. Nach einer neuen Rekordfahrt und einem weiteren Start hatten die alte JSON-Datei und ihre Sicherung noch exakt dieselben Prüfsummen. Eine weitere Probe mit dem gespeicherten Vollgas-Profil aus 2.2 lud die offenen Strecken und Medaillen.

## FLUX und Eingabeverhalten

Die Testläufe steuerten die Windows-Ausgaben über Tastendrücke mit 60 Simulationsschritten pro Sekunde. Die Messwerte stammen jeweils aus dem ersten fehlerfreien Durchlauf mit Boost. Ein Sieg setzt keine Mindestgeschwindigkeit voraus.

| Strecke | 2.1 | 2.3 | 2.3 mit Vollgas | Gegner in 2.3 | Engpässe |
|---|---:|---:|---:|---:|---:|
| Kanaljagd | 17,444 s | 38,022 s | 34,111 s | 10 | 0 |
| Höhenflug | 17,324 s | 44,846 s | 39,737 s | 21 | 0 |
| Nachtzug | 20,141 s | 51,412 s | 46,188 s | 31 | 6 |
| Doppelspiel | 21,175 s | 56,220 s | 49,895 s | 44 | 7 |
| Rote Linie | 15,049 s | 60,700 s | 53,687 s | 52 | 11 |
| Finsternis | 37,680 s | 82,061 s | 72,581 s | 75 | 13 |

Der [Eingabetest](tests/flux_input_tests.gd) verglich bei 120 Simulationsschritten pro Sekunde je 104 Zeitpunkte vor einer Hürde bzw. einem Balken. In Version 2.1 wartete ein früh eingegangener passender Tastendruck bis zu 633 ms auf die automatische Auslösung. Das galt auch bei ausgeblendeten Hinweisen. In 2.3 begannen Sprung und Slide vom Boden in allen geprüften Fällen im Eingabeereignis. Die sichere Zone der Nachbarspur war nach 58 statt 92 ms erreicht, die Spurmitte nach 117 statt 192 ms.

Der [Tastatur- und Kameratest](tests/flux_keyboard_tests.gd) schickte Tastendrücke an die Hauptszene und maß den Kameraversatz im nächsten Simulationsbild. Er prüfte den direkten Übergang zwischen Sprung und Rutschen, den ersten Spurwechsel nach der Pause, die Gegenbewegung sowie zwei unmittelbar aufeinanderfolgende Tasten. Er lief mit 20, 30, 60 und 120 Simulationsschritten je Sekunde, mit und ohne Hinweise, mit und ohne Kamerabewegung, bei beiden Tempostufen. Der Schutz des Boosts hielt bei 0,40 s, bei 0,44 s kostete ein Treffer wieder ein Leben. Je 521 Prüfungen mit und ohne 3D-Ausgabe bestanden. Diese Zeiten beschreiben die Spielsimulation. Die Verzögerung von Tastatur, Betriebssystem und Bildschirm ist darin nicht enthalten.

Der [Test der sichtbaren Hinweise](tests/flux_cue_tests.gd) kannte weder die Streckenfolge noch die Position des nächsten Hindernisses. Er nutzte die aufleuchtenden Tastenfelder. Auf die erste Taste folgte beim Doppelwechsel nach mindestens 105 ms die zweite. Sieben Kombinationen aus Bildrate, Reaktionszeit und Boost prüften insgesamt 84 Läufe. Alle erreichten das Ziel ohne Treffer. Die getesteten Verzögerungen waren 185, 255 und 325 ms. Die tatsächliche Eingabe fiel auf das nächste Simulationsbild.

Die [Streckensimulation](tests/flux_tests.gd) variierte zusätzlich die Reaktionszeit ab Sichtung des Hindernisses bzw. der Festlegung eines Gegners. Die drei Serien liefen im Normaltempo, mit Vollgas und mit Vollgas bei für Konter aufgespartem Boost. Jede Serie umfasste 192 Läufe über alle sechs Kurse mit und ohne Boost bei 20, 30, 60 und 120 Bildern pro Sekunde. Bei 190, 280 und 370 ms waren alle 432 Läufe fehlerfrei. Mit Boost waren die Zeitmedaillen in diesen Läufen erreichbar. Bei 450 ms scheiterten 37 von 144 Läufen. Das sind vorgegebene Eingaben und keine Schätzung einer menschlichen Erfolgsquote.

Der [Stadttest](tests/flux_city_tests.gd) prüfte die Fahrbahn, die Spurbreite, den Übergang in die neuen Abschnitte und die getrennten Ziele von Sprint und FLUX. Alle 10 251 Bedingungen waren erfüllt. Beim [Neustarttest](tests/flux_restart_tests.gd) wurden je Tempo 120 Läufe abwechselnd im Spiel und aus dem Pausenmenü mit R neu gestartet. Alte Strecken wurden freigegeben, die Knotenzahl je Level blieb konstant. Der [Profiltest](tests/flux_profile_tests.gd) prüfte 28 Bedingungen zu getrennten Wertungen, Gleichständen, Medaillen, Rekordgeistern, maximal 50 Namen und der Wiederherstellung aus der Sicherung.

Für den Endlosmodus gab es weitere 18 Läufe mit simulierten 20, 30 oder 60 Bildern je Sekunde. Die Teststeuerung reagierte nach frühestens 255 ms nur auf die sichtbaren Hinweise. Sie erreichte die Wellen 34 bis 38. Ein zusätzlicher Test verwarf Frühstarts für den Median und trennte Fehlversuche, Pausen und Konter von gültigen Reaktionszeiten.

## Echtzeitläufe

Gemessen wurde auf einer NVIDIA GeForce RTX 5070 mit OpenGL in einem Fenster außerhalb des sichtbaren Desktopbereichs. Die Tests gaben Tasten in Echtzeit ein. Menüzeiten, Lesepausen, die erste halbe Sekunde jedes Laufabschnitts und das Sichern von Bildschirmbildern wurden bei der Berechnung der Bildabstände ausgelassen. Die Bildrate hängt von Gerät, Darstellungsmodus, Hintergrundlast und Synchronisierung ab. Diese Einzelmessungen umfassen keine physische Tastatur oder Anzeige.

| Lauf | Testdauer | Bilder | Gemessene Abstände | Median | 95. Perzentil | 99. Perzentil | Maximum |
|---|---:|---:|---:|---:|---:|---:|---:|
| FLUX Vollgas · 3 840 × 2 160 | 75,65 s | 8 832 | 8 650 | 8,33 ms | 8,35 ms | 8,36 ms | 8,74 ms |
| FLUX Vollgas · 1 280 × 720 | 74,72 s | 8 833 | 8 651 | 8,33 ms | 8,35 ms | 8,37 ms | 8,67 ms |
| Sprint · 1 280 × 720 | 63,19 s | 7 324 | 3 107 | 8,33 ms | 8,38 ms | 8,41 ms | 8,59 ms |

Das FLUX-Finale lief mit `-- --testlauf --flux-test --weiter --live --vollgas --uhd`, dem Geist des ersten Spielers und nativer Auflösung. Der Zieleinlauf nach 72,583 s umfasste 66 Ausweichmanöver, neun erfolgreiche Konter und die dreiteilige Krone. Die Wiederholung in 1 280 × 720 ohne `--uhd` erreichte mit denselben Manövern eine Zielzeit von 72,582 s. Die Testdauer enthält auch den Einstieg und den Wechsel zur Auswertung.

Der Sprint mit `-- --testlauf --sprint-test --live` erreichte alle fünf Tore und beendete die Fahrt ohne Fokusunterbrechung.

Geprüft wurde der Wechsel zwischen Menü, Wind und Laufmusik. Automatisierte Echtzeitläufe verwendeten einen stummen Audiotreiber. Die Tonspuren der Aufnahmen wurden separat geprüft. Die Qualität der Windows-Sprachausgabe hängt von den installierten Stimmen ab.

## Zusätzliche Tests des Quellprojekts

- [Rechnen](tests/rechnen_tests.gd) prüfte die berechneten Lösungen von 12 600 Aufgaben mit 6 082 verschiedenen Formeln und insgesamt 704 Runden. Darin enthalten sind 320 Belastungstests des Minutenmodus. Die zehn Ringe überschritten in keinem Fall die 60 aktiven Sekunden. 39 503 Prüfbedingungen, keine Fehler.
- [Bewegung](tests/physik_tests.gd) prüfte 2 160 Abschnitte mit 8 640 Hindernissen bei simulierten Bildraten von 20, 30, 60 und 120 Bildern pro Sekunde. Eingespeiste passende Tasten und Laufhilfe wurden getrennt getestet. Die Darstellung war für diesen Test deaktiviert.
- [Rechenwerkstatt](tests/blitz_tests.gd) prüfte 2 400 Aufgaben, 199 Bildschirmzustände und 45 Speicherfälle. [Handelsstand](tests/shop_tests.gd) prüfte 101 Bildschirmzustände. Beide Tests endeten ohne Fehler.
- [Alltag](tests/alltag_tests.gd) ermittelte die Lösungen aus den Zahlen der sichtbaren Fragetexte unabhängig vom Generator. 6 300 Aufgaben in 14 Situationen hatten je drei verschiedene Optionen und genau die erwartete richtige Antwort. Die Übung veränderte den Zufallsgenerator der gewerteten Aufgaben nicht.
- [Ausdauer](tests/ausdauer_tests.gd) prüfte die Verteilung von 1 300 Antworten, alle 77 Themen, den Wechsel nach Fehlern, die individuelle Zeitgrenze, Rateversuche, 24 024 Hindernisse und die Bewertung von Reaktionen. 78 727 Bedingungen waren erfüllt.
- [Praxis](tests/praxis_tests.gd) prüfte die Verknüpfungen aller 93 Lernziele, die beiden Fragen je Ziel, die 108 Zahlenschlüssel, die falschen Antworten und die Verteilung der Optionen in den Sprachfächern. Eine zweite Berechnung kontrollierte unter anderem die Binomialwahrscheinlichkeit über eine Rekursion und die Normalverteilung über eine numerische Integration. Alle 1 852 Prüfungen bestanden.
- [Mathe-Transfer](tests/transfer_tests.gd) prüfte alle 34 Anwendungen samt Eingabevarianten in 653 Prüfungen. Auch die vormals akzeptierten benachbarten Werte 149,99 statt 150 und 3,10 bzw. 3,12 statt 3,11 wurden geprüft.
- [Anzeige](tests/anzeige_tests.gd) zeichnete in 3D und auf der Benutzeroberfläche abwechselnd helle und dunkle Streifen mit je vier Pixeln Breite. In der 3 840 Pixel breiten Ausgabe blieben in der Oberfläche stets 959 Kanten sichtbar. Die 3D-Auflösung ergab wie erwartet 959 Kanten bei 2160p, 639 bei 1440p, 479 bei 1080p, 399 bei 900p und 319 bei 720p. Dieser Test benötigt einen Grafiktreiber.
- [GitHub](tests/updates_tests.gd) prüfte mit dem ausdrücklichen Schalter `--public` den Zugriff auf das öffentliche Projekt `cli/cli` über HTTPS. Die Metadaten und eine kleine Textdatei mit Prüfsummen kamen mit HTTP 200 an. Die Textdatei stimmte mit der angegebenen Länge und SHA-256 überein. Für Aufstieg lag noch kein öffentliches Repository vor. Den vollständigen Download-Ablauf mit einer Datei unter dem vorgesehenen Namen prüften deshalb lokale Testdaten.

- [Fensterwechsel](tests/fokus_tests.gd) löste den Fokusverlust über den gesamten Szenenbaum aus. Alle neun geprüften Ansichten einschließlich FLUX hielten an und zeigten ihre Pause. Alle 18 Prüfbedingungen waren erfüllt.
- [Zeitverlauf](tests/zeit_tests.gd) belastete die lokale Historie mit 720 Schritten und prüfte die jüngsten 600 vor dem Speichern als JSON und nach dem Wiedereinlesen. Abgedeckt waren die Berechnung des Medians, freie Antworten, ausgelassene Tore, Korrekturen und das Ausschließen doppelter Abgaben. 1 174 Prüfbedingungen, keine Fehler.

## Ergänzende Unterlagen

- Der [Praxischeck](../Praxischeck.html) durchlief 116 Prüfungen der Logik mit simulierten Eingabefeldern. Beide Varianten, die Antworten aller vier Fächer, der zweite Versuch, die Selbsteinschätzung und die Auswertung wurden geprüft. Die Darstellung wurde bei 320, 390 und 728 Pixeln Breite sowie mit Druckformaten kontrolliert.
- Das [Zeitbudget](../Zeitbudget.html) wurde bei 320, 390, 728 und 1 280 Pixeln Breite sowie mit simuliertem Drucklayout geprüft. Für 415 unterschiedliche Anfangstage stimmte die Berechnung mit einer unabhängigen Summe über die Wochentage überein. Weitere Fälle prüften leere und ungültige Felder, einen einzelnen Lerntag, null verfügbare Stunden, eine exakte Auslastung und ein Zeitdefizit.

## Wiedergabe und Reproduzierbarkeit

Der [Gameplay-Film](https://github.com/janovsk1s/Aufstieg/releases/download/v2.4.0/Aufstieg-Gameplay.mp4) aus 2.3.0 zeigt Sprint, Dauerlauf, die vier Fachspiele, das automatische Werten sowie den Weg von der negativen Steigung zur Aufgabe mit dem Wassertank. Die Eingaben folgen dem [Aufnahmeskript](tests/film.gd). Die Montage enthält 6 058 Bilder bei 60 Bildern pro Sekunde und ist 100,97 Sekunden lang.

Der [FLUX-Film](https://github.com/janovsk1s/Aufstieg/releases/download/v2.4.0/FLUX-Gameplay.mp4) zeigt alle sechs festen Strecken, den Rekordgeist, die lokale Wertung und den neuen Endlosmodus. Die Fahrten auf den festen Strecken stammen aus 2.2. Diese Strecken und die gemessenen Zielzeiten blieben in 2.3 unverändert. Die Levelwahl und der Endloslauf stammen aus 2.3.0. Die Montage enthält 4 899 Bilder und dauert 81,65 Sekunden. Beide Filme wurden in 1 600 × 900 und 60 Bildern pro Sekunde mit Originalton aufgenommen und ohne Beschleunigung geschnitten. Alle Bilder und die Stereospuren ließen sich dekodieren.

Für die zusätzlichen Tests starte zum Beispiel `godot --headless --path . --script res://tests/flux_tests.gd -- --testlauf`. Ersetze den Skriptnamen durch den jeweiligen Test. Die weiteren Streckenserien verwenden zusätzlich `--vollgas` bzw. `--vollgas --konter`. Für den Test der sichtbaren Hinweise gibt es die Kombinationen `--20 --spaet`, `--20 --spaet --konter`, `--spaet --konter`, `--60 --konter`, `--60 --spaet --konter`, `--20 --schnell --konter` und `--60 --schnell --konter`.

Für die erste FLUX-Aufnahme verwende `godot --path . --resolution 1600x900 --fixed-fps 60 --write-movie ../../work/film/flux-1.avi --script res://tests/film.gd -- --testlauf --flux --vollgas --bilder --teil1`. Für die zweite Aufnahme ersetze den Dateinamen durch `flux-2.avi` und den letzten Schalter durch `--teil2 --weiter`. Die Teilung hält beide Rohaufnahmen unter der Größenbegrenzung des AVI-Formats. Für die Aufnahmen des Lernspiels ersetze die Schalter nach `--testlauf` durch `--stadt`, `--dauer`, `--spiele` bzw. `--warum` und wähle jeweils einen eigenen Dateinamen. Für FLUX Endlos verwende `--endlos`. Lege das Zielverzeichnis vorab an.

Zum Wiederholen im Projektmodus Godot mit `--path . -- --testlauf` starten. Bei der Windows-Ausgabe folgt `-- --testlauf` direkt auf den Dateinamen. Die zusätzlichen Argumente stehen unten. Für die automatisierten Läufe wird ein beschreibbarer Ordner `work` zwei Ebenen über dem Projekt bzw. eine Ebene über dem EXE-Ordner verwendet. Testdateien beginnen mit `probe-`. Eine Variante mit `--weiter` setzt den direkt davor erzeugten Teststand derselben Gruppe voraus.

| Gruppe | Zusätzliche Argumente für die Einzelläufe |
|---|---|
| Grundspiel | Ohne Zusatz, dann `--weiter`, `--alle`, `--bewegt`, `--startseite` |
| `--sprint-test` | Ohne Zusatz, dann `--weiter`, `--wissen`, `--layout`, `--dauer`, `--dauer --weiter` |
| `--fachspiele` | Ohne Zusatz, dann `--weiter`, `--druck`, `--funk`, `--markt`, `--wechsel`, `--wechsel --weiter`, `--zeiten`, `--minute`, `--minute --weiter`, `--himmel`, `--serie`, `--serie --weiter`, `--warum` |
| `--takt` | Ohne Zusatz, dann `--weiter` |
| `--tasten` | Ohne Zusatz |
| `--praxis` | Ohne Zusatz für alle 186 Aufgaben. `--bilder` für eine Teilmenge mit Bildschirmaufnahmen. |
| `--flux-test` | Ohne Zusatz, dann `--weiter`, anschließend `--vollgas`, `--vollgas --weiter`, `--endlos`, `--endlos --weiter`, `--endlos --weit` |
| `--anzeige` | Ohne Zusatz, dann `--weiter`. Bei 4K-Tests zusätzlich `--uhd` verwenden. |

Die automatisierten Antworten überprüfen Spielablauf und hinterlegte Schlüssel. Die Streckentests prüfen, ob passende Eingaben möglich sind. Wie sich die Schwierigkeit für unterschiedliche Personen anfühlt, bleibt offen. Die Softwaretests umfassen keine fachliche Abnahme jeder einzelnen Frage, keine Messung des Lernerfolgs mit Menschen und keine echte mehrstündige Klausur. Das Spiel bewertet keine gesprochene Prüfung und verifiziert keine externen Nachweise. Die Grenzen der Studien sind in den [Lernprinzipien](Lernprinzipien.md) beschrieben.

SHA-256 der früheren Aufstieg.exe (2.3.2)

`22397877794DE1133D42578B923C3F40E796841F34B3929605CE21111259F8DE`

SHA-256 der früheren Aufstieg-Freunde.zip (2.3.2)

`4CBB7A1F7450206F13650FDB9BB385913C190658B8AF5AAF64844BD5394562E0`
