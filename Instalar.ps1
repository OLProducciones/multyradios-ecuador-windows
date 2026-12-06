# Instalador de MultyRadios Ecuador para Windows 1.0. Instalación automática, sin preguntas.
$ErrorActionPreference = 'Stop'
$Nombre = 'MultyRadios Ecuador'
$Origen = $PSScriptRoot
$Dest = Join-Path (Join-Path $env:LOCALAPPDATA 'Programs') $Nombre
$Log = Join-Path $env:TEMP 'MultyRadiosEcuador-instalacion.log'
function Registro($t) { Add-Content -Path $Log -Value ("{0} {1}" -f (Get-Date -Format 's'), $t) }
try {
    Registro "Inicio. Destino $Dest"
    Get-Process -Name wscript -ErrorAction SilentlyContinue | Out-Null
    $esActualizacion = Test-Path (Join-Path $Dest 'Multyradios.ps1')
    New-Item -ItemType Directory -Force -Path $Dest | Out-Null
    foreach ($f in @('Multyradios.ps1', 'Comprobar-Actualizacion.ps1', 'Lanzar.vbs', 'LICENCIA.txt', 'version.txt', 'Desinstalar.ps1', 'logo.png', 'multyradios.ico')) {
        $o = Join-Path $Origen $f
        if (Test-Path $o) { try { Copy-Item $o $Dest -Force } catch { Registro ("No se pudo copiar $f: " + $_.Exception.Message) } }
    }
    $sh = New-Object -ComObject WScript.Shell
    $carpetaInicio = Join-Path ([Environment]::GetFolderPath('Programs')) $Nombre
    New-Item -ItemType Directory -Force -Path $carpetaInicio | Out-Null
    $ico = Join-Path $Dest 'multyradios.ico'
    foreach ($ruta in @((Join-Path $carpetaInicio "$Nombre.lnk"), (Join-Path ([Environment]::GetFolderPath('Desktop')) "$Nombre.lnk"))) {
        $a = $sh.CreateShortcut($ruta)
        $a.TargetPath = 'wscript.exe'
        $a.Arguments = '"' + (Join-Path $Dest 'Lanzar.vbs') + '"'
        $a.WorkingDirectory = $Dest
        $a.Description = "$Nombre - creado por Osvaldo Luis Ortiz Martínez"
        if (Test-Path $ico) { $a.IconLocation = $ico }
        $a.Save()
    }
    $des = $sh.CreateShortcut((Join-Path $carpetaInicio "Desinstalar $Nombre.lnk"))
    $des.TargetPath = 'powershell.exe'
    $des.Arguments = '-NoProfile -ExecutionPolicy Bypass -File "' + (Join-Path $Dest 'Desinstalar.ps1') + '"'
    $des.Save()

    # Comprobación de actualizaciones cada 90 minutos aunque la app esté cerrada
    $accion = "powershell.exe -NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File """ + (Join-Path $Dest 'Comprobar-Actualizacion.ps1') + """"
    & schtasks.exe /create /f /tn "MultyRadios Ecuador actualizacion" /tr $accion /sc minute /mo 90 /it 2>&1 | Out-Null
    Registro "Tarea programada creada"

    # Abrir la app al terminar (la bienvenida suena sola)
    if (-not $esActualizacion) { Start-Process -FilePath 'wscript.exe' -ArgumentList ('"' + (Join-Path $Dest 'Lanzar.vbs') + '"') -WorkingDirectory $Dest }
    exit 0
} catch {
    Registro ("ERROR: " + $_.Exception.Message)
    exit 1
}
