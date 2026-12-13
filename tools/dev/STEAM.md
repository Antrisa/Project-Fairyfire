# Glimmerjack on Steam

This branch builds a Windows executable and a native Linux executable from the same PC source. Both work offline. Publisher settings stay outside the game files.

## Prepare a local preview

1. Use Godot 4.7.2 with the matching release templates. Follow the [build commands](../../README.md#build-and-test) and keep the filenames below.
2. In Steamworks, confirm the AppID and two depots on that same app. Limit each depot and launch option to its operating system. Check that the package you test grants access to both depots.
3. Use the standard Gamepad layout with native gamepad output for Steam Input. Test first boot from Gaming Mode without entering Desktop Mode or editing a controller layout.
4. Run the command below using your real IDs. Python 3.9 or later is sufficient. It reads the unsigned exports, verifies their architecture and embedded game data, then writes preview scripts and checksums under `build/steam-preview/`.

| Depot OS | Input file | Launch executable at install root |
| --- | --- | --- |
| Windows 64-bit | `build/windows/Glimmerjack.exe` | `Glimmerjack.exe` |
| Linux 64-bit | `build/linux/Glimmerjack.x86_64` | `Glimmerjack.x86_64` |

```sh
python tools/dev/steam_preview.py --app APP_ID --windows-depot WIN_ID --linux-depot LINUX_ID
```

The script generates an app VDF and one VDF per depot. It does not contact Valve. The app VDF has `Preview` set to `1` and contains no `SetLive`. Use the Steamworks SDK's ContentBuilder to run that preview after you have Steamworks access. Check that each manifest contains exactly the intended executable. Keep Linux's executable bit when moving the file. Each depot needs only the executable listed above.

A preview is separate from a private Steam build. After review of the local manifests, a publisher can prepare an upload, test it on a private branch and proceed through [Valve's release checklists](https://partner.steamgames.com/doc/store/releasing). See [SteamPipe](https://partner.steamgames.com/doc/sdk/uploading) and [platform-specific depots](https://partner.steamgames.com/doc/store/application/depots).

## Controller and display checks

- Start in Gaming Mode at 1280×800. Confirm the table is centered, UI text stays readable and the active prompts match the controller. Try a 1280×720 external display as well. Aim for at least 30 fps at default settings on the Deck. Check the opening, a boss entrance, a large tally, a five-card pack and a long split hand.
- From a fresh profile, skip the opening, read Sorrel’s story, play Classic and use the Grimoire. With an unlocked profile, start the Hunt, choose Pursuit and inspect the next dealer. Check all choices with the D-pad, left stick and LB/RB.
- Use both triggers, change a spell target, move a Patron, sell with a full pack, cancel a discard, change volume, pause and resume. Save and leave, close the game, relaunch and continue. Suspend and wake the Deck, reconnect a controller, and switch between docked and handheld modes.
- Verify audio, controller return after the Steam overlay and that no text entry or mouse is needed. Check the game from a Steam download on a second machine before moving to the default branch. Only Valve can issue the badge. See [Deck compatibility review](https://partner.steamgames.com/doc/steamhardware/compat).

## Optional cloud saves

Local progress is in `user://glimmerjack.cfg` with a `.bak` backup. For Steam Auto-Cloud, evaluate `WinAppDataRoaming/Godot/app_userdata/Glimmerjack` and `LinuxXdgDataHome/godot/app_userdata/Glimmerjack` with cross-platform root overrides. Sync progress separately from `settings.cfg` so window and audio preferences remain local. Test both directions with disposable saves before enabling Steam Cloud. [Valve's cloud reference](https://partner.steamgames.com/doc/features/cloud) covers cross-platform overrides.
