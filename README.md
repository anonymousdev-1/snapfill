<div align="center">

<img src="SnapFill/Assets.xcassets/AppIcon.appiconset/icon_1024.png" width="128" height="128" alt="SnapFill icon" />

# SnapFill

**Prefill the Snapchat streak restoration request form and submit it in one tap. 100% native iOS, no WebView.**

**Pré-remplir le formulaire de demande de restauration de streak Snapchat et le soumettre en un clic. 100 % natif iOS, sans WebView.**

[![Latest release](https://img.shields.io/github/v/release/anonymousdev-1/snapfill?include_prereleases&label=version&color=orange)](https://github.com/anonymousdev-1/snapfill/releases)
[![Downloads](https://img.shields.io/github/downloads/anonymousdev-1/snapfill/total?color=brightgreen)](https://github.com/anonymousdev-1/snapfill/releases)
![iOS](https://img.shields.io/badge/iOS-17%2B-black?logo=apple)
![iPhone & iPad](https://img.shields.io/badge/iPhone%20SE%20%E2%86%92%20iPad%20Pro%2013%22-adaptive-blue)
![Languages](https://img.shields.io/badge/languages-39-green)
![Native](https://img.shields.io/badge/UI-100%25%20native%20%C2%B7%200%20WebView-orange)

[**⬇️ Download the latest IPA / Télécharger la dernière IPA**](https://github.com/anonymousdev-1/snapfill/actions)

[English](#-english) · [Français](#-français)

> ⚠️ **Unofficial.** SnapFill is a personal helper for the Snapchat *Streak Restoration* request form. It is not affiliated with, endorsed by or sponsored by Snap Inc.; « Snapchat » is a trademark of its owner. Use it only for your own requests, in compliance with Snapchat's terms.
>
> ⚠️ **Non officiel.** SnapFill est un assistant personnel pour le formulaire de demande de *restauration de streak* Snapchat. Il n'est ni affilié à Snap Inc., ni approuvé ou sponsorisé par elle ; « Snapchat » est une marque de son propriétaire. Utilisez-le uniquement pour vos propres demandes, dans le respect des conditions de Snapchat.

</div>

---

## 📸 How it works / Comment ça marche

**English**
- SnapFill reproduces the Snapchat **Streak Restoration** request form in a **100 % native** SwiftUI interface (no WebView).
- Every field is **pre-filled automatically** from a **profile** configured in Settings: your email, your username, the account email, your mobile number and the description.
- **Several profiles** are supported (create / edit / delete / switch the active one) — stored locally on the device.
- Only the **two last fields** stay free for you: the **chat type** (one friend or group) and the **friend's username / group name**.
- Tap **Submit** and the request is sent directly to Snapchat's support API — the same anonymous endpoint the web form uses.

**Français**
- SnapFill reproduit le formulaire de demande de **restauration de streak** Snapchat dans une interface **100 % native** SwiftUI (sans WebView).
- Tous les champs sont **pré-remplis automatiquement** à partir d'un **profil** configuré dans les Réglages : votre e-mail, votre nom d'utilisateur, l'e-mail du compte, votre numéro mobile et la description.
- **Plusieurs profils** sont pris en charge (créer / modifier / supprimer / choisir le profil actif) — stockés localement sur l'appareil.
- **Seuls les 2 derniers champs** restent libres : le **type de conversation** (un ami ou groupe) et le **nom de l'ami / du groupe**.
- Appuyez sur **Soumettre** : la demande est envoyée directement à l'API du support Snapchat — le même point d'arrivée anonyme que le formulaire web.

## ⚙️ Technical notes / Notes techniques

- **No Apple account, no signing.** The GitHub Actions workflow builds an **unsigned `.ipa`** (code signing disabled) and uploads it as an artifact.
- **Install** the `.ipa` with **LiveContainer**, **SideStore** or **FlareStore** — they re-sign or run the unsigned build on the device.
- **No Snapchat or Zendesk account needed**: submission goes through the public anonymous Zendesk requests endpoint used by the support form.
- **Privacy**: profile data is stored **locally** on the device only; requests are sent directly from the app to Snapchat support.

## 📁 Repository / Dépôt

```
.github/workflows/build.yml   # unsigned IPA build (reusable template)
SnapFill/                      # SwiftUI app sources
  SnapFillApp.swift
  ContentView.swift            # form screen
  SettingsView.swift           # profiles + Ko-fi / GitHub support buttons
  ZendeskClient.swift          # anonymous requests API
  Resources/                   # 39-language Localizable.xcstrings + InfoPlist.strings
project.yml                    # XcodeGen project spec
```

## 🚀 Build the IPA yourself / Construire l'IPA soi-même

```bash
git clone https://github.com/anonymousdev-1/snapfill.git
cd snapfill
brew install xcodegen
xcodegen generate
xcodebuild archive \
  -scheme snapfill -configuration Release \
  -sdk iphoneos -destination "generic/platform=iOS" \
  -archivePath build/snapfill.xcarchive \
  CODE_SIGNING_ALLOWED=NO CODE_SIGNING_REQUIRED=NO CODE_SIGN_IDENTITY=""
# then zip Payload/<snapfill.app> as snapfill.ipa
```

Or run **Actions → « Build SnapFill IPA »** (workflow dispatch) and download the artifact.

## 💛 Support / Soutien

If SnapFill helps you, you can support its development ❤️
Si SnapFill vous est utile, vous pouvez soutenir son développement ❤️

<p align="center">

[![Ko-fi](https://ko-fi.com/img/githubbutton_sm.svg)](https://ko-fi.com/T6S12AUCBR)

[![GitHub](https://img.shields.io/badge/GitHub-anonymousdev--1-181717?style=flat&logo=github&logoColor=white&label=GitHub&color=181717)](https://github.com/anonymousdev-1)

</p>

- **Ko-fi** : [ko-fi.com/T6S12AUCBR](https://ko-fi.com/T6S12AUCBR)
- **GitHub** : [github.com/anonymousdev-1](https://github.com/anonymousdev-1)

---

## 🇬🇧 English

SnapFill is a small, native iOS app that turns the Snapchat streak restoration request into a one-tap task. Configure your profile once (email, username, account email, mobile, description), then only pick the chat type and type the friend's or group name, and submit. The request is sent to Snapchat support through the same anonymous API the web form uses. No WebView, no Apple developer account, no signing — the unsigned IPA runs inside LiveContainer / SideStore / FlareStore.

## 🇫🇷 Français

SnapFill est une petite app iOS native qui transforme la demande de restauration de streak Snapchat en une tâche en un clic. Configurez votre profil une fois (e-mail, nom d'utilisateur, e-mail du compte, mobile, description), puis choisissez simplement le type de conversation et saisissez le nom de l'ami ou du groupe, et soumettez. La demande est envoyée au support Snapchat via la même API anonyme que le formulaire web. Sans WebView, sans compte développeur Apple, sans signature — l'IPA non signé tourne dans LiveContainer / SideStore / FlareStore.
