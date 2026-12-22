# Glance Island

**Face unlock for Mac, at home on the Dynamic Island MacBook Pro.**

Glance Island is a free, unofficial fork of [Glance](https://github.com/jonnyoo/glance) by Jonathan Zhou. It unlocks your Mac with your face using the webcam, entirely on-device, and its UI is rebuilt for MacBook Pros whose camera sits in a floating, Dynamic Island–style cutout instead of a notch.

> Glance Island isn't made or supported by the author of Glance. Please report problems with it [here](https://github.com/alopex1105/Glance-Island/issues), not to the original project.

**[Download Glance Island](https://github.com/alopex1105/Glance-Island/releases/latest/download/Glance-Island.dmg)** ([all releases](https://github.com/alopex1105/Glance-Island/releases)) · macOS 15 Sequoia or later · Apple Silicon or Intel

> [!WARNING]
>
> ## Read before downloading
>
> ## Glance Island is not as secure as Apple's Face ID or Touch ID
>
> MacBooks don't come equipped with the depth sensors that make iPhone Face ID trustworthy and secure. An
> iPhone builds a 3D map of your face; a MacBook webcam sees a flat 2D image. That means:
>
> - It defeats, with reasonable confidence, a printed photo and a photo on a phone screen (heavy liveness detection must be turned on)
> - It does not reliably defeat a video of you
> - macOS has no API that lets a third-party app authorize a login, so it unlocks by typing your stored password on the lock screen
>
> Glance Island is a convenience feature, not a security upgrade. Only continue if you accept the tradeoff.

## What's different from Glance

- **Made for the camera island.** On a MacBook Pro with a floating camera cutout, the scan UI grows out of the island instead of drawing an old-style notch over it. When the camera turns on, macOS shows its own camera indicator in the island; Glance Island lines up with it, so the two read as one island, with the lock on its left and the scan animation on its right.
- **A sharper scan animation** in the compact layout.
- **Its own data and settings.** It doesn't share faces, passwords or preferences with the official Glance, so the two never trip over each other.
- **Updates from this repository.** It checks this project's Releases once a day and tells you when a new version is out.

Everything else, from face recognition and liveness checks to Trusted places and the security model, is Glance's work.

## Installation

1. Download [`Glance-Island.dmg`](https://github.com/alopex1105/Glance-Island/releases/latest/download/Glance-Island.dmg) and open it.
2. Drag **Glance Island** onto the **Applications** shortcut next to it, then open Glance Island from your Applications folder.
3. Follow the setup to enroll your face and store your password.

**Coming from the official Glance?** Glance Island starts fresh: set up your face and password again. Quit Glance and remove it from Applications (and from System Settings → General → Login Items), so only one of them watches the lock screen.

**Updating:** when a new version is out, Glance Island offers to open its download page. Quit Glance Island, download the new `Glance-Island.dmg` and drag the app onto Applications to replace the old one. Your face and settings stay.

## Permissions

| Permission | Why |
|---|---|
| **Camera** | To see your face. Frames are processed in memory and never written to disk. |
| **Accessibility** | To type your password into the lock screen. |
| **Touch ID** | Gates the key that encrypts your face data and password. |
| **Location** | Optional. Only used by Trusted places to check where you are and which Wi-Fi you're on. |

## How it works

1. Launch the app and follow the onboarding to enroll your face, turning your head in nine directions. Each frame becomes a 512-number *embedding* (a mathematical fingerprint), and the image is thrown away.
2. Enter your Mac password once, encrypted behind Touch ID.
3. When your Mac locks or wakes from sleep, the animation appears at the top of the screen and starts searching for a face.
4. If it's you, and the liveness checks agree you're a real person, it types the password and you're in.

## Privacy and security

Face recognition, enrollment and liveness detection run entirely on-device with Vision and Core ML. Camera images are never stored. Face embeddings are encrypted with AES-GCM, and your password is encrypted with a 256-bit key kept in the macOS Keychain behind Touch ID or your Mac password. Nothing is sent to a server. The only network request the app makes is the daily check for a new release on GitHub, which you can turn off under Settings → About.

An unlock needs all of these at once: an authorized session, the Mac actually at the lock screen, an enabled face matching above the similarity threshold, the liveness checks passing, and Accessibility permission to type the password.

See the [original Glance README](https://github.com/jonnyoo/glance#privacy-and-security) for the full details of the security model and the liveness checks.

## Building from source

Needs macOS 15+ and Xcode 26+.

```bash
git clone https://github.com/alopex1105/Glance-Island.git
cd Glance
open glance.xcodeproj
```

In Xcode, choose your own team under the target's **Signing & Capabilities**, then press **⌘R**.

## Credits

- **[Glance](https://github.com/jonnyoo/glance)** by Jonathan Zhou: the app this is built on.
- **[The Boring Notch](https://github.com/TheBoredTeam/boring.notch)**: the notch window physics, via Glance.
- **[InsightFace](https://github.com/deepinsight/insightface)**: the ArcFace model doing the recognition.
- **[Alcove](https://tryalcove.com)**: design inspiration for Glance.

## License

The code is under the [MIT License](LICENSE), © Jonathan Zhou, with modifications in this fork under the same license.

The face recognition model is converted from InsightFace's pretrained ArcFace weights, which InsightFace makes available for non-commercial research purposes only. Glance Island is free, and it can't be sold or built into a paid product. The app carries these notices, with a disclaimer, under **Settings → About → Licenses**.

---

## 中文說明

**Glance Island** 是 [Glance](https://github.com/jonnyoo/glance)（作者 Jonathan Zhou）的非官方免費修改版，用 Mac 的鏡頭刷臉解鎖，所有運算都在你的電腦上完成。這個版本專門為**相機在「動態島」造型開孔裡**的新款 MacBook Pro 重新設計了介面。

- **下載：**下載 [`Glance-Island.dmg`](https://github.com/alopex1105/Glance-Island/releases/latest/download/Glance-Island.dmg)，打開後把 Glance Island 拖到旁邊的「應用程式」捷徑上。
- **安全提醒：**Mac 的鏡頭沒有深度感測，安全性**不如** iPhone 的 Face ID。它能擋住照片，但不一定擋得住影片。它的原理是在鎖定畫面幫你打密碼，請把它當作方便的功能，而不是更安全的鎖。
- **從官方 Glance 換過來：**需要重新登錄臉和密碼，並移除官方版，避免兩個同時運作。
- **更新：**app 每天會檢查一次有沒有新版，有的話會提醒你去下載。
- **問題回報：**請到這個專案的 [Issues](https://github.com/alopex1105/Glance-Island/issues)，不要回報給原作者。
- 本 app 免費，人臉模型（InsightFace）僅限非商業使用，請勿販售。
