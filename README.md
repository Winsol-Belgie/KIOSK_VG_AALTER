# KIOSK_VG_AALTER — Meeting Room Display

Kiosk-weergave voor de vergaderzalen **Balie Aalter (16P)** en **Verdiep Aalter (8P)** in Aalter.  
Toont de dagplanning live op een iPad die permanent in de gang hangt.

---

## Inhoudsopgave

1. [Hoe werkt het — overzicht](#1-hoe-werkt-het--overzicht)
2. [Architectuur en datastroom](#2-architectuur-en-datastroom)
3. [Bestanden in deze repository](#3-bestanden-in-deze-repository)
4. [Configuratie aanpassen](#4-configuratie-aanpassen)
5. [iPad instellen (kiosk)](#5-ipad-instellen-kiosk)
6. [Onderhoud en problemen oplossen](#6-onderhoud-en-problemen-oplossen)
7. [Kosten](#7-kosten)
8. [Continuïteit — wat als Gwenn er niet meer is?](#8-continuïteit--wat-als-gwenn-er-niet-meer-is)

---

## 1. Hoe werkt het — overzicht

```
Office 365 / Exchange
  Vergaderzaal: VG_Balie_Aalter@winsol.eu
  Vergaderzaal: VG_Verdieping_Aalter@winsol.eu
         │
         ▼  (elke 10 minuten)
Power Automate flow "Roomdisplay Balie Aalter"
  → Microsoft Graph API: GET calendarView (beide zalen)
  → Combineert resultaat tot één JSON
  → HTTP PATCH → GitHub Gist (publieke opslag)
         │
         ▼
GitHub Gist (gratis, publiek leesbaar, geen login nodig)
  URL: https://gist.github.com/GwennVanthournout/de0ae2431d0ad466bf3dd9a4497313ae
         │
         ▼  (elke 1 minuut door de browser opgehaald)
GitHub Pages — index.html
  URL: https://winsol-belgie.github.io/KIOSK_VG_AALTER/
         │
         ▼
iPad (Safari, kiosk-modus via Guided Access)
```

De HTML-pagina heeft **geen login nodig** en werkt volledig standalone. De iPad heeft enkel wifi nodig.

---

## 2. Architectuur en datastroom

### 2.1 Power Automate flow

**Naam:** "Roomdisplay Balie Aalter"  
**Eigenaar:** gwenn.vanthournout@winsol.eu  
**Trigger:** Recurrence — elke 10 minuten  

De flow voert 4 stappen uit:

**Stap 1 — GET-VG-BALIE-KALENDER**  
HTTP GET naar Microsoft Graph API:
```
GET https://graph.microsoft.com/v1.0/users/VG_Balie_Aalter@winsol.eu/calendarView
  ?startDateTime=[vandaag]
  &endDateTime=[vandaag + 14 dagen]
  &$select=subject,start,end,attendees,organizer
  &$orderby=start/dateTime
  &$top=50
```
Verbinding loopt via de Office 365-connector, geauthenticeerd als `gwenn.vanthournout@winsol.eu`. Dit account heeft leesrechten op de agenda van VG_Balie_Aalter.

**Stap 2 — GET-VG-VERDIEPING-KALENDER**  
Identieke HTTP GET, maar voor `VG_Verdieping_Aalter@winsol.eu`. Dit account heeft eveneens leesrechten (ingesteld door IT).

**Stap 3 — Compose**  
Combineert beide resultaten tot één JSON-object:
```json
{
  "synced": "2026-07-08T09:00:00Z",
  "balie":   [ { ...meeting... }, { ...meeting... } ],
  "verdiep": [ { ...meeting... } ]
}
```

**Stap 4 — HTTP PATCH naar GitHub Gist**  
Schrijft de JSON naar de Gist via de GitHub API:
```
PATCH https://api.github.com/gists/de0ae2431d0ad466bf3dd9a4497313ae
Authorization: token ghp_...
```
Het token staat opgeslagen in de Authorization-header van deze actie, nergens anders.

---

### 2.2 GitHub Gist

**URL:** https://gist.github.com/GwennVanthournout/de0ae2431d0ad466bf3dd9a4497313ae  
**Eigenaar:** GitHub-account GwennVanthournout (= gwenn.vanthournout@winsol.eu)  
**Bestand:** `events.json`  
**Zichtbaarheid:** Publiek — iedereen kan lezen, niemand kan schrijven zonder token

De Gist fungeert als tussenopslag. Power Automate schrijft, de iPad leest. Er is geen server, geen database en geen authenticatie nodig aan de lezerskant.

---

### 2.3 GitHub Pages — index.html

**Repository:** https://github.com/Winsol-Belgie/KIOSK_VG_AALTER  
**Eigenaar:** GitHub-organisatie Winsol-Belgie  
**Live URL:** https://winsol-belgie.github.io/KIOSK_VG_AALTER/  

De HTML-pagina doet het volgende:

- Haalt elke minuut de Gist-URL op (met cache-busting `?_t=timestamp`)
- Toont een tabblad per zaal (Balie / Verdiep) — keuze wordt onthouden via localStorage op de iPad
- Tekent een dagkalender van 7u tot 19u, schaalbaar naar de schermhoogte
- Kleurt meetings geel (toekomstig), rood (nu bezig), grijs (voorbij)
- Toont aantal aanwezigen: `Naam (3p)` of `Naam (3p + 1opt)`
- Geeft een geluidssignaal + schermbericht bij 10 en 5 minuten voor het einde van een meeting
- Gaat automatisch terug naar vandaag na 2 minuten inactiviteit
- Schakelt automatisch over naar de nieuwe dag om middernacht
- Werkt via swipe (links/rechts) voor dag-navigatie

De pagina draait volledig in de browser — **geen server, geen AI, geen externe diensten**.

---

### 2.4 Verwerking: waar gebeurt wat?

| Stap | Waar | Wie/wat voert het uit |
|---|---|---|
| Agenda-data ophalen | Microsoft cloud | Power Automate + Graph API |
| JSON samenstellen | Microsoft cloud | Power Automate Compose-stap |
| JSON opslaan | GitHub servers | Power Automate → Gist |
| Weergave berekenen | iPad (browser) | JavaScript in index.html |
| Klok, timer, swipe | iPad (browser) | JavaScript in index.html |
| Geluidssignalen | iPad (luidspreker) | Web Audio API in browser |

Er is **geen backend, geen database, geen AI** betrokken bij de werking van de kiosk.

---

## 3. Bestanden in deze repository

| Bestand | Doel |
|---|---|
| `index.html` | De volledige kiosk-applicatie — één zelfstandig HTML-bestand |
| `README.md` | Deze documentatie |

> ⚠️ **Niet toevoegen aan deze repository:**
> - Flow-exports (.zip) van Power Automate — deze bevatten het GitHub-token in de Authorization-header. GitHub detecteert dit automatisch en trekt het token in.
> - Enige bestanden met wachtwoorden, tokens of persoonlijke credentials

Bewaar de flow-export lokaal of in een **private** omgeving (bv. SharePoint).

---

## 4. Configuratie aanpassen

### Zalen toevoegen of wijzigen

Bovenaan `index.html`, in het `CONFIG`-blok:
```javascript
const CONFIG = {
  rooms: [
    { key: 'balie',   label: 'Balie Aalter',  sub: '16P' },
    { key: 'verdiep', label: 'Verdiep Aalter', sub: '8P'  }
    // Voeg hier een derde zaal toe indien gewenst
  ],
  refreshMinutes: 1,   // hoe vaak de pagina nieuwe data ophaalt (minuten)
  dayStart: 7,         // eerste uur op de tijdlijn
  dayEnd:   19         // laatste uur op de tijdlijn
};
```

Bij het toevoegen van een zaal moet ook de Power Automate flow worden uitgebreid (extra GET-stap + aanpassing Compose).

### Kleuren aanpassen

Bovenaan de `<style>`-sectie in `index.html`:
```css
:root {
  --band-dark:   #131313;   /* grijze banden (7-8u, pauze, 18-19u) */
  --band-light:  #5c5c5c;   /* actieve blokken (8-12:30u, 13:30-18u) */
  --past-bg:     #979797;   /* achtergrond afgelopen meetings */
  --past-fg:     #575757;   /* tekstkleur afgelopen meetings */
  --hour-line:   #cccccc;   /* kleur uurlijnen */
  --hour-label:  #ffffff;   /* kleur uurlabels */
}
```

### Pauzeband aanpassen

In de BANDS-array in `index.html` (zoek op `var BANDS`):
```javascript
var BANDS = [
  { start: 7,    end: 8,    css: 'var(--band-dark)'  },  // 07:00–08:00
  { start: 8,    end: 12.5, css: 'var(--band-light)' },  // 08:00–12:30
  { start: 12.5, end: 13.5, css: 'var(--band-dark)'  },  // 12:30–13:30 pauze
  { start: 13.5, end: 18,   css: 'var(--band-light)' },  // 13:30–18:00
  { start: 18,   end: 19,   css: 'var(--band-dark)'  }   // 18:00–19:00
];
```
Decimale uren: 12.5 = 12:30, 13.5 = 13:30.

### Inactiviteitstimer

```javascript
const INACTIVITY_MS = 2 * 60 * 1000;  // 2 minuten — aanpassen indien gewenst
```

### Hoeveel dagen vooruit ophalen

In Power Automate → flow → GET-stap → URI: verander het getal in `addDays(..., 14)`.

---

## 5. iPad instellen (kiosk)

### Eerste installatie

1. Open Safari op de iPad → ga naar `https://winsol-belgie.github.io/KIOSK_VG_AALTER/`
2. Tik op het Deel-icoontje → **Zet op beginscherm** → sla op als "Kiosk Aalter"
3. Sluit Safari → open de app via het beginscherm-icoontje (dit activeert fullscreen)

### Guided Access (kiosk-vergrendeling)

1. **Instellingen → Toegankelijkheid → Guided Access** → activeer, stel pincode in
2. Open de kiosk via het beginscherm-icoontje
3. Druk **3× op de thuisknop** (of zijknop op nieuwere iPads) → tik **Start**
4. Verlaten: 3× thuisknop → pincode → Stop

### Scherm nooit uitschakelen

**Instellingen → Beeldscherm en helderheid → Automatisch slot → Nooit**

### Geluid

iOS vereist één aanraking om audio te activeren. Na het openen van de kiosk-pagina volstaat één tik op het scherm. Daarna werken de geluidssignalen (10 min / 5 min voor het einde van een meeting) automatisch.

---

## 6. Onderhoud en problemen oplossen

### Data wordt niet ververst

1. Ga naar Power Automate → "Roomdisplay Balie Aalter" → Run history
2. Rode (Failed) entries? Meest voorkomende oorzaken:
   - **"Bad credentials"** → het GitHub-token is verlopen of ingetrokken → nieuw token aanmaken (zie sectie 8)
   - **Verbinding verlopen** → Office 365-verbinding opnieuw authenticeren met gwenn.vanthournout@winsol.eu (of het nieuwe beheer-account)
   - **"NotFound" op een zaal** → Graph API-rechten op de betreffende zaal-agenda zijn ingetrokken → IT moet leesrechten opnieuw toekennen

### Pagina toont "Laden..." en laadt niet

- Controleer of GitHub Pages actief is: ga naar de repository → Settings → Pages → "Your site is live at..."
- Controleer of de Gist bereikbaar is (open de Gist-URL in een browser)
- Herlaad de iPad-pagina manueel (exit Guided Access → herlaad → activeer Guided Access opnieuw)

### Verwijderde meeting verschijnt nog

Exchange-resource-mailboxen propageren verwijderingen met vertraging (~20–30 min). Dit is normaal gedrag en lost zichzelf op.

### Pagina gaat niet terug naar vandaag

De inactiviteitstimer (2 min) start opnieuw bij elke aanraking. Als Guided Access actief is en niemand het scherm aanraakt, werkt de timer gewoon.

---

## 7. Kosten

| Component | Kost |
|---|---|
| Power Automate | Inbegrepen in Microsoft 365-licentie van Winsol |
| Microsoft Graph API | Geen extra kost (inbegrepen in M365) |
| GitHub repository | Gratis (publieke repo onder Winsol-Belgie org) |
| GitHub Gist | Gratis |
| GitHub Pages | Gratis |
| iPad | Eenmalige hardware-aankoop |
| AI / externe diensten | **Geen** — de kiosk gebruikt geen AI of betaalde APIs |

**Totale maandelijkse kost voor de software: € 0**

---

## 8. Continuïteit — wat als Gwenn er niet meer is?

Dit is het kritieke hoofdstuk voor IT-beheer. Verschillende componenten zijn momenteel gekoppeld aan persoonlijke accounts van Gwenn Vanthournout. Hieronder staan de risico's en de aanbevolen oplossingen.

---

### 8.1 Overzicht van afhankelijkheden per account

| Component | Gekoppeld aan | Risico bij vertrek |
|---|---|---|
| Power Automate flow | gwenn.vanthournout@winsol.eu | Flow stopt als account wordt uitgeschakeld |
| Office 365-verbinding in flow | gwenn.vanthournout@winsol.eu | Authenticatie vervalt → "Bad credentials" |
| Graph API-rechten (Balie) | gwenn.vanthournout@winsol.eu | Leestoegang tot agenda vervalt |
| Graph API-rechten (Verdiep) | gwenn.vanthournout@winsol.eu | Leestoegang tot agenda vervalt |
| GitHub Gist (data-opslag) | Persoonlijk GitHub-account GwennVanthournout | Gist verdwijnt als account wordt verwijderd |
| GitHub Personal Access Token | Persoonlijk GitHub-account GwennVanthournout | Token vervalt met account |
| GitHub repository | Winsol-Belgie organisatie | ✅ Geen risico — staat op org-niveau |

---

### 8.2 Struikelblok 1 — Power Automate flow

**Probleem:** De flow draait onder Gwenns persoonlijke M365-account. Als dit account wordt uitgeschakeld of verwijderd, stopt de flow.

**Symptoom:** Run history toont "Failed" / pagina toont verouderde data of geen data.

**Oplossing:**
1. Exporteer de flow vanuit Power Automate → My flows → Export (bewaar lokaal, **niet in de publieke repo**)
2. Importeer de flow in een ander account (bv. een functioneel/shared account van IT of een opvolger)
3. Stel de Office 365-verbinding opnieuw in met het nieuwe account
4. Zorg dat het nieuwe account leesrechten heeft op beide zaal-agenda's (zie 8.3)
5. Maak een nieuw GitHub-token aan (zie 8.4) en plak dit in de HTTP-actie

---

### 8.3 Struikelblok 2 — Graph API-rechten op de vergaderzalen

**Probleem:** Het account dat de flow uitvoert moet expliciete **leesrechten** hebben op de agenda van elke vergaderzaal. Dit staat los van de gewone boeking-rechten in Outlook.

**Huidige situatie:** gwenn.vanthournout@winsol.eu heeft deze rechten. IT heeft ze manueel toegekend.

**Oplossing bij overdracht:**
IT-beheerder voert dit uit in Exchange Admin Center of via PowerShell voor het nieuwe beheer-account (vervang `nieuw.account@winsol.eu`):

```powershell
# Balie Aalter
Add-MailboxPermission -Identity "VG_Balie_Aalter@winsol.eu" `
  -User "nieuw.account@winsol.eu" -AccessRights ReadPermission -InheritanceType All

# Verdiep Aalter
Add-MailboxPermission -Identity "VG_Verdieping_Aalter@winsol.eu" `
  -User "nieuw.account@winsol.eu" -AccessRights ReadPermission -InheritanceType All
```

Of via Exchange Admin Center → Recipients → Resources → [zaal] → Delegates → voeg account toe.

---

### 8.4 Struikelblok 3 — GitHub Personal Access Token

**Probleem:** Het token waarmee de flow naar de Gist schrijft, is aangemaakt op het **persoonlijk GitHub-account van Gwenn** (GwennVanthournout). Als dit account wordt verwijderd of het token wordt ingetrokken, stopt de datastroom.

**Symptoom:** Power Automate toont "Bad credentials" op de laatste HTTP-stap.

**Oplossing:**
1. Maak een nieuw GitHub-account aan voor Winsol IT (of gebruik een bestaand functioneel account)
2. Maak een nieuw Personal Access Token aan: GitHub → Settings → Developer settings → Personal access tokens → scope: `gist`
3. Kies "No expiration" (of stel een reminder in voor verlenging)
4. Plak het nieuwe token in de Authorization-header van de HTTP-stap in Power Automate: `token ghp_XXXX`

**Alternatief (aanbevolen op lange termijn):** Verplaats de Gist naar een organisatie- of functioneel account zodat het niet afhankelijk is van een persoon.

---

### 8.5 Struikelblok 4 — GitHub Gist

**Probleem:** De Gist staat op het persoonlijk account GwennVanthournout. Als dit account wordt verwijderd, is de Gist weg en heeft de kiosk geen data meer.

**Symptoom:** Pagina toont "Kan data niet ophalen" / laadt eeuwig.

**Aanbevolen oplossing:** Maak een nieuwe Gist aan op een functioneel/org-account, pas de URL aan in `index.html` (CONFIG.dataUrl) en in de Power Automate flow (PATCH-URL).

---

### 8.6 Struikelblok 5 — iPad configuratie

**Probleem:** De iPad is geconfigureerd met een specifieke URL als beginscherm-snelkoppeling en Guided Access-pincode. Die pincode is momenteel alleen bekend bij de insteller.

**Aanbeveling:** Documenteer de Guided Access-pincode op een veilige plek (bv. IT-wachtwoordbeheer). Bij een nieuwe iPad of na een reset moet de volledige kiosk-setup opnieuw worden doorlopen (zie sectie 5).

---

### 8.7 Actielijst voor IT bij overdracht

Voer deze stappen uit **vóór** het deactiveren van gwenn.vanthournout@winsol.eu:

- [ ] Exporteer de Power Automate flow (lokaal bewaren, niet in publieke repo)
- [ ] Maak een functioneel GitHub-account of gebruik een bestaand IT-account
- [ ] Maak een nieuw GitHub Personal Access Token aan (scope: `gist`) op dat account
- [ ] Maak een nieuwe Gist aan op dat account; kopieer de huidige Gist-inhoud als startpunt
- [ ] Pas `CONFIG.dataUrl` in `index.html` aan naar de nieuwe Gist-URL
- [ ] Upload de aangepaste `index.html` naar de repository
- [ ] Importeer de flow in het nieuwe account
- [ ] Stel de Office 365-verbinding in met het nieuwe account
- [ ] Ken leesrechten toe op VG_Balie_Aalter en VG_Verdieping_Aalter voor het nieuwe account
- [ ] Plak het nieuwe GitHub-token in de HTTP-actie van de flow
- [ ] Test de flow manueel en controleer de Gist-URL
- [ ] Controleer de kiosk-weergave op de iPad

---

## Contacten bij problemen

| Rol | Account |
|---|---|
| Huidige beheerder flow & GitHub | gwenn.vanthournout@winsol.eu |
| GitHub-organisatie | Winsol-Belgie (github.com/Winsol-Belgie) |
| Exchange-beheer (rechten zalen) | IT-afdeling Winsol |
