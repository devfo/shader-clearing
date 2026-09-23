@echo off

REM Define paths
set AMD_DX_PATH=%LOCALAPPDATA%\AMD\DxCache
set AMD_DXC_PATH=%LOCALAPPDATA%\AMD\DxcCache
set AMD_VK_PATH=%LOCALAPPDATA%\AMD\VkCache
set AMD_GL_PATH=%LOCALAPPDATA%\AMD\GLCache
set D3D_PATH=%LOCALAPPDATA%\D3DSCache

REM Delete AMD DirectX shader cache
if exist "%AMD_DX_PATH%" (
    rd /s /q "%AMD_DX_PATH%" 2>nul
)

REM Delete AMD DXC (DirectX 12 / Vulkan compiler) cache
if exist "%AMD_DXC_PATH%" (
    rd /s /q "%AMD_DXC_PATH%" 2>nul
)

REM Delete AMD Vulkan cache
if exist "%AMD_VK_PATH%" (
    rd /s /q "%AMD_VK_PATH%" 2>nul
)

REM Delete AMD OpenGL cache
if exist "%AMD_GL_PATH%" (
    rd /s /q "%AMD_GL_PATH%" 2>nul
)

REM Delete D3DSCache folder entirely (vendor-agnostic, still applies)
if exist "%D3D_PATH%" (
    rd /s /q "%D3D_PATH%" 2>nul
)

exit
