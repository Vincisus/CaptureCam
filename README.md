# Capture Cam

**Usa l'iPad come secondo schermo del PC (tramite capture card USB‑C) e, nello stesso momento, come webcam del PC.**

Capture Cam è un fork non ufficiale di [Dongled](https://github.com/oddforms-design/Dongled) di Oddforms Design. Mostra a schermo intero il segnale di una capture card HDMI→USB‑C (UVC), come l'originale. In più trasmette la fotocamera dell'iPad al PC via Wi‑Fi, dove Windows la vede come una webcam normale chiamata **"iPad Webcam"**.

> Progetto indipendente: non è affiliato con Oddforms Design né approvato da loro. "Dongled" e il suo logo sono marchi di Oddforms Design LLC e non vengono usati da questa app.

## Come funziona

- **iPad:** capture card e fotocamera girano in un'unica `AVCaptureMultiCamSession`. iPadOS fa funzionare una sola sessione di cattura alla volta, e con due sessioni separate una blocca l'altra.
- **Rete:** l'app apre un piccolo server HTTP sulla porta `8081` e si annuncia in Bonjour come `_ipadcam._tcp`:
  - `/stream` MJPEG (browser, OBS, VLC)
  - `/raw` fotogrammi JPEG con lunghezza davanti (per la webcam virtuale di Windows)
  - `/snapshot` un singolo JPEG
- **PC (Windows 11):** una webcam virtuale Media Foundation trova l'iPad sulla rete locale e ne mostra le immagini. Funziona con Teams, Discord, Zoom, OBS, l'app Fotocamera, ecc.

## Requisiti

- iPad con USB‑C e supporto multi‑camera (testato su iPad Pro 12,9" 5ª gen., M1), iPadOS 17 o successivo
- Capture card HDMI→USB‑C UVC
- PC Windows 11 sulla stessa rete Wi‑Fi dell'iPad

## Installazione

### iPad

1. Scarica `CaptureCam.ipa` dall'ultima [release](https://github.com/Vincisus/Dongled/releases).
2. Installala con uno strumento di sideload ([iloader](https://github.com/nab138/iloader), SideStore, Sideloadly…) usando un Apple ID. Va bene anche uno gratuito, creato apposta.
3. Su iPad: **Impostazioni → Generali → VPN e gestione dispositivi**, autorizza l'Apple ID; poi **Privacy e sicurezza → Modalità sviluppatore** attiva.

Con un Apple ID gratuito l'app va rinnovata ogni 7 giorni, reinstallandola con lo stesso strumento.

### PC

Scarica dalla release lo zip **"iPad Webcam per PC"**, estrailo e avvia `INSTALLA.bat` (chiede i permessi di amministratore). Per toglierla: `DISINSTALLA.bat`.

## Uso

1. Collega la capture card e apri **Capture Cam**: compare lo schermo del PC.
2. Tocca il pulsante con la videocamera in basso a destra. Diventa rosso e mostra `Webcam accesa (… + capture)`.
3. Tieni premuto il pulsante per passare tra fotocamera frontale e posteriore.
4. Sul PC scegli **"iPad Webcam"** come fotocamera nell'app che vuoi usare.

## Compilazione

Il workflow GitHub Actions [`build-ipa.yml`](.github/workflows/build-ipa.yml) compila un'IPA non firmata a ogni push sul branch `webcam`. In locale: Xcode 16 o successivo, progetto `Dongled.xcodeproj`.

## Licenza e crediti

Il codice è basato su [Dongled](https://github.com/oddforms-design/Dongled), © 2025 Oddforms Design LLC, rilasciato con [licenza MIT](./LICENSE). Le modifiche di questo fork sono rilasciate con la stessa licenza. La webcam virtuale per Windows è basata su [VCamSample](https://github.com/smourier/VCamSample) di Simon Mourier (MIT).
