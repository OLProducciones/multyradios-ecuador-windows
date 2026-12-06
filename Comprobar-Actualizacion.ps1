# Busca la última versión de MultyRadios Ecuador para Windows y la instala sola, sin preguntas.
param([switch]$Manual)
try { [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12 } catch {}
$Repo = 'OLProducciones/multyradios-ecuador-windows'
$Dir = $PSScriptRoot
$Version = '1.0'
try { $Version = (Get-Content (Join-Path $Dir 'version.txt') -Raw).Trim() } catch {}

function EsMasNueva($tag, $actual) {
    $a = ($tag -replace '[^0-9.]', '') -split '\.'
    $b = ($actual -replace '[^0-9.]', '') -split '\.'
    for ($i = 0; $i -lt 4; $i++) {
        $x = if ($i -lt $a.Count) { [int]$a[$i] } else { 0 }
        $y = if ($i -lt $b.Count) { [int]$b[$i] } else { 0 }
        if ($x -ne $y) { return $x -gt $y }
    }
    return $false
}

try {
    $resp = Invoke-RestMethod -Uri "https://api.github.com/repos/$Repo/releases/latest" -Headers @{ 'User-Agent' = 'MultyRadiosEcuador' } -TimeoutSec 15
    $tag = $resp.tag_name
    if (-not (EsMasNueva $tag $Version)) {
        if ($Manual) {
            Add-Type -AssemblyName System.Windows.Forms
            [void][System.Windows.Forms.MessageBox]::Show("Ya tienes la última versión, la $Version.", 'MultyRadios Ecuador', 'OK', 'Information')
        }
        exit 0
    }
    $asset = $resp.assets | Where-Object { $_.name -like '*.exe' } | Select-Object -First 1
    if (-not $asset) { exit 0 }
    $destino = Join-Path $env:TEMP $asset.name
    Invoke-WebRequest -Uri $asset.browser_download_url -OutFile $destino -TimeoutSec 300
    Start-Process -FilePath $destino -WindowStyle Hidden
} catch {
    if ($Manual) {
        Add-Type -AssemblyName System.Windows.Forms
        [void][System.Windows.Forms.MessageBox]::Show('No se pudo buscar actualizaciones. Revisa tu conexión a internet.', 'MultyRadios Ecuador', 'OK', 'Error')
    }
}
