$vcvarsallpath = "C:\Program Files (x86)\Microsoft Visual Studio\2019\Community\VC\Auxiliary\Build\vcvarsall.bat"

New-Item -ItemType Directory -Force -Path "deps" | Out-Null
New-Item -ItemType Directory -Force -Path "deps\gmod" | Out-Null
New-Item -ItemType Directory -Force -Path "deps\openvr" | Out-Null

Push-Location "deps\gmod"
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
Invoke-WebRequest "https://github.com/Facepunch/gmod-module-base/archive/refs/heads/development.zip" -OutFile "tmp.zip"
Expand-Archive "tmp.zip" -Force
Move-Item "tmp\gmod-module-base-15bf18f369a41ac3d4eba29ee0679f386ec628b7\include\GarrysMod\Lua\*" -Force
Remove-Item "tmp.zip"
Remove-Item "tmp" -Recurse
Pop-Location

Push-Location "deps\openvr"
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
Invoke-WebRequest "https://github.com/ValveSoftware/openvr/raw/0924064316de3effbcd1acf1e309182a2deb1c05/headers/openvr.h" -OutFile "openvr.h"
Invoke-WebRequest "https://github.com/ValveSoftware/openvr/raw/0924064316de3effbcd1acf1e309182a2deb1c05/lib/win32/openvr_api.lib" -OutFile "openvr_api_win32.lib"
Invoke-WebRequest "https://github.com/ValveSoftware/openvr/raw/0924064316de3effbcd1acf1e309182a2deb1c05/lib/win64/openvr_api.lib" -OutFile "openvr_api_win64.lib"
Pop-Location

$CompilerFlags = "-MT -nologo -Oi -O2 -W3 /wd4996 /I..\..\..\deps"
$LinkerFlags = "-INCREMENTAL:NO -opt:ref d3d11.lib USER32.LIB Shell32.lib /LIBPATH:..\..\..\deps\openvr /DLL"

Push-Location "build\lua\bin"
cmd /c "`"$vcvarsallpath`" x64 && cl $CompilerFlags ..\..\..\src\main.cpp /link $LinkerFlags openvr_api_win64.lib /out:gmcl_vrmod_win64.dll"
cmd /c "`"$vcvarsallpath`" x86 && cl $CompilerFlags ..\..\..\src\main.cpp /link $LinkerFlags openvr_api_win32.lib /out:gmcl_vrmod_win32.dll"

Remove-Item "gmcl_vrmod_win64.exp" -ErrorAction SilentlyContinue
Remove-Item "gmcl_vrmod_win64.lib" -ErrorAction SilentlyContinue
Remove-Item "gmcl_vrmod_win32.exp" -ErrorAction SilentlyContinue
Remove-Item "gmcl_vrmod_win32.lib" -ErrorAction SilentlyContinue

Pop-Location

Write-Host "Done, press any key to exit"
$null = $Host.UI.RawUI.ReadKey("NoEcho,IncludeKeyDown")
