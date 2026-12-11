<p align="center">
  <img src="docs/media/banner.svg" width="100%" alt="Capture Cam: l'iPad fa da secondo schermo e da webcam del PC, insieme">
</p>

<p align="center">
  <a href="https://github.com/Vincisus/CaptureCam/releases/latest"><img src="https://img.shields.io/github/v/release/Vincisus/CaptureCam?label=ultima%20versione&color=ff6b4a&labelColor=0b0c10&style=for-the-badge" alt="Ultima versione"></a>
  <img src="https://img.shields.io/badge/iPadOS-17%2B-0b0c10?style=for-the-badge&logo=apple&logoColor=white&labelColor=0b0c10" alt="iPadOS 17 o successivo">
  <img src="https://img.shields.io/badge/Windows-11-0b0c10?style=for-the-badge&logo=windows11&logoColor=white&labelColor=0b0c10" alt="Windows 11">
  <img src="https://img.shields.io/badge/prezzo-gratis-0b0c10?style=for-the-badge&labelColor=ff6b4a" alt="Gratis">
  <a href="https://paypal.me/dammilpizzo"><img src="https://img.shields.io/badge/sostieni-PayPal-0b0c10?style=for-the-badge&logo=paypal&logoColor=white&labelColor=ff6b4a" alt="Sostieni Capture Cam con PayPal"></a>
</p>

<p align="center">
  <a href="https://github.com/Vincisus/CaptureCam/releases/latest/download/CaptureCam.ipa"><img src="https://img.shields.io/badge/%E2%AC%87%20%20iPad-CaptureCam.ipa-0b0c10?style=for-the-badge&labelColor=ff6b4a" alt="Scarica CaptureCam.ipa per iPad" height="52"></a>
  &nbsp;
  <a href="https://github.com/Vincisus/CaptureCam/releases/latest/download/CaptureCam-Windows.zip"><img src="https://img.shields.io/badge/%E2%AC%87%20%20PC-CaptureCam--Windows.zip-0b0c10?style=for-the-badge&labelColor=ff6b4a" alt="Scarica CaptureCam-Windows.zip per il PC" height="52"></a>
</p>

<p align="center"><sub>iPad con USB‑C e multi‑camera · Windows 11 · <a href="https://github.com/Vincisus/CaptureCam/releases">tutte le versioni</a></sub></p>

<p align="center">
  Usi l'iPad come secondo schermo del PC con una capture card HDMI → USB‑C?<br>
  Capture Cam mostra lo schermo del PC e <b>nello stesso momento</b> manda la fotocamera dell'iPad al PC via Wi‑Fi.<br>
  Windows la vede come una webcam vera, <b>«iPad Webcam»</b>: la scegli in Teams, Discord, Zoom, OBS o nella Fotocamera.
</p>

<br>

<p align="center">
  <img src="docs/media/how-it-works.svg" width="92%" alt="Il PC manda lo schermo all'iPad con la capture card; l'iPad rimanda la fotocamera al PC via Wi-Fi">
</p>

<br>

## Perché esiste

iPadOS lascia usare la fotocamera solo all'app in primo piano. App come Camo smettono di trasmettere appena apri il visualizzatore della capture card, e Safari tiene accesa una fotocamera alla volta. Capture Cam fa entrambe le cose **dentro la stessa app**. La capture card e la fotocamera girano in un'unica sessione multi‑camera di iPadOS, così nessuna delle due blocca l'altra.

<br>

## Installa Capture Cam in 7 passi

Servono due pezzi: l'app sull'iPad e la webcam virtuale sul PC. Si installano una volta sola.

