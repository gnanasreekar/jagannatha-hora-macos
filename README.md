# Jagannatha Hora for macOS

A self-contained macOS `.app` and `.dmg` wrapper for **Jagannatha Hora 8.0** (the Vedic astrology software by P.V.R. Narasimha Rao).

Because this package runs the original `jhora.exe` and Swiss Ephemeris (`swedll32.dll` + `.se1` ephemeris files + `jhworld.adb` atlas) directly via an embedded Wine 11.21 runtime, **all astronomical and Vedic astrology calculations are 100% identical to the Windows release**—no separate Wine installation is required.

---

## How to Install on Your Mac (Step-by-Step)

If you have never installed an app from a `.dmg` file before, follow these steps:

### 1. Download the `.dmg` file
1. Go to the **[Releases](../../releases)** page of this repository.
2. Download **`Jagannatha.Hora.dmg`** (or **`Jagannatha Hora.dmg`**). It will usually save to your **Downloads** folder.

### 2. Install the app from the `.dmg`
1. Open **Finder** and go to **Downloads**.
2. **Double-click** the `.dmg` file. A new window will pop open showing **Jagannatha Hora** and an **Applications** folder icon.
3. **Drag and drop** **Jagannatha Hora** onto the **Applications** folder icon inside that window (wait a few seconds for it to finish copying).
4. **Eject the disk image:** In Finder's left sidebar under *Locations*, click the small eject icon (`⏏`) next to **Jagannatha Hora** (you can now delete the `.dmg` from Downloads if you want).

### 3. Open the app for the first time (macOS Security / Gatekeeper)
Because this app is not signed with a paid Apple Developer ID, macOS will block it the first time you double-click it (saying *"Jagannatha Hora cannot be opened because Apple cannot check it for malicious software"* or *"is damaged / unverified"*). This is normal for open-source/freeware macOS ports.

Choose **either** method below (you only have to do this **once**):

#### Option A: Using System Settings (No Terminal needed)
1. Open **Applications** in Finder and double-click **Jagannatha Hora** (click **Done** or **Cancel** if a warning pops up — do *not* click Move to Trash).
2. Open **System Settings** (Apple menu `` → **System Settings…**).
3. Click **Privacy & Security** in the left sidebar and scroll down to the **Security** section.
4. You will see a message saying *"Jagannatha Hora was blocked to protect your Mac"*. Click **Open Anyway**.
5. Enter your Mac password (or Touch ID) and click **Open**.

#### Option B: Using Terminal (Fastest, 1 command)
1. Press `Command + Space`, type **Terminal**, and press **Return**.
2. Paste this command and press **Return**:
   ```bash
   xattr -cr "/Applications/Jagannatha Hora.app"
   ```
3. Now open **Jagannatha Hora** normally from **Applications** or Spotlight.

### 4. Apple Silicon Macs (M1 / M2 / M3 / M4 / M5) — Rosetta 2
If your Mac has an Apple Silicon chip and you have never run an Intel app before, macOS may ask to install **Rosetta 2**:
- Click **Install** if prompted, **or** run this once in Terminal:
  ```bash
  softwareupdate --install-rosetta --agree-to-license
  ```

### 5. First Launch Note
- The **very first time** you open Jagannatha Hora, a small *"Initializing Jagannatha Hora…"* window will appear for ~5–10 seconds while it sets up its environment. Subsequent launches open right away.
- Your saved charts and preferences are stored safely in:
  `~/Library/Application Support/Jagannatha Hora/`
- You can also double-click `.jhd` chart files in Finder to open them with Jagannatha Hora.

---

## Building from Source

If you want to rebuild `Jagannatha Hora.app` and `Jagannatha Hora.dmg` yourself from your own Windows Jagannatha Hora folder:

```bash
chmod +x scripts/build.sh
./scripts/build.sh "/path/to/Jagannatha Hora"
```

This outputs `dist/Jagannatha Hora.dmg`.

### What's inside this repository
- [`src/JagannathaHora.swift`](src/JagannathaHora.swift): Universal (`arm64` + `x86_64`) Cocoa launcher handling Rosetta checks, `.jhd` Finder associations, persistent Wine prefix setup, and symlinked ephemeris/atlas paths.
- [`src/make_icon.swift`](src/make_icon.swift): CoreGraphics 1024×1024 macOS app icon generator.
- [`src/Info.plist`](src/Info.plist): Bundle metadata and `.jhd` UTType/document registration.
- [`scripts/build.sh`](scripts/build.sh): Reproducible `.app` + `.dmg` packaging script.

---

## Credits
- **Jagannatha Hora** by P.V.R. Narasimha Rao ([vedicastrologer.org/jh](https://www.vedicastrologer.org/jh/))
- **Swiss Ephemeris** by Astrodienst
- **WineHQ** & [Gcenx macOS Wine builds](https://github.com/Gcenx/macOS_Wine_builds)
