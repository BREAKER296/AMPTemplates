# AMPTemplates

Eigene Konfigurations-Templates für **CubeCoders AMP** (Generic Module).
Custom configuration templates for **CubeCoders AMP** (Generic Module).

**[🇩🇪 Deutsch](#-deutsch) · [🇬🇧 English](#-english)**

| Template | Spiel / Game | Plattform / Platform | Anleitung / Guide |
|---|---|---|---|
| `open2077` | [OPEN//77](https://open2077.net) – Cyberpunk 2077 Multiplayer | Linux (Docker), Windows | [docs/open2077.md](docs/open2077.md) |
| `acevo` | Assetto Corsa EVO Dedicated Server | Linux (Docker, Wine) | [docs/acevo.md](docs/acevo.md) |

---

## 🇩🇪 Deutsch

### Repo in AMP einbinden

1. Im AMP-Hauptpanel (ADS) **Configuration → Instance Deployment → Configuration Repositories** öffnen.
2. Eine neue Zeile hinzufügen:
   ```
   BREAKER296/AMPTemplates:main
   ```
   Die vorhandenen Zeilen (`CubeCoders/AMPTemplates:main` usw.) **nicht löschen**, sonst verschwinden die offiziellen Spiele.
3. **Fetch Latest** klicken.
4. Bei **Create Instance** erscheinen die Templates mit Präfix, z. B. **„BREAKER296 / Open2077 …“** oder **„BREAKER296 / Assetto Corsa EVO (Linux / Wine)“**. Sortiert wird nach dem Präfix, also unter **B**.

### Mehrere Server (Remote-Ziele, z. B. amp01 + amp02)

Jedes ADS hält **seine eigene Kopie** der Templates. *Fetch Latest* im Haupt-ADS aktualisiert Remote-Ziele **nicht** zuverlässig.

1. Bei der Gruppe des Remote-Ziels auf **Manage** klicken → dort *Configuration → Instance Deployment* → **Fetch Latest**.
2. ADS auf dem Remote-Ziel neu starten, damit die Templates neu eingelesen werden:
   ```bash
   sudo su -l amp -c "ampinstmgr restart ADS01"
   ```
3. Prüfen, ob die Dateien angekommen sind:
   ```bash
   ls /home/amp/.ampdata/instances/ADS01/Plugins/ADSModule/DeploymentTemplates/BREAKER296-AMPTemplates-main/
   ```
4. Notfalls einzelne Dateien direkt laden:
   ```bash
   T=/home/amp/.ampdata/instances/ADS01/Plugins/ADSModule/DeploymentTemplates/BREAKER296-AMPTemplates-main
   curl -fsSL https://raw.githubusercontent.com/BREAKER296/AMPTemplates/main/<datei> -o "$T/<datei>" && chown amp:amp "$T/<datei>"
   ```

### Bestehende Instanz auf neue Template-Version bringen

Eine Instanz kopiert das Template beim Anlegen in `GenericModule.kvp` + `configmanifest.json` und aktualisiert sich **nicht** selbst.

- **Einfach:** Instanz löschen und neu anlegen (Einstellungen neu eintragen).
- **Ohne Neuanlage:** Instanz stoppen, Backup von `GenericModule.kvp` / `configmanifest.json` anlegen, die betroffenen Zeilen per Skript ersetzen, Instanz starten. Die Anleitungen der Templates enthalten fertige Befehle.
- Hilfsskripte (`*.sh`), die beim **Update** aus diesem Repo geladen werden, sind sofort aktuell – dafür reicht *Update* in der Instanz.

### Aufbau des Repos

```
manifest.json            ← Pflicht! Ohne diese Datei ignoriert AMP das Repo
README.md                ← diese Datei (wird von AMP ignoriert)
docs/                    ← Anleitungen pro Template (wird von AMP ignoriert)

open2077.kvp             ← Template OPEN//77
open2077config.json
open2077metaconfig.json
open2077ports.json
open2077updates.json
open2077-tools.sh / .ps1 ← Installation, Auto-Update, Einladungscodes
open2077-amp-console.sh  ← Startskript: RCON-Brücke, Banner/Icon

acevo.kvp                ← Template Assetto Corsa EVO
acevoconfig.json
acevometaconfig.json
acevoports.json
acevoupdates.json
acevo-start.sh           ← Startskript: Konfig erzeugen, Wine/Xvfb, Ausgabefilter
```

Regeln: Template-Dateien liegen **direkt im Hauptverzeichnis**; jedes Template hat ein eigenes Präfix (`open2077…`, `acevo…`).

### ⚠️ Allgemeine Stolpersteine (AMP & Git)

| Problem | Ursache / Lösung |
|---|---|
| Template erscheint nicht | `manifest.json` fehlt – ohne sie ignoriert AMP fremde Repos. |
| Template erscheint nicht (2) | Pflichtfelder in der `.kvp` fehlen (`Meta.AppConfigId`, `Meta.ConfigVersion`) oder ungültige Werte (`Meta.ConfigReleaseState=Experimental`). AMP überspringt fehlerhafte Templates **stillschweigend**. |
| Repo umbenannt → nichts mehr da | Eintrag in *Configuration Repositories* muss exakt zum Repo-Namen passen. |
| „Config manifest file does not exist“ beim Anlegen | Das Remote-ADS hat die neuen Dateien noch nicht – siehe *Mehrere Server*. |
| Neue Version kommt nicht an | ADS hält Templates im Speicher → nach *Fetch Latest* ADS neu starten. |
| „Rate Limited“ beim Login | Zu viele ADS-Neustarts/Logins hintereinander – 5–10 Minuten warten. |
| Backslashes in Update-Befehlen kaputt | AMP reicht `\` in `UpdateSourceArgs` nicht wie erwartet weiter (`\n` kommt wörtlich an). Deshalb steckt alle Logik in eigenen Skripten, die per `FetchURL` von `raw.githubusercontent.com` geladen werden. |
| `Console.ThrowawayMessageRegex` greift nicht | Bei bestehenden Instanzen nicht verlässlich – Filter besser im Startskript. |
| Docker umgeht `ufw` | Von AMP veröffentlichte Ports sind trotz `ufw` erreichbar → Ports in der **Hoster-Firewall** steuern (z. B. IONOS *Netzwerk → Firewall-Richtlinien*). |

---

## 🇬🇧 English

### Adding the repo to AMP

1. In the main AMP panel (ADS) open **Configuration → Instance Deployment → Configuration Repositories**.
2. Add a new line:
   ```
   BREAKER296/AMPTemplates:main
   ```
   Do **not** remove the existing lines (`CubeCoders/AMPTemplates:main` etc.), or the official games disappear.
3. Click **Fetch Latest**.
4. Under **Create Instance** the templates appear with a prefix, e.g. **"BREAKER296 / Open2077 …"** or **"BREAKER296 / Assetto Corsa EVO (Linux / Wine)"**, sorted under **B**.

### Several servers (remote targets, e.g. amp01 + amp02)

Every ADS keeps **its own copy** of the templates. *Fetch Latest* on the main ADS does **not** reliably update remote targets.

1. Click **Manage** on the remote target's group → *Configuration → Instance Deployment* → **Fetch Latest**.
2. Restart the ADS on the remote target so it re-reads the templates:
   ```bash
   sudo su -l amp -c "ampinstmgr restart ADS01"
   ```
3. Check that the files arrived:
   ```bash
   ls /home/amp/.ampdata/instances/ADS01/Plugins/ADSModule/DeploymentTemplates/BREAKER296-AMPTemplates-main/
   ```
4. If needed, download single files directly:
   ```bash
   T=/home/amp/.ampdata/instances/ADS01/Plugins/ADSModule/DeploymentTemplates/BREAKER296-AMPTemplates-main
   curl -fsSL https://raw.githubusercontent.com/BREAKER296/AMPTemplates/main/<file> -o "$T/<file>" && chown amp:amp "$T/<file>"
   ```

### Bringing an existing instance to a new template version

An instance copies the template into `GenericModule.kvp` + `configmanifest.json` when it is created and does **not** update itself.

- **Simple:** delete and recreate the instance (re-enter the settings).
- **Without recreating:** stop the instance, back up `GenericModule.kvp` / `configmanifest.json`, replace the affected lines with a script, start the instance. The template guides contain ready-made commands.
- Helper scripts (`*.sh`) downloaded from this repo during **Update** are current immediately – *Update* in the instance is enough.

### Repository layout

```
manifest.json            ← required! AMP ignores the repo without it
README.md                ← this file (ignored by AMP)
docs/                    ← per-template guides (ignored by AMP)

open2077.kvp             ← OPEN//77 template
open2077config.json
open2077metaconfig.json
open2077ports.json
open2077updates.json
open2077-tools.sh / .ps1 ← install, auto-update, invite codes
open2077-amp-console.sh  ← start script: RCON bridge, banner/icon

acevo.kvp                ← Assetto Corsa EVO template
acevoconfig.json
acevometaconfig.json
acevoports.json
acevoupdates.json
acevo-start.sh           ← start script: build config, Wine/Xvfb, output filter
```

Rules: template files live **in the repository root**; every template has its own prefix (`open2077…`, `acevo…`).

### ⚠️ General pitfalls (AMP & Git)

| Problem | Cause / fix |
|---|---|
| Template does not show up | `manifest.json` is missing – AMP ignores third-party repos without it. |
| Template does not show up (2) | Required `.kvp` keys missing (`Meta.AppConfigId`, `Meta.ConfigVersion`) or invalid values (`Meta.ConfigReleaseState=Experimental`). AMP skips broken templates **silently**. |
| Repo renamed → everything gone | The entry in *Configuration Repositories* must match the repo name exactly. |
| "Config manifest file does not exist" when creating | The remote ADS does not have the new files yet – see *Several servers*. |
| New version does not arrive | ADS keeps templates in memory → restart the ADS after *Fetch Latest*. |
| "Rate Limited" on login | Too many ADS restarts/logins in a row – wait 5–10 minutes. |
| Backslashes in update commands break | AMP does not pass `\` in `UpdateSourceArgs` as expected (`\n` arrives literally). All logic therefore lives in separate scripts loaded via `FetchURL` from `raw.githubusercontent.com`. |
| `Console.ThrowawayMessageRegex` has no effect | Not reliable for existing instances – filter in the start script instead. |
| Docker bypasses `ufw` | Ports published by AMP are reachable despite `ufw` → control ports in the **hoster firewall** (e.g. IONOS *Network → Firewall policies*). |

---

## Links

- CubeCoders AMP templates: https://github.com/CubeCoders/AMPTemplates
- Community templates (Greelan): https://github.com/Greelan/AMPTemplates

Nutzung auf eigenes Risiko · Use at your own risk · MIT License
