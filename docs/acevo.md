# Assetto Corsa EVO – AMP Template `acevo` (Linux / Wine)

**[🇩🇪 Deutsch](#-deutsch) · [🇬🇧 English](#-english)** · [← Übersicht / Overview](../README.md)

> Status: läuft auf Debian 13 + AMP (Docker `cubecoders/ampbase:wine-stable`), Server-Build 0.10.0.
> Status: runs on Debian 13 + AMP (Docker `cubecoders/ampbase:wine-stable`), server build 0.10.0.

---

## 🇩🇪 Deutsch

### So funktioniert es

- **Download:** SteamCMD, App **4564210**, Windows-Version. **Kein anonymer Login** – ein Steam-Account, der **Assetto Corsa EVO besitzt**, ist nötig. AMP fragt beim ersten Update nach Login und Steam-Guard-Bestätigung und merkt sich die Sitzung.
- **Start:** `acevo-start.sh` startet den Windows-Server über **Wine** auf einem virtuellen Bildschirm (**Xvfb**).
- **Konfiguration:** Der Server liest keine Konfigurationsdatei, sondern bekommt alles als komprimierte Pakete (`-serverconfig` / `-seasondefinition`). Diese erzeugt der Generator aus [zino1337/acevo-server](https://github.com/zino1337/acevo-server) (MIT), der beim **Update** in einer festen Version geladen wird (*Advanced → Generator Version*).
- **Konsolenfilter:** Das Startskript entfernt den Konfigurations-Dump (inkl. Passwörter), Modul- und Autolisten und maskiert Passwörter als `***`.
- **Spielerliste:** AMP zeigt Fahrer mit Name und Steam-ID an, sobald ihr Auto erzeugt wird, und entfernt sie beim Verlassen (ab Template-Version 3).
- **CPU / RAM:** AMP misst den Wine-Prozess `AssettoCorsaEVOServer.exe` über `App.MonitorChildProcessName` (ab Template-Version 5; Leerlauf ca. 1 GB RAM, CPU nahe 0 %).

### Ersteinrichtung

1. Instanz **BREAKER296 / Assetto Corsa EVO (Linux / Wine)** anlegen.
2. *Configuration → Assetto Corsa EVO*:
   - **Server:** Name, Passwörter (Fahrer / Zuschauer / Admin), max. Spieler
   - **Event:** Practice / Race Weekend / Free Roam, Strecke, Autos, Wetter
   - **Sessions:** Uhrzeit, Dauer, Rennen nach Zeit oder Runden
3. **Update** → Steam-Login + Steam-Guard bestätigen (≈ 730 MB Download).
4. Hoster-Firewall öffnen (siehe Ports) – **vor** dem ersten Start.
5. **Start**. Der erste Start legt die Wine-Umgebung an (≈ 1 Minute).

Erfolgreicher Start im Log:
```
[server] [info] Listening to TCP 9701
[server] [info] Listening to UDP 9701
[network] [info] Incoming msg from backend with type_url: type.googleapis.com/MultiplayerServerListResponseRegisterServer
[network] [info] Received season guid …
```

### Ports

| Port | Protokoll | Zweck |
|---|---|---|
| 9700 (oder von AMP vergeben, z. B. 9701) | **TCP + UDP** | Spiel – **UDP wird vom Kunos-Backend geprüft** |
| 8091 | TCP | HTTP / Serverliste |

Die tatsächlichen Ports stehen unter *Configuration → Network*. Der Container nutzt das Host-Netzwerk, Docker leitet also nichts weiter – entscheidend ist die **Firewall des Hosters**.

### Event-Typen und Strecken

| Event | Hinweis |
|---|---|
| **Practice** | 36 Strecken/Layouts; „Touristenfahrten“ nur hier |
| **Race Weekend** | Practice → Qualifying → Warm-up → Rennen (Zeit oder Runden) |
| **Free Roam** | nur **Eifel** – die Streckenwahl wird ignoriert; Startpunkt, Verkehr unter *Free Roam* |

**Max. Spieler** wird automatisch auf die Boxenplätze der Strecke begrenzt, z. B. Nordschleife Practice **5**, Race Weekend **22**, Nürburgring 24h **30**, Touristenfahrten **50**.

### ⚠️ Stolpersteine

| Problem | Ursache / Lösung |
|---|---|
| `Backend controlled shutdown: Server can't be reached by UDP messages` → Absturz | **UDP-Spielport** in der **Hoster-Firewall** nicht offen (z. B. IONOS *Netzwerk → Firewall-Richtlinien*). TCP allein reicht nicht. |
| `Config manifest file does not exist: …/acevoconfig.json` | Remote-ADS hat die Dateien noch nicht – *Fetch Latest* auf dem Remote-ADS + ADS-Neustart (siehe Haupt-README). |
| Start hängt bei „creating Wine prefix“ | Wine wollte Mono/Gecko per Dialog installieren (unsichtbar auf Xvfb). Ab Startskript v2 abgeschaltet; sonst Ordner `acevo/.wine` löschen und neu starten. |
| Steam fragt bei jedem Update nach Bestätigung | Bei **neuen** Instanzen normal; danach `Logging in using cached credentials`. |
| `SERVER_MAX_PLAYERS: 16 exceeds track maximum 5` | Strecke hat weniger Boxenplätze – andere Strecke wählen. |
| `EVENT_TRACK: unknown track … FREEROAM` | Free Roam gibt es nur in der Eifel – Event-Typ auf Practice/Race Weekend stellen. |
| `Unknown ENV 'ACEVO_MODS_DIR' ignored` | Harmlos; ab Startskript v4 verschwunden. |
| `connection closed … due to not established conn` alle paar Minuten | Fremde Spieler aus der öffentlichen Serverliste, die am Fahrer-Passwort scheitern oder abbrechen (bei Ranked-Servern Hunderte pro Tag). Harmlos – Firewall und Server sind in Ordnung. |
| `WeatherService detected recalc_interval_seconds 0` (Free Roam) | Harmlos, der Server setzt selbst 10 s. |
| `Server exited with code 3` | Der Server beendet sich selbst (`abort()`, kein Crashdump); AMP startet ihn nach ca. 30 s neu, Spieler fliegen raus. Beobachtet im Free Roam (Build 0.10.0; andere Modi noch nicht lange getestet), meist 20–30 s nach einem fremden Verbindungsversuch. Ursache liegt im Server selbst. Zum Eingrenzen: Practice/Race testen oder *Server Type → Unranked* (vermutlich weniger fremde Versuche). Zählen: `grep -h "exited with code 3" AMP_Logs/*.log \| wc -l` |
| `ServerEngineChannel: doesn't implement message handler for message WeatherNoiseData` | Harmlos, Meldung des Servers selbst. |
| Passwörter im alten Log | Startskript ab v3 filtert sie; vorher geteilte Passwörter ändern. Der Server schreibt zusätzlich ein eigenes Log in die Wine-Umgebung (`C:\users\amp\Saved Games\ACE-Server\`). Es wird bei jedem Start überschrieben und gepuffert geschrieben (die letzten Sekunden fehlen); ab Startskript v4 liegt eine Kopie der letzten 10 Läufe in `acevo/server-logs/`. Diese Dateien enthalten Passwörter – nicht öffentlich teilen. |
| Spielerliste / Konsolenfilter greifen nicht, einzelne `{` `}`-Zeilen im Log | Wine gibt Windows-Zeilenenden (`\r\n`) aus. Ab Startskript v5 entfernt; ältere Instanzen: `acevo-start.sh` aktualisieren. |
| Änderungen an der `.kvp` kommen in bestehender Instanz nicht an | Nur den Server zu stoppen reicht nicht – die **Instanz** stoppen (`ampinstmgr stop <name>`), `GenericModule.kvp` anpassen, Instanz starten. |
| Einstellungen nach Neuanlage weg | Neue Instanz = neue Einstellungen; Werte neu eintragen. |

---

## 🇬🇧 English

### How it works

- **Download:** SteamCMD, app **4564210**, Windows build. **No anonymous login** – you need a Steam account that **owns Assetto Corsa EVO**. AMP asks for login and Steam Guard approval on the first update and keeps the session.
- **Start:** `acevo-start.sh` runs the Windows server through **Wine** on a virtual display (**Xvfb**).
- **Configuration:** the server reads no config file; it gets everything as compressed payloads (`-serverconfig` / `-seasondefinition`), built by the generator from [zino1337/acevo-server](https://github.com/zino1337/acevo-server) (MIT), pinned and downloaded on **Update** (*Advanced → Generator Version*).
- **Console filter:** the start script removes the config dump (incl. passwords), module and car lists, and masks passwords as `***`.
- **Player list:** AMP shows drivers with name and Steam ID once their car is created and removes them when they leave (template version 3+).
- **CPU / RAM:** AMP measures the Wine process `AssettoCorsaEVOServer.exe` via `App.MonitorChildProcessName` (template version 5+; idle approx. 1 GB RAM, CPU near 0 %).

### First setup

1. Create an instance **BREAKER296 / Assetto Corsa EVO (Linux / Wine)**.
2. *Configuration → Assetto Corsa EVO*:
   - **Server:** name, passwords (driver / spectator / admin), max players
   - **Event:** Practice / Race Weekend / Free Roam, track, cars, weather
   - **Sessions:** time of day, durations, race by time or laps
3. **Update** → confirm Steam login + Steam Guard (≈ 730 MB download).
4. Open the hoster firewall (see ports) – **before** the first start.
5. **Start**. The first start creates the Wine prefix (≈ 1 minute).

A successful start logs:
```
[server] [info] Listening to TCP 9701
[server] [info] Listening to UDP 9701
[network] [info] Incoming msg from backend with type_url: type.googleapis.com/MultiplayerServerListResponseRegisterServer
[network] [info] Received season guid …
```

### Ports

| Port | Protocol | Purpose |
|---|---|---|
| 9700 (or assigned by AMP, e.g. 9701) | **TCP + UDP** | Game – **UDP is checked by the Kunos backend** |
| 8091 | TCP | HTTP / server list |

The actual ports are shown under *Configuration → Network*. The container uses host networking, so Docker forwards nothing – the **hoster firewall** is what matters.

### Event types and tracks

| Event | Note |
|---|---|
| **Practice** | 36 tracks/layouts; "Touristenfahrten" only here |
| **Race Weekend** | Practice → Qualifying → Warm-up → Race (time or laps) |
| **Free Roam** | **Eifel** only – track selection is ignored; spawn and traffic under *Free Roam* |

**Max players** is capped automatically to the track's pit slots, e.g. Nordschleife Practice **5**, Race Weekend **22**, Nürburgring 24h **30**, Touristenfahrten **50**.

### ⚠️ Pitfalls

| Problem | Cause / fix |
|---|---|
| `Backend controlled shutdown: Server can't be reached by UDP messages` → crash | **UDP game port** not open in the **hoster firewall** (e.g. IONOS *Network → Firewall policies*). TCP alone is not enough. |
| `Config manifest file does not exist: …/acevoconfig.json` | The remote ADS does not have the files yet – *Fetch Latest* on the remote ADS + ADS restart (see main README). |
| Start hangs at "creating Wine prefix" | Wine wanted to install Mono/Gecko via a dialog (invisible on Xvfb). Disabled since start script v2; otherwise delete `acevo/.wine` and start again. |
| Steam asks for approval on every update | Normal for **new** instances; afterwards `Logging in using cached credentials`. |
| `SERVER_MAX_PLAYERS: 16 exceeds track maximum 5` | The track has fewer pit slots – choose another track. |
| `EVENT_TRACK: unknown track … FREEROAM` | Free Roam only exists in the Eifel – set the event type to Practice/Race Weekend. |
| `Unknown ENV 'ACEVO_MODS_DIR' ignored` | Harmless; gone since start script v4. |
| `connection closed … due to not established conn` every few minutes | Strangers from the public server list failing at the driver password or giving up (hundreds per day on ranked servers). Harmless – firewall and server are fine. |
| `WeatherService detected recalc_interval_seconds 0` (Free Roam) | Harmless, the server falls back to 10 s. |
| `Server exited with code 3` | The server ends itself (`abort()`, no crash dump); AMP restarts it after ~30 s and players are dropped. Seen in Free Roam (build 0.10.0; other modes not tested for long yet), usually 20–30 s after a stranger's connection attempt. The cause is inside the server. To narrow it down: test Practice/Race or *Server Type → Unranked* (probably fewer stranger attempts). Count: `grep -h "exited with code 3" AMP_Logs/*.log \| wc -l` |
| `ServerEngineChannel: doesn't implement message handler for message WeatherNoiseData` | Harmless, message from the server itself. |
| Passwords in an old log | Start script v3+ filters them; change passwords you shared before. The server also writes its own log inside the Wine prefix (`C:\users\amp\Saved Games\ACE-Server\`). It is overwritten on every start and buffered (the last seconds are missing); since start script v4 a copy of the last 10 runs is kept in `acevo/server-logs/`. These files contain passwords – do not share them publicly. |
| Player list / console filter not working, single `{` `}` lines in the log | Wine outputs Windows line endings (`\r\n`). Stripped since start script v5; older instances: update `acevo-start.sh`. |
| `.kvp` changes don't reach an existing instance | Stopping the server is not enough – stop the **instance** (`ampinstmgr stop <name>`), edit `GenericModule.kvp`, start the instance. |
| Settings gone after recreating | A new instance means new settings; enter them again. |

---

Credits: payload generator by [acevo-server contributors](https://github.com/zino1337/acevo-server) (MIT). Assetto Corsa EVO © Kunos Simulazioni / 505 Games – this template is not affiliated with them.
