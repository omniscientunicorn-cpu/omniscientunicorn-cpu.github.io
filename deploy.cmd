@echo off
setlocal EnableExtensions DisableDelayedExpansion
cd /d "%~dp0"

where git.exe >nul 2>nul
if errorlevel 1 (
  echo ERROR: Git was not found. Install Git for Windows and try again.
  goto failed
)

rem Trust only this checkout for this run; avoids Git's safe-directory warning.
set "GIT_CONFIG_COUNT=1"
set "GIT_CONFIG_KEY_0=safe.directory"
set "GIT_CONFIG_VALUE_0=%CD%"

set "CURRENT_BRANCH="
for /f "delims=" %%B in ('git branch --show-current 2^>nul') do set "CURRENT_BRANCH=%%B"
if not defined CURRENT_BRANCH (
  echo ERROR: This folder is not a Git repository, or Git could not read it.
  goto failed
)
if /i not "%CURRENT_BRANCH%"=="main" (
  echo ERROR: Please switch to the main branch before publishing.
  echo Current branch: %CURRENT_BRANCH%
  goto failed
)

git remote get-url origin >nul 2>nul
if errorlevel 1 (
  echo ERROR: No Git remote named origin is configured.
  goto failed
)

echo.
echo Preparing Markdown image paths...
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0scripts\prepare-images.ps1"
if errorlevel 1 (
  echo ERROR: Image preparation failed. Fix the warning above before publishing.
  goto failed
)

set "COMMIT_MESSAGE=%~1"
if not defined COMMIT_MESSAGE set "COMMIT_MESSAGE=Update blog"

echo.
echo Staging changes...
git add -A
if errorlevel 1 goto failed

git diff --cached --quiet
if errorlevel 2 goto failed
if errorlevel 1 goto commit_changes
echo No new changes to commit. Checking for pending uploads.
goto push_changes

:commit_changes
echo Creating commit: %COMMIT_MESSAGE%
git commit -m "%COMMIT_MESSAGE%"
if errorlevel 1 goto failed

:push_changes
echo.
echo Pushing main to GitHub, including all previously unpushed commits...
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0scripts\push-main.ps1"
if errorlevel 1 goto failed

echo.
echo Push completed. Check the Actions tab for the Pages deployment.
goto success

:failed
echo.
echo Publishing stopped. Check the error above.
echo Local commits are saved. Run deploy.cmd again to push pending commits.
pause
exit /b 1

:success
echo.
pause
exit /b 0
