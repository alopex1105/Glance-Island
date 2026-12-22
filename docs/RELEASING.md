# 發佈新版本（給維護者）

這份是 Glance Island 每次發佈的完整流程。需要 Apple Developer Program（付費帳號）和一台裝了 Xcode 26 的 Mac。

## 整體流程

```
Xcode Archive
  → Direct Distribution：用 Developer ID 簽 app、交給 Apple 公證、staple
  → Export 出「Glance Island.app」
  → bash scripts/make-dmg.sh：做成含「應用程式」捷徑的 Glance-Island.dmg
       → 用 Developer ID 簽 dmg → 交給 Apple 公證 dmg → staple
       → 用 spctl 驗證 → 產生 SHA-256
  → 上傳到 GitHub Release（tag v版本號，附件檔名固定 Glance-Island.dmg）
```

**永久下載連結**（之後網站的下載按鈕就用這個）：

```
https://github.com/alopex1105/Glance-Island/releases/latest/download/Glance-Island.dmg
```

這個連結會自動指向「最新一個正式版」裡名叫 `Glance-Island.dmg` 的附件。所以每次發佈都要遵守三件事：

- 附件檔名**一字不差**是 `Glance-Island.dmg`（不要加版本號、不要改大小寫）。
- Release **不能**是草稿（draft）或 pre-release。
- repo 必須是 **Public**。

app 內建的更新檢查也是看這個 repo 的最新正式版，條件一樣。

---

## 0. 第一次發佈前（只要做一次）

### 0-1. 在這台 Mac 建立 Developer ID Application 憑證

dmg 要在終端機裡簽章，所以這台 Mac 的鑰匙圈裡必須有 **Developer ID Application** 憑證和它的私鑰。Xcode 自動用的「雲端管理憑證」只能在 Xcode 裡用，腳本用不到。

1. Xcode → **Settings…** → **Accounts** → 選你的 Apple ID → 選付費的 Team → **Manage Certificates…**。
2. 左下角 **+** → **Developer ID Application**。
   - 只有帳號持有人（Account Holder）能建立。個人帳號的話就是你自己。
3. 打開「終端機」確認：

   ```bash
   security find-identity -v -p codesigning
   ```

   要看到一行 `"Developer ID Application: 你的名字 (你的TeamID)"`。
4. **備份私鑰**：打開「鑰匙圈存取」→「登入」→「我的憑證」→ 在 `Developer ID Application: …` 上按右鍵 → **輸出**成 `.p12`，設一個密碼，存到安全的地方（例如加密的隨身碟或密碼管理器）。
   - 換電腦或重灌時要靠它。弄丟就只能重新建立憑證；被別人拿到，就能冒用你的名義發 app。
   - `.p12` 和它的密碼**絕對不要**放進 repo。

### 0-2. 儲存公證用的登入資訊

