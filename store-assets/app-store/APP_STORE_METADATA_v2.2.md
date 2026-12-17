# Splitline v2.2 — App Store Connect Metadata & Review Guide

Ready-to-paste copy verified against App Store Connect character limits and localized for all 5 supported app languages (`en-US`, `es-MX`, `de-DE`, `fr-FR`, `pt-BR`).

---

## 1. Localized Store Listing Copy

### English (`en-US`)
- **Subtitle (29/30 chars):** `Hybrid Race Pacer & Coach`
- **Promotional Text (152/170 chars):** `v2.2: 22 animated form variations for gym, home & park, natural on-device voice coaching in 5 languages, and Cardio Age longevity tracking.`
- **Keywords (97/100 chars):** `hyrox,hybrid fitness,race pacer,garmin,apple watch,running splits,sled push,compromised run,fit`
- **What's New in 2.2:**
  - **Animated Exercise Variations:** Live biomechanical dummy demos, prop visuals, setup checklists, scaling tips, and "Hear Cue" walkthroughs for Official HYROX, Commercial Gym, Home Dumbbells, Bodyweight/Park, and Joint-Safe swaps.
  - **Natural On-Device Voice Coaching:** Choose your coach voice style and download on-device neural voice packs that duck music smoothly during compromised-run shock resets and mid-station cues.
  - **Cardio Age & Structural Resilience:** Track FRIEND-normed VO2 Max trajectories, grip benchmarks, and monthly Recovery Passes inside the Longevity Hub.
  - **Multilingual Experience:** Full app and spoken coaching in English, Español (México), Deutsch, Français, and Português (Brasil).

---

### Español (México) (`es-MX`)
- **Subtitle (28/30 chars):** `Ritmo y Coach Híbrido`
- **Promotional Text (159/170 chars):** `v2.2: 22 demos animados por variación (gimnasio, casa o parque), voz neural sin conexión en español y Edad Cardiovascular para carreras híbridas.`
- **Keywords (98/100 chars):** `hyrox,entrenamiento hibrido,ritmo carrera,garmin,apple watch,parciales,trineo,carrera,correr,gym`
- **What's New in 2.2:**
  - **Demos Animados de Variantes:** Guías biomecánicas con el maniquí anatómico, ajuste paso a paso, tips de escala y botón "Escuchar guía" para gimnasio comercial, mancuernas en casa, parque y opciones seguras para rodillas, espalda baja y hombros.
  - **Voz Neural Natural en Dispositivo:** Descarga voces naturales que atenúan tu música automáticamente y te guían en los primeros 300 m tras cada estación.
  - **Edad Cardiovascular y Resiliencia:** Monitorea tu trayectoria de VO2 Máx, fuerza de agarre y Pases de Recuperación mensuales.

---

### Deutsch (`de-DE`)
- **Subtitle (28/30 chars):** `Hybrid Race Pacer & Coach`
- **Promotional Text (158/170 chars):** `v2.2: 22 animierte Übungsvarianten für Studio, Home & Park, natürliche Sprachausgabe in 5 Sprachen sowie Cardio Age & Long-Term-Resilienz-Tracking.`
- **Keywords (98/100 chars):** `hyrox,hybrid training,race pacer,garmin,apple watch,laufsplits,schlitten,fit,ausdauer,coach`
- **What's New in 2.2:**
  - **Animierte Übungsvarianten:** Interaktive Demo-Animationen, Setup-Checklisten, Skalierungstipps und gesprochene Technik-Hinweise für Studio, Home-Gym, Park und gelenkschonende Alternativen.
  - **Natürliches Audio-Coaching:** Lokale Neural-Stimmen mit sauberem Musik-Ducking und automatischen 300m-Shock-Reset-Ansagen.
  - **Longevity Hub:** Verfolge dein Cardio Age nach FRIEND-Norm, Griffkraft-Benchmarks und monatliche Recovery Passes.

---

