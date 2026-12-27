# Master-Tester-Doctrine

[English](../README.md) | [简体中文](README.zh-CN.md) | **Deutsch** | [한국어](README.ko.md) | [日本語](README.ja.md) | [Български](README.bg.md)

Regeln für das Testen und Auditieren von Software, verpackt als zwei Skills. Für Ingenieure, die Code schreiben, prüfen oder auditieren. Skripte und Konfigurationen sind für TypeScript und JavaScript.

| Skill | Wofür | Sprache |
|---|---|---|
| [`master-tester-doctrine`](../skills/master-tester-doctrine/SKILL.md) | Tests schreiben, prüfen und debuggen; Test-Gates in der CI | Regeln: jede. Skripte und Konfigurationen: TypeScript und JavaScript |
| [`master-tester-audit`](../skills/master-tester-audit/SKILL.md) | Audit einer Codebasis, eines Pull Requests oder eines Berichts von Dritten, mit Schweregraden von S0 bis S4 | Jede |

## Geschichte

- **März 2026:** Die ersten Regeln entstanden als Feldnotizen aus Störungen im Produktivbetrieb. Die früheste datierte stammt vom 5. März: Eine Datenbankverbindung, die schon beim Import geöffnet wurde, hinderte den Test-Runner am Beenden. Die Suche nach der Ursache brauchte acht CI-Läufe.
- **Mai 2026:** Die Audit-Regeln wurden vom 4. bis 9. Mai auf eine produktive Webanwendung angewendet, mit 60 Befunden in zehn Phasen, und am 9. Mai übernommen. Version 2.0.0 der Testregeln folgte am 18. Mai, und bis zum 27. Mai waren sie auch in einem Python-Projekt im Einsatz.
- **Juli und August 2026:** Der Einsatz in einer großen Testsuite brachte strengere Gewohnheiten, vor allem diese: eine Korrektur absichtlich wieder kaputt machen, um zu beweisen, dass ihr Test es bemerkt.
- **Dezember 2026:** Die eigenen Skripte der Doktrin wurden geprüft, und mehrere fielen durch. Version 2.0.1 korrigiert sie, und dieses Repository führt beide Skills zusammen.

## Lehren aus der Praxis

Jede stammt aus einem echten Befund. Namen und Einzelheiten sind weggelassen.

**Belege**

1. **Ein Review ist eine Liste von Hypothesen.** Ein externer Bericht übersah alle kritischen Fehler und nannte die falschen Dateien. Öffnen Sie jede genannte Zeile, bevor Sie handeln. (Mai 2026)
2. **Erfolg ohne geleistete Arbeit ist ein Fehlschlag.** Abgewiesene Aufrufe meldeten trotzdem "completed successfully", bei null Verbrauch. Prüfen Sie die geleistete Arbeit, nicht nur das Ausbleiben eines Fehlers. (März 2026)
3. **Vergrößern Sie die Stichprobe, bevor Sie die Ursache benennen.** Ein Fehler in einer Stichprobe von fünf konnte einen oder viele fehlerhafte Datensätze bedeuten. Die Prüfung aller 23 zeigte einen einzigen veralteten. (Mai 2026)
4. **Nennen Sie die Maschine, auf der gemessen wurde.** Werte von einem Entwicklungsrechner wurden mehr als einmal als Tatsachen über die Produktion gemeldet. (Sommer 2026)

**Tests**

5. **Ein Test, den Sie nie haben fehlschlagen sehen, beweist nichts.** Bauen Sie den Fehler wieder ein und sehen Sie zu, wie der Test rot wird. Ein Test war genau bei dem Fehler grün, den er finden sollte. (Juli 2026)
6. **Prüfen Sie, was fehlen muss.** Wenn eine Korrektur etwas eingrenzt, besteht „enthält X“ auch bei der alten, weiten Version. (Juli 2026)
7. **Mocks verdecken die Schicht, die sie ersetzen.** Routentests mit gemockter Sicherheitsschicht blieben grün, während echte Anfragen abgewiesen wurden. Schicken Sie mindestens einen Test über den echten Weg. (Mai 2026)
8. **Öffnen Sie Verbindungen bei der ersten Nutzung, nicht beim Import.** Sonst können auch Tests, die die Datenbank nie berühren, den Runner am Beenden hindern. (März 2026)

**Gates und Prüfungen**

9. **Fragen Sie, was eine Prüfung übersehen würde.** Eine Aktualitätsprüfung las das Datum eines Ordners und blieb grün, während der Ordner geleert wurde. (Sommer 2026)
10. **Zählen Sie, was Sie überspringen.** Ein Schritt, der Datensätze verwirft und sauber endet, sieht aus wie einer, der alle verarbeitet hat. (Sommer 2026)
11. **Ausnahmelisten wachsen.** Eine kurze Liste alter Dateien, die von einer Regel befreit waren, wuchs auf rund 30 und wurde zum Argument für weitere. Bauen Sie den Rückstand stattdessen in kleinen Schritten ab. (Sommer 2026)
12. **Testen Sie die Werkzeuge, die den Code testen.** Das CI-Gate dieser Doktrin ließ saubere Projekte durchfallen, das Installationsskript kopierte nichts, und das Prüfskript meldete bei Fehlern Erfolg. Vor der Korrektur bestanden die Skripte 3 von 16 Prüfungen, jetzt bestehen sie alle 16. (Dezember 2026)

**Änderungen**

13. **Beheben Sie die Fehlerklasse, nicht den Einzelfall.** Derselbe Fehler steckte hinter vier Aufrufstellen. Eine Änderung in der gemeinsamen Funktion behob alle. (Mai 2026)
14. **Code ohne Aufrufer ist keine Funktionalität.** Eine gemeinsame Funktion war gemergt und galt als erledigt, aber nichts nutzte sie. (Mai 2026)
15. **Führen Sie eine Datenbankänderung aus, bevor der Code läuft, der sie braucht.** In umgekehrter Reihenfolge fallen Seiten aus, bis die Änderung da ist. (Mai 2026)

## Installation

In einem Projekt, aus dessen Stammverzeichnis; `<this-repo>` ist Ihre Kopie dieses Repositorys:

```bash
mkdir -p .claude/skills
cp -r <this-repo>/skills/master-tester-doctrine .claude/skills/
cp -r <this-repo>/skills/master-tester-audit .claude/skills/
```

Richten Sie bei einem TypeScript- oder JavaScript-Projekt auch die Werkzeuge ein. Dies installiert Entwicklungsabhängigkeiten und überschreibt nie eine Datei:

```bash
bash .claude/skills/master-tester-doctrine/scripts/install.sh
bash .claude/skills/master-tester-doctrine/scripts/verify.sh
```

In allen Projekten auf einmal, als Plugin. Schalten Sie vorher jede ältere Kopie von `master-tester-doctrine` ab, sonst werden beide geladen:

```
/plugin install master-tester --marketplace hah23255/Master-Tester-Doctrine
```

## Skripte prüfen

```bash
bash tests/check-doctrine-scripts.sh skills/master-tester-doctrine
```

Die Prüfung verwendet Platzhalter für npm und npx. Sie installiert nichts und führt weder dependency-cruiser noch knip oder TypeScript aus.

## Autor und Lizenz

H_A_Hristov. Lizenziert unter der [Apache License 2.0](../LICENSE). Änderungen stehen im [Änderungsprotokoll](../skills/master-tester-doctrine/CHANGELOG.md).
