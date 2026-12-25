@echo off

setlocal
cd /d "%~dp0"

if not "%GODOT_BIN%"=="" goto :have_bin
where godot >nul 2>nul
if not errorlevel 1 (
  set GODOT_BIN=godot
  goto :have_bin
)
if exist ".local\godot\Godot_v4.7.2-stable_win64_console.exe" (
  set GODOT_BIN=.local\godot\Godot_v4.7.2-stable_win64_console.exe
  goto :have_bin
)
set GODOT_BIN=godot

:have_bin
where "%GODOT_BIN%" >nul 2>nul
if errorlevel 1 (
  if not exist "%GODOT_BIN%" (
    echo.
    echo Could not find Godot.
    echo.
    echo Set GODOT_BIN to the full path of your godot.exe and run this again:
    echo     set GODOT_BIN=C:\path\to\Godot_v4.7.2-stable_win64_console.exe
    echo     test.bat
    echo.
    echo Or skip the terminal entirely: open tests\test_runner_scene.tscn
    echo in the Godot editor and press F6.
    echo.
    pause
    exit /b 127
  )
)

if not exist ".godot" (
  echo First run: importing project...
  "%GODOT_BIN%" --headless --path . --import >nul 2>nul
)

"%GODOT_BIN%" --headless --path . --script res://tests/run_tests.gd
if errorlevel 1 goto :done

"%GODOT_BIN%" --headless --path . --script res://tools/check_scene.gd
if not errorlevel 1 goto :done
echo check_scene failed once - retrying after a fresh --import...
"%GODOT_BIN%" --headless --path . --import >nul 2>nul
"%GODOT_BIN%" --headless --path . --script res://tools/check_scene.gd

:done
set EXITCODE=%errorlevel%
echo.
pause
exit /b %EXITCODE%
