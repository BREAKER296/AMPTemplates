# AMPTemplates

Eigene Konfigurations-Templates für **CubeCoders AMP** (Generic Module).
Custom configuration templates for **CubeCoders AMP** (Generic Module).

**[🇩🇪 Deutsch](#-deutsch) · [🇬🇧 English](#-english)**

| Template | Spiel / Game | Status |
|---|---|---|
| `open2077` | [OPEN//77](https://open2077.net) – Cyberpunk 2077 Multiplayer Dedicated Server | Alpha, getestet auf Linux (Docker) / tested on Linux (Docker) |

---

## 🇩🇪 Deutsch

### Repo in AMP einbinden

1. In AMP (ADS) unter **Configuration → Instance Deployment → Configuration Repositories** eine neue Zeile eintragen:
   ```
   BREAKER296/AMPTemplates:main
   ```
   Die vorhandenen Zeilen (`CubeCoders/AMPTemplates:main` usw.) **nicht löschen**, sonst verschwinden die offiziellen Spiele.
2. **Fetch Latest** klicken.
3. Bei **Create Instance** erscheinen die Templates mit Präfix, z. B. **„BREAKER296 / Open2077 (OPEN//77 Cyberpunk 2077 Multiplayer)“**. Sortiert wird nach dem Präfix, also unter **B**, nicht unter O.

### Aufbau des Repos

```
manifest.json                 ← Pflicht! Ohne diese Datei ignoriert AMP das Repo
open2077.kvp                  ← Haupt-Template
open2077config.json           ← Einstellungen in der AMP-Oberfläche
open2077metaconfig.json
open2077ports.json            ← Ports
open2077updates.json          ← Update-Schritte
open2077-tools.sh / .ps1      ← Installation, Auto-Update, Einladungscodes
open2077-amp-console.sh       ← Startskript: RCON-Brücke, Banner/Icon
```

Alle Dateien liegen **direkt im Hauptverzeichnis**, nicht in Unterordnern. Jedes Template braucht ein eigenes Präfix im Dateinamen (`open2077…`, `anderesspiel…`).

### Open2077 – Funktionen

- **Auto-Update:** Ist **Linux Download URL** leer, wird der neueste Stable-Build von open2077.net/host erkannt und nur bei neuer Version heruntergeladen. Ein Link im Feld pinnt eine feste Version.
- **Einstellungen in AMP:** Name, Beschreibung, Banner, Icon, Sichtbarkeit, max. Spieler, Sprache/Region, Tickrate, Snapshot-Rate, Log-Level.
- **Zugang:** Whitelist mit Einladungscodes und Preflight-Pflicht.
- **AMP-Konsole:** Befehle wie `whitelist.on` werden über eine interne RCON-Brücke an den Server geschickt.
- **Warden** (Web-Admin-Panel) per Schalter.

### Ersteinrichtung

1. Instanz mit **BREAKER296 / Open2077** anlegen.
2. Unter *Configuration → Open2077 → Server* eintragen:
   - **License Key** (`op77_live_…`) von open2077.net/account/keys
   - **Public IP** – die öffentliche IP des Servers (keine LAN-IP, nicht `0.0.0.0`)
   - **Server Language / Region**, z. B. `de-DE`
3. **Update** klicken, dann **Start**.
4. Firewall beim Hoster: **UDP 11778** und **TCP 11779** öffnen.

### Ports

| Port | Protokoll | Zweck | Von außen öffnen? |
|---|---|---|---|
| 11778 | UDP | Spiel | **ja** |
| 11779 | TCP | Ressourcen-Download der Clients | **ja** |
| 11780 | TCP | Warden (nur wenn aktiviert) | **nein** – nur per SSH-Tunnel |
| 11782 | TCP | RCON (intern im Container) | nein, wird nicht veröffentlicht |

### Whitelist mit Einladungscode

1. Unter *Access*: **Require Preflight Check** an, **Invite Codes** eintragen (nur Buchstaben, Zahlen, `-`, `_`), **Allow Whitelist Applications / Show Application Form** **an**.
2. **Update** → **Start**.
3. In der AMP-Konsole einmalig: `whitelist.on`
4. Spieler geben den Code im Formular ein und sind sofort freigeschaltet.

| Befehl | Wirkung |
|---|---|
| `whitelist` | Status und Liste |
| `whitelist.add <ID> <Name>` | Spieler eintragen |
| `whitelist.remove <ID>` | Spieler entfernen |
| `whitelist.requests` / `whitelist.approve <ID>` / `whitelist.deny <ID>` | Bewerbungen |

Die Player-ID steht im Launcher unter „Your player ID“ und in der Konsole bei `Preflight refused 'Name' (ID)`.

### Banner und Icon

In **Banner Image** und **Server Icon** eine Bild-URL (`https://…`) oder einen Dateinamen aus `serverfiles` eintragen, danach neu starten.

- Banner: PNG/JPEG/WebP, 2:1 bis 5:1, empfohlen **1200×400**
- Icon: PNG, quadratisch, 64–512 px, empfohlen **256×256**, max. 256 KiB
- **Beide zusammen unter ~378 KiB**, sonst lehnt der Master die Anmeldung ab und der Server verschwindet aus der Liste. Das Startskript lässt in dem Fall das Banner weg und warnt.
- Banner und Icon erscheinen nur, wenn man den Server **aus der Serverliste** öffnet – nicht über „Direct Connect“/Favoriten.

### Warden (Web-Admin-Panel)

1. Unter *Access* **Enable Warden** einschalten, neu starten.
2. Im Log steht ein einmaliger **Setup-PIN**.
3. Auf dem eigenen PC: `ssh -L 11780:127.0.0.1:11780 root@<server-ip>` (Fenster offen lassen)
4. Im Browser `http://localhost:11780` öffnen, mit dem PIN Admin-Account anlegen.

### Automatische Updates

Unter **Schedule** den vorbereiteten Auslöser „Update the application and restart it if it was previously running“ aktivieren, z. B. nachts um 4:00 (Server-Uhr = UTC). Kurz davor ein tägliches Backup.

### ⚠️ Stolpersteine

**Rund um AMP und Git**

| Problem | Ursache / Lösung |
|---|---|
| Template erscheint nicht in der Liste | `manifest.json` fehlt im Repo. Ohne sie ignoriert AMP fremde Repos. |
| Template erscheint nicht (2) | Pflichtfelder in der `.kvp` fehlen, z. B. `Meta.AppConfigId` (GUID), `Meta.ConfigVersion`, oder ungültige Werte wie `Meta.ConfigReleaseState=Experimental`. AMP überspringt fehlerhafte Templates stillschweigend. |
| Repo umbenannt → nichts mehr da | Der Eintrag in *Configuration Repositories* muss exakt zum Repo-Namen passen (Groß-/Kleinschreibung). |
| Neue Version kommt nicht an | Auf **Remote-Zielen** (z. B. amp02) hält das ADS Templates im Speicher. Nach *Fetch Latest* das ADS dort neu starten: `sudo su -l amp -c "ampinstmgr restart ADS01"` |
| Bestehende Instanz behält alte Einstellungen | Eine Instanz kopiert das Template beim Anlegen in `GenericModule.kvp` + `configmanifest.json` und aktualisiert sich **nicht** selbst. Entweder neu anlegen oder die betroffenen Zeilen per Skript ersetzen (Instanz vorher stoppen, Backup machen). |
| Backslashes in Update-Befehlen kaputt | AMP reicht `\` in `UpdateSourceArgs` anders weiter als erwartet (`\n` wird wörtlich). Deshalb liegt jede Logik in eigenen Skripten (`open2077-tools.sh`), die per `FetchURL` von `raw.githubusercontent.com` geladen werden. |
| Docker umgeht `ufw` | Von AMP veröffentlichte Container-Ports sind trotz `ufw` erreichbar. Ports in der **Hoster-Firewall** sperren oder per `iptables -I DOCKER-USER …`. |

**Rund um Open77**

| Problem | Ursache / Lösung |
|---|---|
| `Missing value after '--public-ip'` | Feld **Public IP** ist leer. |
| `Server configuration file was not found.` | `server.jsonc` fehlt. Das Update legt eine Standard-Datei an – einmal **Update** klicken. |
| `The master requires public or unlisted server visibility.` | `Private` ist für gelistete Server nicht erlaubt. **Public** oder **Unlisted** wählen. |
| `Unknown configuration field 'warden.bind'` | Richtig heißt es `warden.listenUrl` (volle URL). Gültige Felder stehen in `serverfiles/config/server.schema.json`. |
| Region zeigt **US** | Die Region kommt aus `identity.locale` (Standard `en-US`), nicht aus `convars.server_region`. Auf z. B. `de-DE` stellen. |
| Befehle in der AMP-Konsole ohne Wirkung | Open77 liest keine Standard-Eingabe. Das Template leitet Befehle über RCON weiter – der Server muss **laufen**. Nach einem Update ist er gestoppt. |
| AMP-RCON-Arten passen nicht | Open77 nutzt ein eigenes RCON-Protokoll (4-Byte-Länge + JSON). Source/Telnet/WebRCON von AMP funktionieren nicht, daher die Brücke. |
| Code-Feld fehlt, nur Player-ID sichtbar | Das Einladungscode-Feld ist Teil des Bewerbungsformulars. **Allow Whitelist Applications** muss **an** sein. |
| `Master automatic enrollment is rate limited` | Zu viele neue Instanzen hintereinander (jede erzeugt eine neue Server-Identität). Abwarten, Instanzen nicht ständig neu anlegen. |
| `pristine_load_failed` beim Verbinden | Client-Problem: Phantom Liberty installiert? Spielversion passt exakt zur Server-Version? Andere Mods deaktivieren. Log: `%LOCALAPPDATA%\Open77\launcher.log` |
| `database_unavailable` im Log | Kein Fehler: Ohne Datenbank sind Charaktere, Karrieren und Maps nach einem Neustart weg. |

---

## 🇬🇧 English

### Adding the repo to AMP

1. In AMP (ADS) go to **Configuration → Instance Deployment → Configuration Repositories** and add a new line:
   ```
   BREAKER296/AMPTemplates:main
   ```
   Do **not** remove the existing lines (`CubeCoders/AMPTemplates:main` etc.), or the official games disappear.
2. Click **Fetch Latest**.
3. Under **Create Instance** the templates appear with a prefix, e.g. **"BREAKER296 / Open2077 (OPEN//77 Cyberpunk 2077 Multiplayer)"**. They are sorted by the prefix, i.e. under **B**, not O.

### Repository layout

```
manifest.json                 ← required! AMP ignores the repo without it
open2077.kvp                  ← main template
open2077config.json           ← settings shown in the AMP UI
open2077metaconfig.json
open2077ports.json            ← ports
open2077updates.json          ← update stages
open2077-tools.sh / .ps1      ← install, auto-update, invite codes
open2077-amp-console.sh       ← start script: RCON bridge, banner/icon
```

All files live **in the repository root**, not in subfolders. Every template needs its own file name prefix (`open2077…`, `othergame…`).

### Open2077 – features

- **Auto-update:** if **Linux Download URL** is empty, the latest stable build is detected on open2077.net/host and only downloaded when it is newer. A link in the field pins a specific version.
- **Settings in AMP:** name, description, banner, icon, visibility, max players, language/region, tick rate, snapshot rate, log level.
- **Access:** whitelist with invite codes and mandatory preflight.
- **AMP console:** commands such as `whitelist.on` are forwarded to the server through an internal RCON bridge.
- **Warden** (web admin panel) via a toggle.

### First setup

1. Create an instance with **BREAKER296 / Open2077**.
2. Under *Configuration → Open2077 → Server* set:
   - **License Key** (`op77_live_…`) from open2077.net/account/keys
   - **Public IP** – the server's public IP (no LAN IP, not `0.0.0.0`)
   - **Server Language / Region**, e.g. `de-DE`
3. Click **Update**, then **Start**.
4. Hoster firewall: open **UDP 11778** and **TCP 11779**.

### Ports

| Port | Protocol | Purpose | Open to the internet? |
|---|---|---|---|
| 11778 | UDP | Game | **yes** |
| 11779 | TCP | Client resource downloads | **yes** |
| 11780 | TCP | Warden (only if enabled) | **no** – SSH tunnel only |
| 11782 | TCP | RCON (inside the container) | no, not published |

### Whitelist with invite code

1. Under *Access*: **Require Preflight Check** on, set **Invite Codes** (letters, numbers, `-`, `_` only), **Allow Whitelist Applications / Show Application Form** **on**.
2. **Update** → **Start**.
3. Once, in the AMP console: `whitelist.on`
4. Players enter the code in the form and are whitelisted immediately.

| Command | Effect |
|---|---|
| `whitelist` | status and list |
| `whitelist.add <ID> <name>` | add a player |
| `whitelist.remove <ID>` | remove a player |
| `whitelist.requests` / `whitelist.approve <ID>` / `whitelist.deny <ID>` | applications |

The player ID is shown in the launcher under "Your player ID" and in the console at `Preflight refused 'Name' (ID)`.

### Banner and icon

Put an image URL (`https://…`) or a file name from `serverfiles` into **Banner Image** and **Server Icon**, then restart.

- Banner: PNG/JPEG/WebP, 2:1 to 5:1, recommended **1200×400**
- Icon: PNG, square, 64–512 px, recommended **256×256**, max 256 KiB
- **Both together under ~378 KiB**, otherwise the master rejects the registration and the server drops out of the list. The start script then leaves the banner out and logs a warning.
- Banner and icon only show when the server is opened **from the server list** – not via "Direct Connect"/favorites.

### Warden (web admin panel)

1. Under *Access* turn on **Enable Warden**, restart.
2. The log shows a one-time **setup PIN**.
3. On your own PC: `ssh -L 11780:127.0.0.1:11780 root@<server-ip>` (keep the window open)
4. Open `http://localhost:11780` in your browser and create the admin account with the PIN.

### Automatic updates

Under **Schedule**, enable the prepared trigger "Update the application and restart it if it was previously running", e.g. at 4:00 at night (server clock = UTC). Add a daily backup shortly before it.

### ⚠️ Pitfalls

**AMP and Git**

| Problem | Cause / fix |
|---|---|
| Template does not show up | `manifest.json` is missing. AMP ignores third-party repos without it. |
| Template does not show up (2) | Required `.kvp` keys missing, e.g. `Meta.AppConfigId` (GUID), `Meta.ConfigVersion`, or invalid values such as `Meta.ConfigReleaseState=Experimental`. AMP silently skips broken templates. |
| Repo renamed → everything gone | The entry in *Configuration Repositories* must match the repo name exactly (case-sensitive). |
| New version does not arrive | On **remote targets** (e.g. amp02) the ADS keeps templates in memory. After *Fetch Latest* restart that ADS: `sudo su -l amp -c "ampinstmgr restart ADS01"` |
| Existing instance keeps old settings | An instance copies the template into `GenericModule.kvp` + `configmanifest.json` when it is created and does **not** update itself. Either recreate it or replace the affected lines with a script (stop the instance first, make a backup). |
| Backslashes in update commands break | AMP passes `\` in `UpdateSourceArgs` differently than expected (`\n` arrives literally). That is why all logic lives in separate scripts (`open2077-tools.sh`) loaded via `FetchURL` from `raw.githubusercontent.com`. |
| Docker bypasses `ufw` | Container ports published by AMP are reachable despite `ufw`. Block ports in the **hoster firewall** or via `iptables -I DOCKER-USER …`. |

**Open77**

| Problem | Cause / fix |
|---|---|
| `Missing value after '--public-ip'` | The **Public IP** field is empty. |
| `Server configuration file was not found.` | `server.jsonc` is missing. The update creates a default file – click **Update** once. |
| `The master requires public or unlisted server visibility.` | `Private` is not allowed for listed servers. Choose **Public** or **Unlisted**. |
| `Unknown configuration field 'warden.bind'` | The correct key is `warden.listenUrl` (full URL). Valid keys are listed in `serverfiles/config/server.schema.json`. |
| Region shows **US** | The region comes from `identity.locale` (default `en-US`), not from `convars.server_region`. Set e.g. `de-DE`. |
| Commands in the AMP console do nothing | Open77 does not read standard input. The template forwards commands via RCON – the server must be **running**. After an update it is stopped. |
| AMP's RCON types do not fit | Open77 uses its own RCON protocol (4-byte length + JSON). AMP's Source/Telnet/WebRCON do not work, hence the bridge. |
| Code field missing, only player ID shown | The invite code field is part of the application form. **Allow Whitelist Applications** must be **on**. |
| `Master automatic enrollment is rate limited` | Too many new instances in a row (each creates a new server identity). Wait, and avoid recreating instances constantly. |
| `pristine_load_failed` when connecting | Client issue: Phantom Liberty installed? Game version exactly matching the server build? Disable other mods. Log: `%LOCALAPPDATA%\Open77\launcher.log` |
| `database_unavailable` in the log | Not an error: without a database, characters, careers and maps are lost on restart. |

---

## Links

- OPEN//77 – Host your own server: https://open2077.net/docs/host-a-server
- Startup arguments & logging: https://open2077.net/docs/server-startup
- RCON: https://open2077.net/docs/rcon
- Connection preflight: https://open2077.net/docs/connection-preflight
- Server branding: https://open2077.net/docs/server-branding
- Community templates (Greelan): https://github.com/Greelan/AMPTemplates
- Official templates (CubeCoders): https://github.com/CubeCoders/AMPTemplates

Nutzung auf eigenes Risiko · Use at your own risk · MIT License
