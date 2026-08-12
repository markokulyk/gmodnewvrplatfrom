# GN VR Platform - install package

Drop-in installer for the GN VR platform on a clean Garry's Mod install.

## What gets installed

**addons/**
- `[gn]gn_vr_char_plus_vrmod`
- `[gn]gn_vr_character_system`

**gamemodes/**
- `darkrp`

**lua/bin/** (binary VR module)
- `gmcl_vrmod_win32.dll`
- `gmcl_vrmod_win64.dll`

## vrmod-module/ (source, not installed)

Source for the binary module above, kept here for reference/rebuilding.
`Installation.ps1` does **not** touch this folder - it only installs the
prebuilt DLLs from `lua/bin/`.

- `vrmod-module/src/main.cpp` - module source
- `vrmod-module/build.ps1` - build script (needs VS2019 Build Tools)
- `vrmod-module/deps/` - the exact gmod-module-base headers and OpenVR
  headers/libs this was built against, bundled so a rebuild doesn't
  depend on those pinned GitHub commits still being reachable.
  `build.ps1` re-downloads and overwrites these anyway; delete this
  folder first if you'd rather always fetch fresh.

## Quick install

Run this from inside your GMod `garrysmod` folder:

```powershell
Invoke-WebRequest -Uri "https://github.com/markokulyk/gmodnewvrplatfrom/archive/refs/heads/main.zip" -OutFile "gmodnewvrplatfrom.zip"
Expand-Archive -Path "gmodnewvrplatfrom.zip" -DestinationPath .
Remove-Item "gmodnewvrplatfrom.zip"

Push-Location "gmodnewvrplatfrom-main"
& .\Installation.ps1
Pop-Location
```

`Installation.ps1` validates the archive contents and the target folder
before copying anything, then copies the addons/gamemode/binary module
into place and verifies they landed correctly.
