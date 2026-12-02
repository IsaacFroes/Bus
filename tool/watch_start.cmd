@echo off
rem Starts or resumes recording where every city bus is (tool\watch_buses.py),
rem in the background until Friday night. Safe to run again after turning the
rem PC back on: it never runs two copies.
start "" pythonw -I "%~dp0watch_buses.py" --until 2026-12-05T00:00
echo Recording bus positions in the background until Friday night.
echo Progress: %~dp0.cache\watch\watch.log
ping -n 5 127.0.0.1 >nul
