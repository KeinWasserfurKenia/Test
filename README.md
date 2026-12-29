# Speer-Yachts · Website-Demo

Statische Demo der Website von Speer-Yachts: die eigene Yacht im Mittelpunkt, gezeichnet im selben Maßstab wie die modernsten Yachten der Welt.

- `docs/`: fertige Seiten für GitHub Pages (Start, Die Yacht, Bau, Im Kontext, Methode, Kontakt, Impressum, Datenschutz)
- `design/`: die Design-Vorlagen (`*.dc.html`), aus denen die Seiten gebaut werden
- `tools/build.py`: baut `docs/` neu aus `design/`; `tools/runtime.js` ist die kleine Laufzeit für die Vorlagen

```bash
python3 tools/build.py
```

Lokal ansehen: `python3 -m http.server -d docs` und http://localhost:8000 öffnen.

Hinweis: Alle Angaben in eckigen Klammern (Impressum, Datenschutz) sind Platzhalter und müssen vor einer echten Veröffentlichung ersetzt und rechtlich geprüft werden.