1. 到 [appleid.apple.com](https://appleid.apple.com) → **登入與安全性** → **App 專用密碼** → 產生一組，名稱寫 `notarytool`。
2. 在終端機執行（換成你的 Apple ID 和 Team ID）：

   ```bash
   xcrun notarytool store-credentials glance-island-notary --apple-id "你的AppleID@example.com" --team-id 你的TeamID
   ```

   它會要你輸入密碼，貼上剛剛的 App 專用密碼。登入資訊會存在鑰匙圈裡，名字叫 `glance-island-notary`，之後腳本會直接用。

### 0-3. ⚠️ Team ID：專案裡有兩處是原作者的，兩處都要換成你的

專案目前**還沒有**寫入你的 Team ID，裡面是原作者 Jonathan Zhou 的。共兩處，每處都有 Debug 和 Release 兩份設定：

| 位置 | 目前的值（原作者） | 在 Xcode 裡怎麼改 |
|---|---|---|
| **PROJECT 層**（專案 glance） | `M5YR53CQW2` | 左欄點最上面藍色的 **glance** → 中間 **PROJECT** 下選 **glance** → **Build Settings** → 上方選 **All**、**Combined** → 搜尋 `Development Team` → 改成你的付費 Team |
| **TARGET 層**（app 本身） | `99KWT739F7` | 中間 **TARGETS** 下選 **glance** → **Signing & Capabilities** → **Team** 選你的付費 Team（**不是**寫著 Personal Team 的那個） |

**你的 Team ID** 在 [developer.apple.com/account](https://developer.apple.com/account) → **Membership details** → **Team ID**（10 碼英數字）。

**改完檢查**（在專案資料夾的終端機）：

```bash
grep -n "DEVELOPMENT_TEAM" glance.xcodeproj/project.pbxproj
```

應該有 **4 行，而且全部是你的 Team ID**，不能再出現 `M5YR53CQW2` 或 `99KWT739F7`。

**為什麼重要：**

- app 的鑰匙圈存取群組是「Team ID + `com.gavyn.glanceisland`」。**v1.0.0 發佈後就不要再換 Team**，否則所有使用者存的密碼都會讀不到，每個人都得重新設定。
- `scripts/make-dmg.sh` 發現 app 是用原作者的 Team ID 簽的，會直接停下來。
- Team ID 不是機密，每個簽過章的 app 裡都看得到。可以把改好的 `project.pbxproj` commit 回 repo，之後就不用每次重選（也可以請 Claude 幫你寫進去）。

### 0-4. 把 repo 設成 Public

GitHub 專案頁 → **Settings** → **General** → 最下面 **Danger Zone** → **Change visibility** → **Public**。

repo 不公開的話，大家下載不到，app 的更新檢查也會失敗。

---

## 1. 準備程式碼與版本號

1. 下載最新程式碼，二選一：
   - **Code → Download ZIP**，解壓縮；或
   - 在終端機 `git clone https://github.com/alopex1105/Glance-Island.git`（repo 公開後不用登入）。
2. 雙擊 `glance.xcodeproj` 打開。
3. 確認第 0-3 步的 Team 是你的（如果 Team ID 還沒 commit 回 repo，每次重新下載都要再選一次）。
4. TARGETS 選 **glance** → **General** → **Identity**：
   - **Version**：這次的版本號，例如 `1.0.0`、`1.0.1`。**第一版已經設好 `1.0.0`。**
   - **Build**：每次發佈都比上次加 1。**第一版是 `1`。**
5. **Bundle Identifier** 必須是 `com.gavyn.glanceisland`，不要改。

## 2. Archive，簽 app 並交給 Apple 公證

1. 視窗上方的執行目標選 **My Mac**。
2. 選單 **Product → Archive**。跑完會自動打開 **Organizer** 視窗。
3. 選剛剛那一筆 → **Distribute App** → **Direct Distribution** → **Distribute**。
4. Xcode 會用 Developer ID 簽章並上傳給 Apple 公證，通常幾分鐘。
5. 狀態顯示可以匯出後按 **Export**，選一個資料夾（例如桌面上新建的 `GlanceIslandExport`）。你會拿到已經簽好、公證好、staple 好的 `Glance Island.app`。

## 3. 做成 dmg、簽章、公證、staple、驗證、SHA-256（一個指令）

在終端機切到專案資料夾，執行（路徑換成你第 2 步 Export 的位置）：

```bash
bash scripts/make-dmg.sh ~/Desktop/GlanceIslandExport/"Glance Island.app"
```

成功的話，最後會印出 `Done.`、SHA-256 和要用的 tag，並產生：

- `build/release/Glance-Island.dmg`：要上傳的檔案
- `build/release/Glance-Island.dmg.sha256`：校驗碼檔案

腳本依序做了這些事（想手動做也可以照著打）：

1. **檢查 app**：bundle ID 對不對、裡面沒有 Sparkle、簽章有效、是 Developer ID 簽的、不是原作者的 Team ID、已經 staple 公證票據、Gatekeeper 接受。
2. **做 dmg**：把 app 和一個指向「應用程式」的捷徑放進同一個資料夾，再壓成 dmg。

   ```bash
   ditto "Glance Island.app" stage/"Glance Island.app"
   ln -s /Applications stage/Applications
   hdiutil create -volname "Glance Island" -srcfolder stage -fs HFS+ -format UDZO -imagekey zlib-level=9 Glance-Island.dmg
   ```

3. **用 Developer ID 簽 dmg**：

   ```bash
   codesign --force --sign "Developer ID Application: 你的名字 (你的TeamID)" --timestamp Glance-Island.dmg
   ```

4. **交給 Apple 公證 dmg**，等結果是 `Accepted`：

   ```bash
   xcrun notarytool submit Glance-Island.dmg --keychain-profile glance-island-notary --wait
   ```

5. **staple**：把公證票據釘在 dmg 上，使用者離線也能通過檢查。

   ```bash
   xcrun stapler staple Glance-Island.dmg
   xcrun stapler validate Glance-Island.dmg
   ```

6. **用 spctl 驗證**：dmg 和裡面的 app 都要顯示 `accepted` 和 `source=Notarized Developer ID`。

   ```bash
   spctl -a -t open --context context:primary-signature -vv Glance-Island.dmg
   ```

7. **產生 SHA-256**：

   ```bash
   shasum -a 256 Glance-Island.dmg > Glance-Island.dmg.sha256
   ```

**常見錯誤：**

- **`isn't in your keychain`**：這台 Mac 沒有 Developer ID 憑證的私鑰，回去做 0-1。
- **`Can't use the keychain profile`**：還沒做 0-2，或 App 專用密碼被撤銷了。
- **`signed with Team ID … original Glance author`**：回去做 0-3，重新 Archive。
- **`Apple didn't accept the disk image`**：腳本會印出 Apple 的錯誤紀錄（log），通常是某個檔案沒有簽到，照著訊息修。
- **公證一直沒回應**：Apple 偶爾會慢。可以晚點用 `xcrun notarytool history --keychain-profile glance-island-notary` 看狀態。

## 4. 發佈前自己先試

1. 雙擊 `build/release/Glance-Island.dmg`，應該看到 Glance Island 和「應用程式」捷徑。
2. 把 Glance Island 拖到「應用程式」，打開，確認能正常使用：刷臉、鎖定畫面解鎖、設定頁「About → Licenses」。
3. 如果已經裝了舊版，先從選單列結束舊版再覆蓋。臉部資料和設定會保留。

## 5. 發佈到 GitHub Release

1. GitHub 專案頁 → 右邊 **Releases** → **Draft a new release**。
2. **Choose a tag**：輸入 `v` 加版本號，例如 `v1.0.0`，選 **Create new tag on publish**。
   - 一定要跟 Xcode 的 Version 一樣，前面加 `v`。app 靠它判斷有沒有新版。
3. **Release title**：`Glance Island 1.0.0`。
4. 說明欄：寫這版改了什麼，最後附上 SHA-256（範本在下面）。
5. 把 `Glance-Island.dmg` 和 `Glance-Island.dmg.sha256` 拖進附件區。**上傳後確認檔名還是 `Glance-Island.dmg`。**
6. **不要**勾 **Set as a pre-release**；**要**勾 **Set as the latest release**。
7. 按 **Publish release**。

說明欄範本：

```markdown
## 更新內容
- ……

## 安裝
下載 `Glance-Island.dmg`，打開後把 Glance Island 拖進「應用程式」資料夾。需要 macOS 15 以上。

SHA-256: `（貼上腳本印出的那串）`
```

（選用）裝了 GitHub CLI 的話，第 5 步可以用一行指令完成：

```bash
gh release create v1.0.0 build/release/Glance-Island.dmg build/release/Glance-Island.dmg.sha256 --repo alopex1105/Glance-Island --title "Glance Island 1.0.0" --notes-file 說明.md --latest
```

## 6. 發佈後檢查

1. 用瀏覽器打開永久下載連結，應該會下載到這一版：
   `https://github.com/alopex1105/Glance-Island/releases/latest/download/Glance-Island.dmg`
2. 用這個下載的檔案安裝一次。第一次打開時應該看到「Apple 已檢查此 App 是否含有惡意軟體」，按「打開」就能用，不會被擋。
3. 比對校驗碼，要跟 Release 上寫的一樣：

   ```bash
   shasum -a 256 ~/Downloads/Glance-Island.dmg
   ```

4. 在裝了舊版的 Mac 上：設定 → **About** → **Check for Updates**，應該會提示有新版。（第一版沒有舊版可試，從 1.0.1 開始檢查。）

---

## 注意

- **版本號只能往上加**，tag 永遠是 `v` + Version。
- **附件檔名固定 `Glance-Island.dmg`**，不然永久下載連結會失效。
- **v1.0.0 之後不要換 Team**（見 0-3）。
- **`.p12`、App 專用密碼、Apple ID 密碼都不要放進 repo**。公證登入資訊只存在鑰匙圈。
- Apple ID 和 GitHub 帳號都要開**兩步驟驗證**。這個 app 會在登入畫面輸入使用者的密碼，帳號被盜、被拿去發惡意版本，後果很嚴重。
- 人臉模型（InsightFace）只能非商業使用，所以 Glance Island **只能免費提供**：不能收費、不能放廣告、不能做「付費解鎖」。app 的「About → Licenses」和 README 都有寫。
