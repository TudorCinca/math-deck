# MathDeck (Flutter) — Beta

App Flutter professionale (beta) per allenare il calcolo mentale con carte, vincoli e timer.  
Pensata per ragazzi di medie/superiori.

## Funzionalità incluse
- Menu iniziale professionale
- Login / Registrazione / Ospite (demo locale con `shared_preferences`)
- **Verifica email** (codice di verifica demo, stato verificato/non verificato nel profilo)
- Campagna (12 livelli)
- Arcade Infinita (generatori con livelli sempre risolvibili, 3 difficoltà)
- Timer, vincoli (operatore vietato / usa tutte le carte), soluzione/hint
- Profilo con XP, livello, badge, progressi
- Schermata Pro con piani (Free / Pro Mensile 4,99€ / Pro Settimanale 2,49€ / Scuola)
- Benefici Pro reali nell’app (sblocco livelli 7-12, difficoltà Media/Difficile, hint illimitati)
- UI dark professionale

## Requisiti
- Flutter SDK 3.22+ (consigliato)
- Dart 3.3+

## Avvio rapido (sviluppo)
1. Installa Flutter: https://docs.flutter.dev/get-started/install
2. Nella cartella del progetto genera le piattaforme (una sola volta):
   ```bash
   flutter create --project-name mathdeck --org com.mathdeck .
   ```
   > Questo comando aggiunge `android/`, `ios/`, `web/`, ecc. senza sovrascrivere `lib/` e `pubspec.yaml` esistenti.
3. Installa dipendenze:
   ```bash
   flutter pub get
   ```
4. Avvia l’app:
   ```bash
   flutter run
   ```

## Build per pubblicazione (oggi)

### Android (Google Play - AAB)
1. Crea la chiave di firma (una volta):
   ```bash
   keytool -genkey -v -keystore upload-keystore.jks -keyalg RSA -keysize 2048 -validity 10000 -alias upload
   ```
2. Configura `android/key.properties` e la signing config in `android/app/build.gradle` (guida ufficiale: https://docs.flutter.dev/deployment/android).
3. Imposta nome/icona/app id:
   - App ID: `com.mathdeck.mathdeck` (o il tuo)
   - Nome app: `MathDeck`
4. Genera build:
   ```bash
   flutter build appbundle --release
   ```
   Output: `build/app/outputs/bundle/release/app-release.aab`

### iOS (App Store - IPA)
1. Su macOS con Xcode installato:
   ```bash
   flutter build ipa --release
   ```
2. Carica con Xcode/Transporter su App Store Connect.
   Guida: https://docs.flutter.dev/deployment/ios

## Checklist store (importante)
- [ ] Imposta `applicationId` (Android) / Bundle ID (iOS) definitivo
- [ ] Cambia nome app e icona (usa `flutter_launcher_icons` se vuoi)
- [ ] Aggiorna versione in `pubspec.yaml` (`version: x.y.z+build`)
- [ ] Crea Privacy Policy (l’app salva dati solo in locale nella beta; se aggiungi analytics/login cloud va aggiornata)
- [ ] Aggiungi schermate store, descrizione, categoria (Education / Puzzle)
- [ ] Testa su device reali Android+iOS

## Nota su login e dati (beta)
- Login/registrazione sono **demo locale** (salvataggio su dispositivo).
- La verifica email è implementata come **flusso reale nell'app** (codice di verifica), ma in beta il codice viene mostrato localmente (senza invio email backend). In produzione collega un provider email/auth (Firebase Auth, Supabase, ecc.).
- Nessun backend richiesto per la beta.
- I prezzi Pro mostrati (4,99€/mese, 2,49€/settimana) sono i prezzi di listino previsti: per l'acquisto reale collega Google Play Billing / App Store In-App Purchase (es. RevenueCat).

## Struttura
- `lib/main.dart` — entrypoint
- `lib/screens/home_shell.dart` — menu/login/profilo/pro
- `lib/screens/game_screen.dart` — gameplay campagna/arcade
- `lib/services/game_logic.dart` — valutatore, solver, generatore livelli
- `lib/services/storage_service.dart` — persistenza locale
- `lib/data/levels.dart` — livelli campagna + curiosità
- `lib/widgets/playing_card_widget.dart` — carta UI

## Prossimi step consigliati (post-pubblicazione)
- Firebase/Supabase auth reale + sync cloud
- Telemetria (Crashlytics/Analytics) con consenso
- Sfide giornaliere e leaderboard
- Modalità classe/torneo per scuole
- Acquisti in-app (RevenueCat / StoreKit / Play Billing) per Pro
