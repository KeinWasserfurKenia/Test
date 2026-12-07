# ☁️ Catch a Cloud – Roblox-Spiel

Fang Wolken mit Gesichtern, lass sie auf deiner Himmelsinsel regnen und verdien damit Münzen. Aber pass auf: Andere Spieler können sie dir klauen!

## Schnellstart

1. **`CatchACloud.rbxlx`** in Roblox Studio öffnen (Datei → Öffnen).
2. Auf **Play** (F5) klicken. Die ganze Welt wird beim Start per Code gebaut, du brauchst keine Modelle oder Assets.
3. Zum Testen mit mehreren Spielern (zum Klauen): Reiter **Test → Clients and Servers → 2 Players → Start**.

In Studio werden Game Passes und Produkte mit `id = 0` gratis freigeschaltet. So kannst du alles ausprobieren. Gespeichert wird in Studio erst, wenn du unter *Game Settings → Security* **„Enable Studio Access to API Services“** aktivierst.

## Spielmechanik

| System | Was passiert |
|---|---|
| **Fangen** | Wilde Wolken treiben über den Himmelsplatz. Halte **[E]**, um sie zu fangen. Je seltener die Wolke, desto länger dauert es. |
| **Insel** | Gefangene Wolken landen automatisch auf deinen Plätzen (6 am Anfang, bis zu 10) und regnen Münzen ins **Regenfass**. Berühre das Fass, um die Münzen einzusammeln. |
| **Offline** | Das Fass füllt sich bis zu 8 Stunden weiter, mit Game Pass bis zu 24 Stunden. |
| **8 Seltenheiten** | Gewöhnlich bis Göttlich, dazu **Geheim** (gibt es nur im Supersturm). Insgesamt 20 Wolken. |
| **Mutationen** | 🌈 Regenbogen ×3 · ✨ Gold ×5 · ❄️ Gefroren ×2 (Winter) · 🌙 Nacht ×4 (nachts im Spiel) · ⚡ Aufgeladen ×10 (durch Blitzeinschläge auf Inseln) |
| **Verschmelzen** | 3 gleiche Wolken ergeben 1 Wolke eine Stufe höher (★), mit +50 % Einkommen pro Stufe, bis Stufe 5. |
| **Klauen** | Auf fremden Inseln **[E]** 3 Sekunden halten, dann die Wolke zur eigenen Insel tragen (du bist dabei langsamer). |
| **Verteidigen** | Du bekommst einen Alarm, und mit **💨 Wegpusten** lässt der Dieb die Wolke fallen. Der **⚡ Blitzableiter** schützt die Insel 60 Sekunden lang (danach 3 Minuten Abklingzeit). |
| **Tresor** | Deine wertvollste platzierte Wolke kann nie geklaut werden. |
| **Neulingsschutz** | In den ersten 15 Minuten Spielzeit kann man dich nicht beklauen. |
| **Wetterhoroskop** | Jeden Tag ist eine andere Wolke 3× häufiger. |
| **Supersturm** | Alle 15 Minuten kommt ein Koop-Boss. Alle drücken **[F]**. Wer mindestens 5 Treffer schafft, bekommt eine Wolke mit garantierter Mutation. Der beste Spieler und (mit etwas Glück) Spieler mit Freunden im Server bekommen eine Extra-Belohnung. |
| **Shop** | Weitere Plätze, Wolkendünger (+10 % Einkommen pro Stufe), Game Passes und Extras |

## Veröffentlichen – Checkliste

1. In Studio: **Datei → In Roblox veröffentlichen**.
2. **Game Settings → Security**: „Enable Studio Access to API Services“ aktivieren, damit du das Speichern testen kannst.
3. Im **Creator Hub** unter *Monetization* anlegen:
   - Game Passes: *Doppel-Lasso*, *Großes Regenfass*, *VIP*
   - Developer Products: *Glückswind*, *Blitzableiter-Ladung*
4. Die IDs in `src/shared/Config.luau` bei `Config.GamePasses` und `Config.Products` eintragen und neu bauen (siehe unten). Bleibt eine ID 0, ist der Kauf live gesperrt.
5. Die **maximale Spielerzahl auf 8** stellen (*Game Settings → Places*). Es gibt genau 8 Inseln.
6. Icon und Thumbnails hochladen, Genre wählen und den Fragebogen zur Altersfreigabe ausfüllen.

## Entwickeln mit Rojo

Der Code liegt in `src/` und wird mit [Rojo](https://rojo.space) zur Place-Datei gebaut.

```bash
rojo build default.project.json -o CatchACloud.rbxlx   # Place-Datei neu bauen
rojo serve                                              # Live-Sync mit dem Rojo-Plugin in Studio
```

```
src/
├─ shared/                 → ReplicatedStorage.Shared
│  ├─ Config.luau          Alle Balancing-Werte, Wolken, Mutationen, Preise
│  └─ Util.luau            Zahlenformat, Einkommensberechnung
├─ server/                 → ServerScriptService.Server
│  ├─ Main.server.luau     Startpunkt: Welt, Spieler, Prompts, Tag-Nacht-Zyklus
│  └─ Services/
│     ├─ Net               Remotes, Benachrichtigungen, Zustand an die Clients
│     ├─ DataService       Speichern/Laden (DataStore), Autosave
│     ├─ WorldBuilder      Himmelsplatz, Brücken, 8 Inseln
│     ├─ CloudFactory      Wolkenmodelle mit Gesicht und Effekten
│     ├─ InventoryService  Hinzufügen, Aufstellen, Verkaufen, Verschmelzen
│     ├─ IslandService     Einkommen, Regenfass, Tresor, Blitzableiter, Blitze
│     ├─ WildCloudService  Spawnen, Treiben, Fangen, Horoskop, Glückswind
│     ├─ StealService      Klauen, Tragen, Wegpusten, Zurückgeben
│     ├─ StormService      Supersturm-Event
│     └─ ShopService       Upgrades, Game Passes, Produkte (ProcessReceipt)
└─ client/                 → StarterPlayerScripts.Client
   ├─ Main.client.luau     Remotes, Wegpusten-Effekt, VIP-Chat-Tag
   └─ Gui.luau             Gesamte Benutzeroberfläche (im Code gebaut)
```

**Sicherheit:** Der Server entscheidet alles, was mit Münzen, Fängen, Diebstählen und Käufen zu tun hat. Der Client schickt nur Wünsche wie „aufstellen“ oder „kaufen“, und der Server prüft sie.

## Balancing anpassen

Alles steht in `Config.luau`: Spawn-Gewichte, Einkommen, Mutationschancen, Kosten, Sturm-Intervall, Neulingsschutz und so weiter. Nach jeder Änderung neu bauen oder `rojo serve` nutzen.
