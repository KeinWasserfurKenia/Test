# Speer-Yachts · Website-Demo

Statische Demo der Website-Richtung „01 Maßstab“: die modernsten Yachten, alle im selben Maßstab.

- `docs/`: fertige Seiten für GitHub Pages (Start, Katalog, Datenblatt, Werft, Vergleich, Methode, Kontakt, Impressum, Datenschutz)
- `design/`: die Design-Vorlagen (`*.dc.html`), aus denen die Seiten gebaut werden
- `tools/build.py`: baut `docs/` neu aus `design/`; `tools/runtime.js` ist die kleine Laufzeit für die Vorlagen

```bash
python3 tools/build.py
```

Lokal ansehen: `python3 -m http.server -d docs` und http://localhost:8000 öffnen.

Hinweis: Inhalte mit `[offen]` und alle Angaben in eckigen Klammern (Impressum, Datenschutz) sind Platzhalter und müssen vor einer echten Veröffentlichung ersetzt und rechtlich geprüft werden.

---

## ☁️ Catch a Cloud (Roblox-Spiel)

Im Ordner [`catch-a-cloud/`](catch-a-cloud/) liegt ein komplettes Roblox-Spiel. Die Anleitung steht in [`catch-a-cloud/README.md`](catch-a-cloud/README.md).
