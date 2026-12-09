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
| `Unknown ENV 'ACEVO_MODS_DIR' ignored` | Harmlos, der Mod-Ordner wird trotzdem genutzt. |
| `ServerEngineChannel: doesn't implement message handler for message WeatherNoiseData` | Harmlos, Meldung des Servers selbst. |
| Passwörter im alten Log | Startskript ab v3 filtert sie; vorher geteilte Passwörter ändern. Der Server schreibt zusätzlich eigene Logs/Crashdumps in die Wine-Umgebung (`C:\users\amp\Saved Games\ACE-Server\`). |
| Einstellungen nach Neuanlage weg | Neue Instanz = neue Einstellungen; Werte neu eintragen. |

---

## 🇬🇧 English

### How it works

- **Download:** SteamCMD, app **4564210**, Windows build. **No anonymous login** – you need a Steam account that **owns Assetto Corsa EVO**. AMP asks for login and Steam Guard approval on the first update and keeps the session.
- **Start:** `acevo-start.sh` runs the Windows server through **Wine** on a virtual display (**Xvfb**).
- **Configuration:** the server reads no config file; it gets everything as compressed payloads (`-serverconfig` / `-seasondefinition`), built by the generator from [zino1337/acevo-server](https://github.com/zino1337/acevo-server) (MIT), pinned and downloaded on **Update** (*Advanced → Generator Version*).
- **Console filter:** the start script removes the config dump (incl. passwords), module and car lists, and masks passwords as `***`.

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
| `Unknown ENV 'ACEVO_MODS_DIR' ignored` | Harmless, the mods folder is still used. |
| `ServerEngineChannel: doesn't implement message handler for message WeatherNoiseData` | Harmless, message from the server itself. |
| Passwords in an old log | Start script v3+ filters them; change passwords you shared before. The server also writes its own logs/crash dumps inside the Wine prefix (`C:\users\amp\Saved Games\ACE-Server\`). |
| Settings gone after recreating | A new instance means new settings; enter them again. |

---

Credits: payload generator by [acevo-server contributors](https://github.com/zino1337/acevo-server) (MIT). Assetto Corsa EVO © Kunos Simulazioni / 505 Games – this template is not affiliated with them.