**1. Scarica i due file.** Dalla pagina [**Ultima versione**](https://github.com/Vincisus/CaptureCam/releases/latest), sotto *Assets*, scarica sul PC **`CaptureCam.ipa`** (l'app per iPad) e **`CaptureCam-Windows.zip`** (la webcam per il PC).

**2. Installa la webcam sul PC.** Estrai lo zip in una cartella e fai doppio clic su **`INSTALLA.bat`**. Accetta il permesso di amministratore. Se Windows mostra *«PC protetto da Windows»*, clicca **Ulteriori informazioni** e poi **Esegui comunque**: i file non hanno una firma a pagamento. Alla fine compare il messaggio *«La webcam "iPad Webcam" è installata»*.

**3. Prendi iloader.** Le app che non passano dall'App Store si installano con un programma di *sideload*. Scarica [**iloader**](https://github.com/nab138/iloader/releases/latest) per Windows e installalo.

**4. Collega l'iPad al PC** con un cavo USB‑C, sbloccalo e tocca **Autorizza** quando chiede se fidarsi del computer.

**5. Installa l'app.** In iloader accedi con un Apple ID. Va bene uno gratuito, e conviene crearne uno apposta: vedi le [domande frequenti](#domande-frequenti). Seleziona l'iPad, clicca **Import IPA** e scegli `CaptureCam.ipa`. Dopo circa un minuto l'icona di Capture Cam compare sull'iPad.

**6. Autorizza l'app sull'iPad.**
- In *Impostazioni › Generali › VPN e gestione dispositivi* tocca l'Apple ID e poi **Autorizza**.
- In *Impostazioni › Privacy e sicurezza › Modalità sviluppatore* attivala, riavvia e conferma **Attiva**.

**7. Primo avvio.** Scollega il cavo, collega la capture card e apri **Capture Cam**. Accetta i permessi per **Fotocamera**, **Microfono** e **Rete locale**.

Fatto: tocca il pulsante della videocamera in basso a destra e sul PC scegli **«iPad Webcam»**.

> Con un Apple ID gratuito Apple fa scadere le app installate così **ogni 7 giorni**. Per rinnovarla ricollega l'iPad e rifai il passo 5: le impostazioni restano.

<br>

## Come si usa

| Gesto sul pulsante della videocamera | Cosa fa |
|---|---|
| **un tocco** | accende o spegne la webcam (il pulsante diventa rosso) |
| **tieni premuto** | apre il menu delle impostazioni |
| tocca lo schermo | il pulsante, che dopo qualche secondo si attenua, torna visibile |

Accanto al pulsante c'è l'indicatore della batteria: **verde con il fulmine** se l'iPad si sta caricando, bianco (rosso sotto il 20%) se non è in carica. Con la capture card nell'unica porta USB‑C l'iPad si carica solo se l'adattatore ha la ricarica passante, e così lo vedi subito.

Accanto al pulsante compare lo stato. *«Webcam accesa (Fotocamera anteriore, 1920×1080 30fps + capture) • 192.168.1.24:8081»* vuol dire che fotocamera e capture card vanno insieme.

### Il menu

| Voce | Cosa cambia |
|---|---|
| **Fotocamera** | anteriore, posteriore, grandangolo: tutte quelle che l'iPad ha |
| **Risoluzione** | 720p, 1080p, 1440p o 4K, fra quelle che la fotocamera supporta |
| **Fotogrammi al secondo** | 15, 24, 25, 30 o 60 fps |
| **Qualità immagine** | bassa, media o alta: più è alta, più dati passano sul Wi‑Fi |
| **Zoom** | 1×, 1,5×, 2×, 3× |
| **Immagine a specchio** | ribalta l'immagine che arriva al PC |
| **Effetti video Apple** | Center Stage (ti segue nell'inquadratura), sfocatura dello sfondo, luce studio e reazioni (👍 🎈 🎉…) |

Le scelte vengono salvate. Se l'iPad non riesce a dare risoluzione e fps scelti mentre mostra anche la capture card, Capture Cam usa il formato più vicino e lo scrive nello stato. Lo schermo del PC ha sempre la precedenza.

<br>

## Cosa serve

| Cosa | Serve |
|---|---|
| **iPad** | con USB‑C, iPadOS 17 o successivo e supporto multi‑camera, come iPad Pro M1 o successivi. Provato su iPad Pro 12,9" di 5ª generazione |
| **Capture card** | una qualsiasi HDMI → USB‑C compatibile UVC, quella che usi già |
| **PC** | Windows 11, 64 bit, sulla stessa rete Wi‑Fi dell'iPad |
| **Apple ID** | anche gratuito, per l'installazione |

<br>

## Domande frequenti

<details>
<summary><b>Perché non è sull'App Store?</b></summary>
<br>
Per pubblicare su App Store servono l'iscrizione al programma sviluppatori Apple (99 $ l'anno) e la revisione di Apple. Capture Cam resta gratis, quindi si installa con il sideload. Il codice è tutto qui, da leggere.
</details>

<details>
<summary><b>Devo usare il mio Apple ID principale?</b></summary>
<br>
No, ed è meglio di no. Crea un Apple ID gratuito solo per il sideload su <a href="https://account.apple.com">account.apple.com</a> e usalo in iloader. Sull'iPad resti collegato con il tuo account di sempre. Troppi accessi da strumenti esterni possono far bloccare temporaneamente un account da Apple.
</details>

<details>
<summary><b>Sul PC vedo «Ricerca dell'iPad…» e nessuna immagine.</b></summary>
<br>
Controlla che PC e iPad siano sulla stessa rete Wi‑Fi, che la webcam sia accesa (pulsante rosso) e che Capture Cam abbia il permesso <i>Rete locale</i> in <i>Impostazioni › Privacy e sicurezza › Rete locale</i>. Se la rete blocca il riconoscimento automatico, puoi indicare l'indirizzo che l'app mostra nello stato, da PowerShell come amministratore:<br><br>
<code>reg add HKLM\SOFTWARE\iPadWebcam /v Host /t REG_SZ /d 192.168.1.24 /f</code>
</details>

<details>
<summary><b>Compare «Webcam non disponibile».</b></summary>
<br>
L'iPad non riesce a far girare insieme la capture card e quella fotocamera con quel formato. Scegli una risoluzione o un numero di fps più bassi dal menu, oppure un'altra fotocamera. Su iPad senza supporto multi‑camera la webcam funziona solo con la capture card scollegata.
</details>

<details>
<summary><b>Come accendo la sfocatura dello sfondo?</b></summary>
<br>
Apple lascia decidere gli effetti all'utente dal Centro di Controllo. Tieni premuto il pulsante, poi <i>Effetti video Apple › Sfocatura, luce studio e altri effetti…</i>: si apre il pannello giusto, dove scegli <b>Ritratto</b> o <b>Luce studio</b>.
</details>

<details>
<summary><b>Posso vedere la webcam anche senza la webcam virtuale?</b></summary>
<br>
Sì. Con la webcam accesa apri nel browser del PC l'indirizzo che compare nello stato, per esempio <code>http://192.168.1.24:8081</code>. In OBS o VLC usa <code>http://192.168.1.24:8081/stream</code> come sorgente MJPEG.
</details>

<details>
<summary><b>Come tolgo tutto?</b></summary>
<br>
Sull'iPad tieni premuta l'icona › <b>Rimuovi app</b>. Sul PC fai doppio clic su <code>DISINSTALLA.bat</code> (è nello zip) e accetta il permesso di amministratore: toglie la webcam. Dopo un riavvio puoi cancellare anche la cartella <code>C:\ProgramData\iPadWebcam</code>.
</details>

<br>

## Per chi sviluppa

Il repository ha due parti.

**App per iPad** (Swift, UIKit, AVFoundation, Network.framework). È un fork di [Dongled](https://github.com/oddforms-design/Dongled).

| File | Cosa fa |
|---|---|
| `Dongled/CaptureManager.swift` | capture card; con la webcam accesa costruisce una `AVCaptureMultiCamSession` con capture card e fotocamera e sceglie i formati entro il budget hardware |
| `Dongled/WebcamStreamer.swift` | impostazioni della webcam, scelta del formato, JPEG con Core Image, server HTTP su `8081` e annuncio Bonjour `_ipadcam._tcp` |
| `Dongled/ViewController.swift` | schermo intero, pulsante webcam e menu delle impostazioni |

Il server risponde su `/` (pagina con l'immagine), `/stream` (MJPEG), `/raw` (JPEG preceduti dalla lunghezza su 4 byte, big‑endian) e `/snapshot`.

```bash
xcodebuild -project Dongled.xcodeproj -scheme Dongled -configuration Release \
  -sdk iphoneos -destination 'generic/platform=iOS' CODE_SIGNING_ALLOWED=NO build
```

**Webcam virtuale per Windows** (C++, Media Foundation), nella cartella [`windows/`](windows). È basata su [VCamSample](https://github.com/smourier/VCamSample). `MFCreateVirtualCamera` registra «iPad Webcam» per tutti gli utenti. `FrameReceiver` trova l'iPad con DNS‑SD, legge `/raw` e decodifica i JPEG con WIC. `FrameGenerator` li disegna con Direct2D a 1920×1080.

```powershell
cd windows
nuget restore VCamSample.sln
msbuild VCamSample.sln /m /p:Configuration=Release /p:Platform=x64
```

**Release.** Pubblicando su GitHub una release `vX.Y.Z`, l'azione [`release.yml`](.github/workflows/release.yml) compila l'IPA su macOS e la webcam su Windows, e allega da sola `CaptureCam.ipa` e `CaptureCam-Windows.zip`.

<br>

## Sostieni Capture Cam

Capture Cam è gratis e resta gratis. Se ti è utile, puoi offrire un caffè a chi lo sviluppa: aiuta a pagare il tempo per le prossime versioni.

<p align="center">
  <a href="https://paypal.me/dammilpizzo"><img src="https://img.shields.io/badge/Offrimi%20un%20caff%C3%A8-PayPal-0b0c10?style=for-the-badge&logo=paypal&logoColor=white&labelColor=ff6b4a" alt="Offrimi un caffè con PayPal" height="44"></a>
</p>

<br>

<p align="center"><sub>
  Capture Cam è un fork indipendente di <a href="https://github.com/oddforms-design/Dongled">Dongled</a> (© 2025 Oddforms Design LLC, licenza MIT); la webcam per Windows è basata su <a href="https://github.com/smourier/VCamSample">VCamSample</a> di Simon Mourier (MIT).<br>
  Non è affiliato con Oddforms Design né approvato da loro. «Dongled» e il suo logo sono marchi di Oddforms Design LLC e non sono usati da questa app.<br>
  Il codice è rilasciato con <a href="LICENSE">licenza MIT</a>.
</sub></p>