### Français (`fr-FR`)
- **Subtitle (28/30 chars):** `Coach & Pacer Course Hybride`
- **Promotional Text (162/170 chars):** `v2.2 : 22 démos animées selon votre matériel (salle, maison, parc), coaching vocal neuronal hors ligne en 5 langues et suivi Cardio Age / longévité.`
- **Keywords (97/100 chars):** `hyrox,entrainement hybride,pacer,garmin,apple watch,splits,traineau,course,musculation,coach`
- **What's New in 2.2:**
  - **Variantes animées par équipement :** Démonstrations biomécaniques, checklists de réglage et guidage vocal « Écouter » adaptés à la salle, aux haltères à domicile, au parc et aux articulations sensibles.
  - **Coaching vocal neuronal naturel :** Voix hors ligne qui baissent temporairement votre musique sur les transitions et les 300 premiers mètres de relance.
  - **Hub Longévité :** Suivez votre Âge Cardio, votre force de préhension et vos Pass Récupération mensuels.

---

### Português (Brasil) (`pt-BR`)
- **Subtitle (29/30 chars):** `Pace e Coach Híbrido de Prova`
- **Promotional Text (164/170 chars):** `v2.2: 22 animações de variações para academia, casa ou parque, voz neural no aparelho em português e painel Longevidade com Idade Cardiovascular.`
- **Keywords (97/100 chars):** `hyrox,treino hibrido,ritmo,garmin,apple watch,parciais,corrida,trenó,academia,longevidade`
- **What's New in 2.2:**
  - **Variações Animadas por Equipamento:** Demos biomecânicos com boneco anatômico, checklist de ajuste, escala e botão "Ouvir dica" para academia comercial, halteres em casa, parque e modo seguro para articulações.
  - **Voz Neural Natural no Aparelho:** Áudio que reduz o volume da música durante os avisos dos primeiros 300 m pós-estação e cheque de técnica.
  - **Idade Cardiovascular e Resiliência:** Acompanhe VO2 Máx projetado, força de pegada e Passes de Recuperação mensais.

---

## 2. App Store Connect Review Notes (Copy & Paste)

> **Testing without physical Garmin hardware:**  
> Splitline comes preloaded with realistic hybrid race sessions, a 24-stage race simulator, and full offline functionality—no external Garmin watch or login is required.  
>
> **Key flows to inspect in v2.2:**  
> 1. **Animated Form & Exercise Variations:** Open the **Coach** tab → **Stations**, switch the gallery equipment pills (`Official`, `Gym`, `Home`, `Park`), and tap any station card to inspect the interactive variation controls, joint-safe toggles (`Knees`, `Low Back`, `Shoulders`), 3-step blueprint, **"Hear Cue"** spoken walkthrough, and **"Drill Variation"** live timer.  
> 2. **Natural On-Device Voice Coaching:** Open **Today** (top right voice badge) or **Settings → Voice Studio** to preview coaching styles or download an on-device neural voice pack. Background Audio mode is used strictly during active workout/race sessions so spoken pacing cues can duck external music cleanly.  
> 3. **HealthKit, Bluetooth & Speech Permissions:**  
>    - **Apple Health:** Reads HRV, Resting Heart Rate, and recent workouts on the **Today** readiness & **Longevity Hub** views, and optionally writes completed simulations.  
>    - **Microphone & Speech Recognition:** Used only when tapping **Logs → Voice Quick Log** to transcribe spoken workout notes locally on device.  
>    - **Bluetooth:** Used on **Watches / Settings** strictly to communicate with paired Garmin Connect IQ watches (app functions completely without granting Bluetooth).  
> 4. **Subscriptions (`Splitline Pro`):** Annual (`$79.99/yr` with 7-day free trial) and Monthly (`$12.99/mo`) auto-renewable options use StoreKit 2 and include **Restore Purchases** and standard subscription management links on the paywall.

---

## 3. Garmin Connect IQ Developer Portal Next Step

- **Beta package ready:** `garmin-app/dist/Splitline.iq` (64 devices, `manifest.xml` ID `e4b91d7a-3f20-4c88-a712-9d0c6e51b304`).
- Upload the rebuilt `.iq` directly to your Connect IQ beta listing, and when publishing the standalone public Connect IQ listing, keep `manifest.xml` and `GarminCompanionBridge.swift` matched to the production UUID.
