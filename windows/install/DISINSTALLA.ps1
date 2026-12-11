# Rimuove la webcam virtuale "iPad Webcam"
$dst = Join-Path $env:ProgramData 'iPadWebcam'
if (Test-Path "$dst\iPadWebcam.exe") { Start-Process "$dst\iPadWebcam.exe" -ArgumentList '/remove' -Wait }
if (Test-Path "$dst\iPadWebcamSource.dll") { Start-Process regsvr32.exe -ArgumentList "/u /s `"$dst\iPadWebcamSource.dll`"" -Wait }
Write-Host "Fatto. Puoi cancellare la cartella $dst dopo un riavvio."
