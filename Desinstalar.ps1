# Desinstalador de MultyRadios Ecuador para Windows
Add-Type -AssemblyName System.Windows.Forms
$Nombre = 'MultyRadios Ecuador'
$Dir = $PSScriptRoot
$r = [System.Windows.Forms.MessageBox]::Show("¿Quitar $Nombre de esta computadora?", $Nombre, 'YesNo', 'Question')
if ($r -ne 'Yes') { exit 0 }
& schtasks.exe /delete /f /tn "MultyRadios Ecuador actualizacion" 2>&1 | Out-Null
$carpetaInicio = Join-Path ([Environment]::GetFolderPath('Programs')) $Nombre
Remove-Item -Recurse -Force $carpetaInicio -ErrorAction SilentlyContinue
Remove-Item -Force (Join-Path ([Environment]::GetFolderPath('Desktop')) "$Nombre.lnk") -ErrorAction SilentlyContinue
Start-Process cmd.exe -ArgumentList '/c timeout /t 2 >nul & rmdir /s /q "' + $Dir + '"' -WindowStyle Hidden
[void][System.Windows.Forms.MessageBox]::Show("$Nombre quedó desinstalado.", $Nombre, 'OK', 'Information')
