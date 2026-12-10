# CLAUDE.md — VG Kiosk Aalter

Contextbestand voor Claude (AI-assistent). Lees dit bij het starten van een nieuwe sessie over dit project.

---

## Wat doet de app?

**Meeting room kiosk display** voor de Winsol-vestiging in Aalter.  
Oude iPads (iOS 12.5.8) hangen permanent aan de muur bij de vergaderzalen en tonen de dagplanning van die zaal in real time.

Twee vergaderzalen:
- **Balie Aalter** (16P) → mailbox `VG_BALIE_AALTER@winsol.eu`
- **Verdiep Aalter** (8P) → mailbox `VG_Verdieping_Aalter@winsol.eu`

Functies: tijdlijn 7u–19u, kleurcodes vrij/bezet/verleden, tabs om van zaal te wisselen, audio + visueel alert bij 10 en 5 minuten voor het einde van een vergadering.

---

## Architectuur (geen server, volledig gratis)

```
Microsoft 365 (Graph API)
   ↓  Power Automate (elke 5–10 min)
GitHub Gist  ←  PATCH events.json
   ↓  fetch (elke minuut)
index.html op GitHub Pages
   ↓
iPad (Safari, kiosk-modus)
```

**Geen Wrangler. Geen Cloudflare.** De app is een statische single-file HTML op GitHub Pages — geen build-stap, geen server.

---

## Bestanden en locaties

| Bestand | Locatie | Doel |
|---|---|---|
| `index.html` | GitHub Pages + OneDrive | De volledige kiosk-app (HTML/CSS/JS in één file) |
| `push.ps1` | OneDrive only | PowerShell-script om te committen en pushen naar GitHub |
| `README.md` | GitHub + OneDrive | IT-documentatie (architectuur, iPad-setup, troubleshooting) |
| `CLAUDE.md` | GitHub + OneDrive | Dit bestand — context voor AI-sessies |
| `.gitignore` | GitHub + OneDrive | Houdt `*.zip` en tijdelijke files buiten de repo |

**GitHub-repo:** `https://github.com/Winsol-Belgie/KIOSK_VG_AALTER`  
**GitHub Pages URL:** `https://winsol-belgie.github.io/KIOSK_VG_AALTER/`  
**Lokale werkmap:** `C:\Users\gwennv\OneDrive - WINSOL\_Gwenn\DOCS\AI\VG_KIOSK`  
*(OneDrive-map = git working directory, branch `main`)*

---

## Geheimen en instellingen (namen — geen waarden)

| Naam | Waar opgeslagen | Waarvoor |
|---|---|---|
| GitHub Personal Access Token | Power Automate → HTTP action → Authorization header | Schrijven naar de Gist (`Bearer <token>`) |
| Gist ID | `CONFIG.dataUrl` in `index.html` | URL van de publieke Gist |
| Graph API connectie | Power Automate → verbinding "Office 365" | Lezen van de kamerkalenders via Graph |
| Kamer-e-mailadressen | `README.md` (IT-sectie) | Mailboxen waarvan de kalender gelezen wordt |

> **⚠️ Token-regel:** het GitHub-token staat ALLEEN in de Power Automate HTTP-actie. Nooit in de repo (GitHub trekt het direct in). Flow-exports (`.zip`) mogen NOOIT naar de publieke repo.

---

## Power Automate flow

**Flownaam:** `Roomdisplay Balie Aalter`  
**Eigenaar:** gwenn.vanthournout@winsol.eu  
**Interval:** elke 5–10 minuten (Recurrence trigger)  
**Concurrency Control:** AAN, degree = 1 (voorkomt 409 Conflict-fouten op de Gist)

Stappen:
1. `GET-VG-BALIE-KALENDER` — Graph API calendarView voor Balie
2. `GET-VG-VERDIEPING-KALENDER` — Graph API calendarView voor Verdiep
3. `Compose` — bouwt JSON `{"synced":"...","balie":[...],"verdiep":[...]}`
4. `PATCH Gist` — HTTP PATCH naar GitHub Gist API

Vereiste Graph-permissie per mailbox: **FullAccess of ReadItems** (via IT/Exchange PowerShell toekennen).

---

## Publiceren (workflow)

```powershell
# Vanuit de werkmap:
.\push.ps1
# → toont wijzigingen, vraagt bevestiging, vraagt commit-bericht, pusht naar main
```

GitHub Pages publiceert automatisch vanuit de `main`-branch (root). Geen build, geen deploy-pipeline.

---

## iOS 12 / Safari 12 beperkingen (belangrijk bij code-aanpassingen)

- **Geen** optional chaining `?.` → gebruik `&&`-checks
- **Geen** nullish coalescing `??` → gebruik `||` of expliciete checks
- `const`-arrow-functions worden **niet gehoist** → definieer hulpfuncties (`isToday`, ...) vóór de functies die ze aanroepen
- Web Audio API vereist een gebruikersgebaar om te activeren → `touchstart`-listener voor `unlockAudio()`
- `localStorage` werkt, maar in try/catch wrappen (strikt modus op sommige iPads)

---

## Stand van zaken (december 2026)

Alles werkt:
- Beide vergaderzalen tonen live data
- Tabs om van zaal te wisselen; keuze bewaard in localStorage per iPad
- Audio + visueel alert bij 10 en 5 min voor meeting-einde
- Power Automate draait stabiel met Concurrency Control (degree=1)
- Throttling-mail ontvangen op 20/11/2026 (eenmalig, door overlap vóór de concurrency-fix) — geen actie nodig

Optioneel nog te doen:
- Interval verhogen van 5 naar 10 minuten als throttling terugkomt
- Eventueel token roteren als het verloopt (GitHub stuurt een mail)

---

## Hoe verder in een nieuwe sessie

1. Lees dit bestand
2. Lees `README.md` voor IT-context
3. Lees `index.html` CONFIG-blok bovenaan voor huidige instellingen
4. Gebruik `push.ps1` om wijzigingen te publiceren
