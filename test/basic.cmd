@echo off
rem ifconfig lists the loopback under its Linux name on any machine.
setlocal
set "hit="&for /f "delims=" %%L in ('call "%BIN%\ifconfig" -a ^| "%SystemRoot%\System32\findstr.exe" /b /c:"lo: flags="') do set "hit=1"
if defined hit (echo ok ifconfig -a shows lo) else (echo FAIL ifconfig -a)
call "%BIN%\ifconfig" nope_zz0 >NUL 2>&1
if not "%errorlevel%" == "0" (echo ok unknown interface fails) else (echo FAIL unknown interface)
