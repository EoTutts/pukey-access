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

- **Mod language** — English, Brazilian Portuguese, Spanish, French, Turkish or the game language. Press **Enter** to open the list.
- **Subtitles** — enable or disable dialogue subtitles and their NVDA announcements.
- **Verbosity** — Short or Detailed. Full card descriptions are available in both modes.
- **Check for updates on startup** — enabled by default.
- **Check for updates** — manually check for new releases.

When an update is available, choose **Yes** to install it and restart the game, or **No** to continue. Save your progress before confirming.

## Keyboard controls

| Keys | Action |
| --- | --- |
| **Arrows**, **Enter**, **Esc** | Navigate, confirm and go back. |
| **F1**, **F2** | Contextual help and repeat the current announcement. |
| **T**, **M** | Read the duel score and turn, open or close status/hand. |
| **B**, **C** | Read the drinks and coin balance. |
| **U**, **I** | Select the previous or next interactive object. |
| **P**, **E**, **F5** | Start/cancel auto-navigation, interact, and face the target. |
| **Ctrl+Shift+F6** | Repeat focus or start screen review. |
| **Ctrl+Shift+F7 / F8 / F9** | Previous text, next text, refresh review. |
| **Ctrl+Shift+F10 / F12** | Repeat the last hint/dialogue, or stop speech. |

During duels, use the arrows and Enter to select cards, glasses and targets. NVDA announces card effects, required intoxication and availability.

In exploration, the radar uses positional sounds to guide you to interactive objects. Use Up/Down to walk and Left/Right or J/L to turn. Press P to walk automatically to the selected target, then E when it is within reach.

During story events, press Esc to focus Skip and Enter to confirm.

## Support

If NVDA is silent, check that it is running, return focus to the game and press F1. If necessary, reinstall the mod with the game closed.

To uninstall, remove `PukeyAccess` from `PUKEY_GODDESS_SHOT_TRICK/Binaries/Win64/ue4ss/Mods` and its entry from `mods.txt`, if present.

[Report an accessibility issue](https://github.com/EoTutts/pukey-access/issues) · [Releases](https://github.com/EoTutts/pukey-access/releases)

The package includes UE4SS and the NVDA Controller Client with their respective licenses.
