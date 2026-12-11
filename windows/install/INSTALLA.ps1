# Installa la webcam virtuale "iPad Webcam" (Windows 11). Si avvia da INSTALLA.bat (chiede i permessi di amministratore).
$ErrorActionPreference = 'Stop'
$src = $PSScriptRoot
$dst = Join-Path $env:ProgramData 'iPadWebcam'

Write-Host "Installazione di iPad Webcam in $dst ..."
New-Item -ItemType Directory -Force $dst | Out-Null

# se era gia' installata, rimuovi la vecchia camera prima di sovrascrivere i file
if (Test-Path "$dst\iPadWebcam.exe") { Start-Process "$dst\iPadWebcam.exe" -ArgumentList '/remove /quiet' -Wait }
# libera la DLL se la webcam e' in uso
Stop-Service FrameServerMonitor, FrameServer -Force -ErrorAction SilentlyContinue
Copy-Item "$src\iPadWebcamSource.dll" "$dst\iPadWebcamSource.dll" -Force
Copy-Item "$src\iPadWebcam.exe" "$dst\iPadWebcam.exe" -Force
Copy-Item "$src\DISINSTALLA.ps1" "$dst\DISINSTALLA.ps1" -Force
Get-ChildItem $dst | Unblock-File

# i servizi Frame Server (Local Service) devono poter leggere la DLL
icacls $dst /grant '*S-1-5-19:(OI)(CI)RX' '*S-1-5-18:(OI)(CI)RX' '*S-1-5-32-545:(OI)(CI)RX' | Out-Null

Start-Service FrameServer -ErrorAction SilentlyContinue
Start-Process regsvr32.exe -ArgumentList "/s `"$dst\iPadWebcamSource.dll`"" -Wait
Start-Process "$dst\iPadWebcam.exe" -Wait
