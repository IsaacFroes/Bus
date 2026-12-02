@echo off
rem Pauses the bus recording (it stops within 20 seconds), e.g. before turning
rem the PC off. Run watch_start.cmd to resume.
if not exist "%~dp0.cache\watch" mkdir "%~dp0.cache\watch"
type nul > "%~dp0.cache\watch\STOP"
echo Stopping the bus recording; it finishes within 20 seconds.
ping -n 5 127.0.0.1 >nul
