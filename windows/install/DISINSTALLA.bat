@echo off
powershell -NoProfile -Command "Start-Process powershell -Verb RunAs -ArgumentList '-NoProfile -ExecutionPolicy Bypass -File \"%ProgramData%\iPadWebcam\DISINSTALLA.ps1\"'"
