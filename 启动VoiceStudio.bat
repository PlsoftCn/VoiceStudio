@echo off
chcp 65001 >nul
setlocal EnableExtensions EnableDelayedExpansion
title VoiceStudio 源码启动器

cd /d "%~dp0"

echo ============================================================
echo   VoiceStudio 源码版启动器（bun + Python 后端 + Electron）
echo   目录: %~dp0
echo ============================================================
echo.

rem ============================================================
rem  Electron 二进制走国内镜像，避免 github 直连超时
rem ============================================================
set "ELECTRON_MIRROR=https://npmmirror.com/mirrors/electron/"

rem ---------- 1. 检查 bun ----------
where bun >nul 2>nul
if not errorlevel 1 goto :have_bun
echo [准备] 未检测到 bun，正在自动安装...
where npm >nul 2>nul
if not errorlevel 1 (
  call npm install -g bun
) else (
  powershell -NoProfile -ExecutionPolicy Bypass -Command "irm bun.sh/install.ps1 | iex"
  set "PATH=%USERPROFILE%\.bun\bin;%PATH%"
)
where bun >nul 2>nul
if errorlevel 1 (
  echo [失败] bun 安装未成功。请手动执行: npm install -g bun
  pause
  exit /b 1
)
echo [完成] bun 已就绪
:have_bun

rem ---------- 2. 首次安装依赖 ----------
if exist "node_modules\electron" goto :have_modules
echo.
echo [安装] 首次运行，正在安装 JS 依赖（约 1 GB，需几分钟）...
call bun install
echo.
echo [提示] 上面若出现 symlink 失败属正常（Windows 权限限制），继续即可
:have_modules

rem ---------- 3. 修正 electron workspace 联接 ----------
if exist "node_modules\voicestudio-electron\package.json" goto :have_link
echo [修复] 补建 electron workspace 联接...
if exist "node_modules\voicestudio-electron" rmdir "node_modules\voicestudio-electron" 2>nul
cmd /c mklink /J "%~dp0node_modules\voicestudio-electron" "%~dp0electron" >nul 2>&1
:have_link

rem ---------- 4. 确保 Electron 运行时 ----------
if exist "node_modules\electron\dist\electron.exe" goto :have_electron
echo [安装] 下载 Electron 运行时（走国内镜像）...
node "node_modules\electron\install.js"
if not exist "node_modules\electron\dist\electron.exe" (
  echo [失败] Electron 运行时下载失败，请检查网络后重试
  pause
  exit /b 1
)
:have_electron

rem ---------- 5. 确保 Python 环境 ----------
if exist ".venv\Scripts\python.exe" goto :have_venv
echo.
echo [安装] 首次运行，正在准备 Python 后端环境（约 1.7 GB，耗时较长）...
call bun run setup:api
if not exist ".venv\Scripts\python.exe" (
  echo [失败] Python 环境准备失败，详见 docs\install\windows.md
  pause
  exit /b 1
)
:have_venv

rem ---------- 6. 启动 ----------
echo.
echo ============================================================
echo   启动 VoiceStudio
echo   首次进入界面需在应用内下载模型（数 GB，CPU 推理）
echo   关闭本窗口或按 Ctrl+C 即停止服务
echo ============================================================
echo.

rem 跳过 root 的 predev 钩子：它会重跑 bun install，并因符号链接失败而中断。
call bun run --cwd electron dev

echo.
echo [结束] VoiceStudio 已退出（退出码 %errorlevel%）
echo   常见问题: %~dp0docs\install\troubleshooting.md
pause
exit /b 0