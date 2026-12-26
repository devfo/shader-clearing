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

### Clean Nvidia and Win Shaders.bat

- **For:** players with an NVIDIA card.
- **When:** after a driver update, or when several games stutter.
- **What it does:** clears the NVIDIA shader caches (`DXCache`, `GLCache`, `NV_Cache`, and `DXCache` under `LocalLow`) and the Windows DirectX cache (`D3DSCache`). Other NVIDIA folders are left alone.
- **Afterwards:** nothing to do. The first start of each game may be slower.

### Clean AMD and Win Shaders.bat

- **For:** players with an AMD card.
- **When:** after a driver update, or when several games stutter.
- **What it does:** clears the AMD shader caches (`DxCache`, `DxcCache`, `DX9Cache`, `VkCache`, `GLCache`, `OglCache`, and `DxCache` under `LocalLow`) and the Windows DirectX cache (`D3DSCache`). Other AMD folders are left alone.
- **Afterwards:** nothing to do. The first start of each game may be slower.

### Clean DirectX Shader with Disk-Cleanup.bat

- **For:** anyone who prefers Windows' own Disk Cleanup, whatever the card.
- **When:** you want to clear the DirectX cache without deleting folders directly.
- **What it does:** runs Disk Cleanup with preset 99, on every drive. The first time, it opens the selection window so you can set the preset up. Tick only "DirectX Shader Cache". This one step needs administrator rights.
- **Afterwards:** nothing to do. The first start of each game may be slower.

## Use from other programs

Start a script with `/quiet` to skip all questions, for example `"Clean CS2 Shaders.bat" /quiet`. The exit code tells you how it went. For Disk Cleanup, 0 only means that it has finished.

| Code | Meaning |
| --- | --- |
| 0 | Finished, nothing left behind |
| 1 | Finished, but some files were in use or could not be deleted, or Disk Cleanup was still running after 10 minutes |
| 2 | Not started, CS2 is running |
| 3 | Not started, CS2 was not found |
| 4 | Not started, Disk Cleanup preset 99 does not hold exactly "DirectX Shader Cache" |
| 5 | Not started for another reason, such as an unknown argument |
