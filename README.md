>[!IMPORTANT]
>`Clean CS2 Shaders.bat` deletes shader files that belong to the game. Steam must verify the CS2 files afterwards, which downloads about 1.5 GB each time.

>[!NOTE]
>For general and further Optimization to CS2, check out my guide: https://github.com/devfo/FPS-CS2-Optimization-Guide/blob/main/README.md

## The scripts

### Clean CS2 Shaders.bat

- **For:** CS2 players on any graphics card.
- **When:** CS2 shows shader errors, or still stutters after you cleared the driver cache.
- **What it does:** finds CS2 through Steam, then clears the `shaders_*` files in the `csgo` and `core` folders and Steam's own shader cache for CS2 (`steamapps\shadercache\730`). It does not run while CS2 is open.
- **Afterwards:** verify the game files before you play. The script can ask Steam to start this, or go to Steam > CS2 > Properties > Installed Files > Verify integrity of game files.

## Use from other programs

Start a script with `/quiet` to skip all questions, for example `"Clean CS2 Shaders.bat" /quiet`. The exit code tells you how it went:

| Code | Meaning |
| --- | --- |
| 0 | Finished, nothing left behind |
| 1 | Finished, but some files were in use or could not be deleted |
| 2 | Not started, CS2 is running |
| 3 | Not started, CS2 was not found |
| 5 | Not started for another reason, such as an unknown argument |
