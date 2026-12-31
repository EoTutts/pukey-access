# Pukey Access

[Português (Brasil)](README.pt-BR.md)

Accessibility mod for **Drunken Goddess Reflux (PUKEY GODDESS SHOT TRICK)** with NVDA and keyboard support for blind and low-vision players.

> A shot glass Russian roulette with a demon who loves you enough to kill you.

Survive a drinking duel where increasing intoxication unlocks tricks and changes the rules, with your soul at stake. [Official game description on Steam](https://store.steampowered.com/app/4150720/PUKEY_GODDESS_SHOT_TRICK/)

## Download and install

1. Close the game and download [PukeyAccess-Installer.exe](https://github.com/EoTutts/pukey-access/releases/latest/download/PukeyAccess-Installer.exe).
2. Choose your language and select **Next**, then **Download and install**. NVDA can announce installation progress.
3. Start NVDA and open the game from Steam. Press **F1** for contextual help.

Requires 64-bit Windows, NVDA, the Steam version of the game and internet access. Tested with game version 1.0.2.

## Settings and updates

Use **Tab** and **Shift+Tab** to move between settings tabs. The **Pukey Access** tab offers:

- **Mod language** — all 15 languages supported by the game, including both Chinese and both Spanish variants. Press **Enter** to open the scrolling list, then use Up and Down to choose a language or follow the game language.
- **Subtitles** — enable or disable dialogue subtitles and their NVDA announcements.
- **Verbosity** — Short or Detailed. Full card descriptions are available in both modes.
- **Check for updates on startup** — enabled by default.
- **Check for updates** — manually check for new releases.
- **Remap controls** — open the list of mod shortcuts, confirm an action and press a new key or key combination. Changes take effect immediately and are saved. Press Escape to cancel capture or choose **Reset to defaults** to restore all shortcuts.

When an update is available, choose **What's new?** to read its release notes, **Yes** to install it and restart the game, or **No** to continue. Save your progress before confirming.

## Default keyboard controls

| Keys | Action |
| --- | --- |
| **Arrows** | Navigate between options. |
| **Enter** | Confirm the selected option. |
| **Esc** | Go back or cancel. |
| **Tab** | Move to the next settings tab. |
| **Shift+Tab** | Move to the previous settings tab. |
| **F1** | Read contextual help. |
| **F2** | Repeat the current announcement. |
| **T** | Read the duel score and turn. |
| **M** | Open or close status/hand. |
| **B** | Read the drinks. |
| **C** | Read the coin balance. |
| **U** | Select the previous interactive object. |
| **I** | Select the next interactive object. |
| **P** | Start or cancel auto-navigation. |
| **E** | Interact with the target. |
| **F5** | Face the selected target. |
| **Up** | Walk forward during exploration. |
| **Down** | Walk backward during exploration. |
| **Left** | Turn the camera left during exploration. |
| **Right** | Turn the camera right during exploration. |
| **J** | Turn the camera left. |
| **L** | Turn the camera right. |
| **Ctrl+Shift+F6** | Repeat focus or start screen review. |
| **Ctrl+Shift+F7** | Read the previous text. |
| **Ctrl+Shift+F8** | Read the next text. |
| **Ctrl+Shift+F9** | Refresh screen review. |
| **Ctrl+Shift+F10** | Repeat the last hint or dialogue. |
| **Ctrl+Shift+F12** | Stop speech. |

During duels, use the arrows and Enter to select cards, glasses and targets. NVDA announces card effects, required intoxication and availability.

In exploration, the radar uses positional sounds to guide you to interactive objects. The selected target can be reached automatically and interacted with when within reach.

During story events, press Esc to focus Skip and Enter to confirm.

## Support

If NVDA is silent, check that it is running, return focus to the game and press F1. If necessary, reinstall the mod with the game closed.

To uninstall, remove `PukeyAccess` from `PUKEY_GODDESS_SHOT_TRICK/Binaries/Win64/ue4ss/Mods` and its entry from `mods.txt`, if present.

[Report an accessibility issue](https://github.com/EoTutts/pukey-access/issues) · [Releases](https://github.com/EoTutts/pukey-access/releases)

The package includes UE4SS and the NVDA Controller Client with their respective licenses.
