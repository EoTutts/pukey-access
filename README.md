# Pukey Access

[Leia em português do Brasil](README.pt-BR.md)

Pukey Access is an accessibility mod for **PUKEY GODDESS SHOT TRICK**, also known as **Drunken Goddess Reflux**. It adds NVDA announcements and keyboard navigation for menus, duels, cards, and interactive objects in 3D exploration.

## Install

1. Close the game and download [PukeyAccess-Installer.exe](https://github.com/EoTutts/pukey-access/releases/latest/download/PukeyAccess-Installer.exe).
2. Open the installer. Use the arrow keys to choose **English** or **Português (Brasil)** and press **Enter** or select **Next**. Windows display language determines the initial selection. If Windows uses a language other than Portuguese, the installer starts in English.
3. Choose **Download and install** or press **Enter** to start. Choose **Back** to change the language. The installer finds your Steam installation, downloads the latest stable mod release, and verifies the download. NVDA can announce the percentage of the installation progress bar according to its progress-bar settings.
4. When the installer confirms completion, close it. Start NVDA and launch the game from Steam. Press **F1** for help on the current screen.

You need 64-bit Windows, an internet connection, permission to write to the game folder, and a Steam installation of the game. The mod was tested with game version **1.0.2**, Steam build **27430232**, and **NVDA 2026.3**. UE4SS and the NVDA bridge come with the mod.

## Update

With the game closed, open the same installer, choose a language, then select **Next** and **Download and install**. The installer checks for a new release each time.

Inside the game, open **Settings**, press **Tab** until you reach **Pukey Access**, and choose **Check for updates**. Press **Enter** or click the option. If an update is available, the mod downloads and verifies it, closes the game normally, replaces the previous mod files, and launches the game again through Steam. Save your progress before updating. Your mod preferences and other installed mods are preserved.

## Menus and settings

Use the arrow keys to move through items in order, including across columns. Press **Enter** to confirm and **Esc** to go back. In Settings, **Tab** moves to the next tab and **Shift+Tab** moves to the previous tab. On a slider, **Left** and **Right** change the value and keep the slider focused. **Up** and **Down** move between options.

The opening movie focuses **Skip** when it becomes available. During story events, press **Esc** to focus **Skip** and **Enter** to activate it. The arrow keys bypass **Skip** during those events.

In the **Pukey Access** tab, use **Up** and **Down** to choose an option, then **Left**, **Right**, or **Enter** to change it. Changes are saved immediately.

| Option | Behavior |
| --- | --- |
| Mod language | Follow the game language or use Brazilian Portuguese, English, Spanish, French or Turkish for the mod's announcements. |
| Subtitles | **Yes** shows dialogue subtitles and reads character dialogue with NVDA. **No** hides subtitles and disables NVDA reading of character dialogue. NVDA still reads menus, hints, and warnings. |
| Verbosity | **Short** is the default and reads essentials. **Detailed** adds menu positions and radar distances. Both modes read full card information. |
| Check for updates | Press **Enter** to look for a new stable release. |

## Duels

| Key | Action |
| --- | --- |
| **F1** | Read contextual help, visible hints, and details of the focused card. |
| **F2** | Repeat the pending action or focused item. |
| **T** | Read the turn and the full intoxication scores for you and Femme in either verbosity mode. |
| **M** | Open or close the available status or hand panel. |
| **B** | Read the drinks shown in the current roulette, including quantities and strengths. This still works after mixing. |
| **C** | Read your coin balance. |

- When you focus **Change drinks**, NVDA reads the price or tells you the exchange is free.
- When asked to choose a glass, use **Left** or **Right** to hear its position and strength. Each glass stays hidden until the game reveals it. Press **Enter** to choose.
- As you browse your hand, NVDA reads the name, effects, required intoxication, and availability in both verbosity modes. If the game supplies a reason the card is unavailable, NVDA reads it. **F1** repeats the card information with contextual help.
- If a card needs a target, the mod prompts you to choose. Use **Left** and **Right** to hear the valid targets, then press **Enter** to apply the card.
- After a drink, **Short** announces whose intoxication changed and by how much. **Detailed** reads the full score.

## 3D exploration

1. Press **U** or **I** to select the previous or next interactive object in the loaded area, including distant objects. A short sound marks the selection.
2. Listen for the selected object's positional beep. It pans left or right and repeats faster as you get closer.
3. Press **P** to walk to the target. The camera faces the target while the mod looks for a route around obstacles. You can hear the character's footsteps. Press **P** again to cancel.
4. When NVDA says the target is within reach, press **E**. The selected target takes priority even when the crosshair points elsewhere. Outside its range, **E** uses the game's usual interaction.

Use **Up** or **Down** to walk forward or backward. Hold **Left** or **Right** to turn the camera and release the key to stop. **J** and **L** also turn the camera. **F5** faces the selected target and **F2** repeats its orientation. When the bathroom passage is open, automatic walking can reach the **Door to the bar**. NVDA reads the game's warning when an interaction triggers it.

## Screen review

| Shortcut | Action |
| --- | --- |
| **Ctrl+Shift+F6** | Repeat the focused item or start reviewing the current screen. |
| **Ctrl+Shift+F7 / F8** | Read the previous or next item in the review list. |
| **Ctrl+Shift+F9** | Refresh the review list and read from the beginning. |
| **Ctrl+Shift+F10** | Repeat a visible hint, proximity warning, or last detected dialogue. |
| **Ctrl+Shift+F12** | Stop NVDA speech. |

## Troubleshooting

- **The installer asks you to close the game.** Exit the game, wait for it to close, and select **Try again**.
- **The installer cannot find the game.** In Steam, open **Properties**, **Installed Files**, then **Browse** to check that the game files are present. Run the installer again.
- **Access denied.** Use a Windows account with write access to the game's Steam library folder.
- **NVDA stays silent.** Confirm that NVDA is running, switch focus back to the game, and press **F1**. If needed, close the game and run the installer again.
- **Character dialogue is silent.** Check **Subtitles** in the **Pukey Access** tab.
- **Automatic walking stops early.** Listen for the warning. A closed door or blocked route may require an interaction or manual movement.
- **UE4SS conflict.** The installer preserves an existing UE4SS installation with its `dwmapi.dll` loader. If that installation is incomplete, back up the loader and existing mods before repairing it.

In-game testing covered the main menu, settings, the first duel, and several exploration interactions. Additional routes, the full set of cards, and a physical braille display still need testing. Text embedded in images or videos may be unavailable to screen review.

## Uninstall

Close the game. In the game's installation folder, open `PUKEY_GODDESS_SHOT_TRICK\Binaries\Win64\ue4ss\Mods`. Move the `PukeyAccess` folder out of `Mods` or delete it. If `mods.txt` has a line reading `PukeyAccess : 1`, remove that line and keep the other entries. Keep UE4SS installed if other mods use it. To remove your Pukey Access preferences as well, delete `%LOCALAPPDATA%\PukeyAccess.ini`.

## Credits and release builds

The radar uses the supplied `zone.ogg` selection sound and **Multimedia Internet CD-Rom Flash Beep Electronic 19** proximity sound. The Windows payload includes the licenses for **UE4SS** and the **NVDA Controller Client**, whose source is available from [NV Access](https://github.com/nvaccess/nvda).

On 64-bit Windows, run `Pack.ps1` in PowerShell to build the bridge and standalone installer. The script verifies the dependency archives and builds **PukeyAccess-Installer.exe** and **PukeyAccess-Windows-x64.zip** in `.local/release`. For a new release, update `Version.txt`, create a stable GitHub release with the matching `vX.Y.Z` tag, and attach both files. The standalone installer and in-game updater download the ZIP, using the asset's SHA-256 digest from GitHub. [GitHub Releases API](https://docs.github.com/en/rest/releases/releases#get-the-latest-release)
