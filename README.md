# KaleeClone (Flutter iOS & Android)

Clean-room Flutter implementation of an AI-powered calorie & macro tracker with:
- Offline-first SQLite storage (`sqflite`)
- Arabic (`RTL`) & English (`LTR`) localization
- Mifflin-St Jeor BMR/TDEE & macro goal calculation
- Multimodal meal scanning (Photo + Text) powered by Google Gemini REST API (user-supplied API key in Settings)
- Automated unsigned `.ipa` build workflow via GitHub Actions (`macos-latest`)

## Build Unsigned `.ipa` via GitHub Actions
1. Run `.\build_via_github.ps1` inside `kalee_ios_app` to push to your GitHub repo (`main` branch).
2. Open the **Actions** tab in GitHub and wait for `Build Unsigned iOS IPA` to finish.
3. Download the `KaleeClone-unsigned-ipa` artifact (`KaleeClone-unsigned.ipa`) and sideload it using **Sideloadly** or **AltStore**.
