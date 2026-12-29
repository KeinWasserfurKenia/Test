# Speer-Yachts · Website-Demo

Statische Demo der Website von Speer-Yachts. Im Mittelpunkt steht der eigene Entwurf, die 36,4-m-Motoryacht Tinker: Renderings, Generalplan, technische Daten der festgelegten Variante A (Halbgleiter) und der Projektstand.

- `docs/`: fertige Seiten für GitHub Pages (Start, Die Yacht, Entwicklung, Im Kontext, Methode, Kontakt, Impressum, Datenschutz)
- `design/`: die Design-Vorlagen (`*.dc.html`), aus denen die Seiten gebaut werden
- `docs/assets/tinker/`: Renderings und Generalplan-Ausschnitte aus den Projektunterlagen
- `tools/build.py`: baut `docs/` neu aus `design/`; `tools/runtime.js` ist die kleine Laufzeit für die Vorlagen

```bash
python3 tools/build.py
```

Lokal ansehen: `python3 -m http.server -d docs` und http://localhost:8000 öffnen.

Hinweis: Alle Angaben in eckigen Klammern (Impressum, Datenschutz) sind Platzhalter und müssen vor einer echten Veröffentlichung ersetzt und rechtlich geprüft werden.

Die technischen Werte stammen aus einem vereinfachten Rechenmodell und ersetzen keine Prüfung durch einen Schiffbauer. Die Renderings zeigen noch den 6,3 m breiten Rumpf vor der Verbreiterung auf 7,5 m.
