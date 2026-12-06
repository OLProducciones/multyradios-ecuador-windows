# MultyRadios Ecuador para Windows. Creado por Osvaldo Luis Ortiz Martínez.
Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing
try { Add-Type -AssemblyName System.Speech } catch {}

$Nombre = 'MultyRadios Ecuador'
$Dir = $PSScriptRoot
$Version = '1.0'
try { $Version = (Get-Content (Join-Path $Dir 'version.txt') -Raw).Trim() } catch {}

# Emisoras de MultyRadios Ecuador (multyradios.com/emisoras) y Región Latina
$Base = @(
    @{ N = 'La Más Querida'; U = 'https://streamtotal.net/proxy/querida/stream' },
    @{ N = 'La Voz de Crucita'; U = 'https://stream2.mcvhost.com/lavozdecrucita' },
    @{ N = 'Quiteña Stereo'; U = 'https://streamtotal.net/proxy/wilson/stream' },
    @{ N = 'Radio Cristo del Consuelo'; U = 'https://stream.zeno.fm/qxhr822pq7zuv' },
    @{ N = 'Radio Toquilla Plus'; U = 'https://one.cloudstreaming.eu/proxy/radiomalchingui/stream' },
    @{ N = 'Región Latina'; U = 'http://jcbroadcast.org:8000/regionlatina' },
    @{ N = 'Vanidad Plus'; U = 'https://one.cloudstreaming.eu/proxy/vanidadfm/stream' }
)
$CarpetaDatos = Join-Path $env:APPDATA 'MultyRadios Ecuador'
$ArchivoExtra = Join-Path $CarpetaDatos 'mis-emisoras.txt'

function CargarExtras {
    $r = @()
    try {
        if (Test-Path $ArchivoExtra) {
            foreach ($l in (Get-Content $ArchivoExtra -Encoding UTF8)) {
                $p = $l -split '\|', 2
                if ($p.Count -eq 2 -and $p[0].Trim() -and $p[1].Trim() -match '^https?://') { $r += @{ N = $p[0].Trim(); U = $p[1].Trim(); Extra = $true } }
            }
        }
    } catch {}
    return $r
}
function GuardarExtras($lista) {
    try {
        New-Item -ItemType Directory -Force -Path $CarpetaDatos | Out-Null
        $lineas = @(); foreach ($e in $lista) { $lineas += ($e.N + '|' + $e.U) }
        Set-Content -Path $ArchivoExtra -Value $lineas -Encoding UTF8
    } catch {}
}
$script:extras = @(CargarExtras)
$script:todas = @()
function ReconstruirLista($seleccion) {
    $t = @(); foreach ($e in $Base) { $t += @{ N = $e.N; U = $e.U; Extra = $false } }
    foreach ($e in $script:extras) { $t += $e }
    $script:todas = @($t | Sort-Object { $_.N }, { $_.U })
    $lista.Items.Clear()
    foreach ($e in $script:todas) { [void]$lista.Items.Add($e.N) }
    if ($lista.Items.Count -gt 0) {
        $i = 0
        if ($seleccion) { for ($k = 0; $k -lt $script:todas.Count; $k++) { if ($script:todas[$k].N -eq $seleccion) { $i = $k; break } } }
        $lista.SelectedIndex = $i
    }
}

$voz = $null
try { $voz = New-Object System.Speech.Synthesis.SpeechSynthesizer } catch {}
function Decir($t) { if ($voz) { try { $voz.SpeakAsyncCancelAll(); $voz.SpeakAsync($t) | Out-Null } catch {} } }

$wmp = New-Object -ComObject WMPlayer.OCX
$wmp.settings.volume = 80
$script:sonando = $false
$script:actual = $null

$azul = [System.Drawing.ColorTranslator]::FromHtml('#0B2A4A')
$dorado = [System.Drawing.ColorTranslator]::FromHtml('#FFC72C')

$form = New-Object System.Windows.Forms.Form
$form.Text = "$Nombre - creado por Osvaldo Luis Ortiz Martínez"
$form.Width = 640; $form.Height = 780; $form.StartPosition = 'CenterScreen'
$form.Font = New-Object System.Drawing.Font('Segoe UI', 13)
$form.KeyPreview = $true
$form.BackColor = [System.Drawing.Color]::White
try { $ico = Join-Path $Dir 'multyradios.ico'; if (Test-Path $ico) { $form.Icon = New-Object System.Drawing.Icon($ico) } } catch {}

$estado = New-Object System.Windows.Forms.Label
$estado.Dock = 'Top'; $estado.Height = 56; $estado.TextAlign = 'MiddleCenter'
$estado.AccessibleName = 'Estado'
$estado.BackColor = $azul; $estado.ForeColor = $dorado
$estado.Font = New-Object System.Drawing.Font('Segoe UI', 13, [System.Drawing.FontStyle]::Bold)
$estado.Text = "$Nombre. Elige una emisora y pulsa Intro."
function EstablecerEstado($t) { $estado.Text = $t; Decir $t }

$logo = New-Object System.Windows.Forms.PictureBox
$logo.Dock = 'Top'; $logo.Height = 130; $logo.SizeMode = 'Zoom'
$logo.AccessibleName = 'Logo de MultyRadios Ecuador'
try { $lp = Join-Path $Dir 'logo.png'; if (Test-Path $lp) { $logo.Image = [System.Drawing.Image]::FromFile($lp) } } catch {}

$panelBot = New-Object System.Windows.Forms.FlowLayoutPanel
$panelBot.Dock = 'Bottom'; $panelBot.Height = 150; $panelBot.FlowDirection = 'LeftToRight'; $panelBot.WrapContents = $true
$panelBot.Padding = '10,6,10,6'

$lista = New-Object System.Windows.Forms.ListBox
$lista.Dock = 'Fill'
$lista.Font = New-Object System.Drawing.Font('Segoe UI', 15)
$lista.AccessibleName = 'Emisoras. Usa las flechas arriba y abajo y pulsa Intro para escuchar.'
$lista.IntegralHeight = $false

$form.Controls.Add($lista)
$form.Controls.Add($panelBot)
$form.Controls.Add($logo)
$form.Controls.Add($estado)

function Boton($texto, $nombreAcc, $ancho, $accion) {
    $b = New-Object System.Windows.Forms.Button
    $b.Text = $texto; $b.AccessibleName = $nombreAcc
    $b.Width = $ancho; $b.Height = 42; $b.FlatStyle = 'System'
    $b.Add_Click($accion)
    $panelBot.Controls.Add($b)
    return $b
}

function Reproducir {
    $i = $lista.SelectedIndex
    if ($i -lt 0 -or $i -ge $script:todas.Count) { EstablecerEstado 'Elige primero una emisora.'; return }
    $e = $script:todas[$i]
    try {
        $wmp.URL = $e.U
        $wmp.controls.play()
        $script:sonando = $true
        $script:actual = $e
        EstablecerEstado ('Conectando con ' + $e.N + '.')
    } catch { EstablecerEstado 'No se pudo conectar. Revisa tu internet e intenta otra vez.' }
}
function Pausar {
    if ($script:sonando) {
        try { $wmp.controls.stop() } catch {}
        $script:sonando = $false
        EstablecerEstado 'Detenida.'
    } elseif ($script:actual) {
        Reproducir
    }
}
function Volumen($d) {
    $v = [Math]::Max(0, [Math]::Min(100, $wmp.settings.volume + $d))
    $wmp.settings.volume = $v
    EstablecerEstado ("Volumen $v de 100.")
}

function AgregarEmisora {
    $f = New-Object System.Windows.Forms.Form
    $f.Text = 'Agregar emisora'; $f.Width = 560; $f.Height = 330; $f.StartPosition = 'CenterParent'
    $f.Font = New-Object System.Drawing.Font('Segoe UI', 12)
    $f.FormBorderStyle = 'FixedDialog'; $f.MaximizeBox = $false; $f.MinimizeBox = $false
    $l1 = New-Object System.Windows.Forms.Label; $l1.Text = 'Nombre de la emisora:'; $l1.Left = 16; $l1.Top = 14; $l1.Width = 500; $l1.Height = 26
    $t1 = New-Object System.Windows.Forms.TextBox; $t1.Left = 16; $t1.Top = 42; $t1.Width = 500; $t1.AccessibleName = 'Nombre de la emisora'
    $l2 = New-Object System.Windows.Forms.Label; $l2.Text = 'Enlace de la transmisión (empieza con http o https):'; $l2.Left = 16; $l2.Top = 88; $l2.Width = 500; $l2.Height = 26
    $t2 = New-Object System.Windows.Forms.TextBox; $t2.Left = 16; $t2.Top = 116; $t2.Width = 500; $t2.AccessibleName = 'Enlace de la transmisión, empieza con http o https'
    $ok = New-Object System.Windows.Forms.Button; $ok.Text = 'Agregar'; $ok.AccessibleName = 'Agregar la emisora'; $ok.Left = 16; $ok.Top = 176; $ok.Width = 160; $ok.Height = 44
    $ca = New-Object System.Windows.Forms.Button; $ca.Text = 'Cancelar'; $ca.AccessibleName = 'Cancelar'; $ca.Left = 190; $ca.Top = 176; $ca.Width = 160; $ca.Height = 44; $ca.DialogResult = 'Cancel'
    $msg = New-Object System.Windows.Forms.Label; $msg.Left = 16; $msg.Top = 232; $msg.Width = 500; $msg.Height = 50; $msg.AccessibleName = 'Mensaje'
    $f.Controls.AddRange(@($l1, $t1, $l2, $t2, $ok, $ca, $msg))
    $f.CancelButton = $ca
    $script:nuevoNombre = ''
    $ok.Add_Click({
        $n = $t1.Text.Trim(); $u = $t2.Text.Trim()
        if (-not $n) { $msg.Text = 'Escribe el nombre de la emisora.'; Decir $msg.Text; $t1.Focus(); return }
        if ($u -notmatch '^https?://\S+$') { $msg.Text = 'El enlace debe empezar con http o https.'; Decir $msg.Text; $t2.Focus(); return }
        $script:extras = @($script:extras) + @(@{ N = $n; U = $u; Extra = $true })
        GuardarExtras $script:extras
        $script:nuevoNombre = $n
        $f.DialogResult = 'OK'; $f.Close()
    })
    $f.Add_Shown({ $t1.Focus() })
    $r = $f.ShowDialog()
    if ($r -eq 'OK' -and $script:nuevoNombre) {
        ReconstruirLista $script:nuevoNombre
        EstablecerEstado ('Emisora agregada: ' + $script:nuevoNombre + '. Pulsa Intro para escucharla.')
    }
}
function QuitarEmisora {
    $i = $lista.SelectedIndex
    if ($i -lt 0) { return }
    $e = $script:todas[$i]
    if (-not $e.Extra) { EstablecerEstado 'Esa emisora viene incluida y no se puede quitar. Solo se quitan las que tú agregas.'; return }
    $r = [System.Windows.Forms.MessageBox]::Show("¿Quitar la emisora $($e.N) de tu lista?", $Nombre, 'YesNo', 'Question')
    if ($r -ne 'Yes') { return }
    $nuevo = @(); $quitada = $false
    foreach ($x in $script:extras) { if (-not $quitada -and $x.N -eq $e.N -and $x.U -eq $e.U) { $quitada = $true } else { $nuevo += $x } }
    $script:extras = $nuevo
    GuardarExtras $script:extras
    ReconstruirLista ''
    EstablecerEstado ('Emisora quitada: ' + $e.N + '.')
}

$bPlay = Boton 'Escuchar (Intro)' 'Escuchar la emisora elegida, tecla Intro' 190 { Reproducir }
$bStop = Boton 'Detener (Espacio)' 'Detener o continuar, tecla Espacio' 190 { Pausar }
$bMas = Boton 'Volumen más' 'Subir el volumen, tecla signo más' 150 { Volumen 10 }
$bMenos = Boton 'Volumen menos' 'Bajar el volumen, tecla signo menos' 160 { Volumen -10 }
$bAdd = Boton 'Agregar emisora (Control N)' 'Agregar más emisoras, tecla Control N' 250 { AgregarEmisora }
$bDel = Boton 'Quitar emisora (Supr)' 'Quitar una emisora que agregaste, tecla Suprimir' 220 { QuitarEmisora }
$bUpd = Boton 'Buscar actualización' 'Buscar actualización de la aplicación' 200 {
    EstablecerEstado 'Buscando actualización...'
    & (Join-Path $Dir 'Comprobar-Actualizacion.ps1') -Manual
}
$bAbout = Boton 'Acerca de y licencia' 'Acerca de y licencia' 200 {
    $lic = ''
    try { $lic = Get-Content (Join-Path $Dir 'LICENCIA.txt') -Raw -Encoding UTF8 } catch {}
    $lf = New-Object System.Windows.Forms.Form
    $lf.Text = "Acerca de $Nombre"; $lf.Width = 720; $lf.Height = 600; $lf.StartPosition = 'CenterScreen'
    $tb = New-Object System.Windows.Forms.TextBox
    $tb.Multiline = $true; $tb.ReadOnly = $true; $tb.ScrollBars = 'Vertical'; $tb.Dock = 'Fill'
    $tb.AccessibleName = 'Acerca de y licencia'
    $ayuda = "Atajos de teclado: flechas arriba y abajo, elegir emisora. Intro, escuchar la emisora elegida. Barra espaciadora, detener o continuar. Signo más y signo menos, volumen. Control más N, agregar una emisora nueva con su nombre y su enlace. Suprimir, quitar una emisora que agregaste. Con Tab recorres los botones."
    $tb.Text = "$Nombre para Windows, versión $Version.`r`nCreado por Osvaldo Luis Ortiz Martínez.`r`nEmisoras de MultyRadios Ecuador (multyradios.com) y Región Latina.`r`n$ayuda`r`n`r`n$lic"
    $tb.Select(0,0)
    $bc = New-Object System.Windows.Forms.Button; $bc.Text = 'Cerrar'; $bc.DialogResult = 'OK'; $bc.Dock = 'Bottom'; $bc.Height = 40
    $lf.Controls.Add($tb); $lf.Controls.Add($bc); $lf.AcceptButton = $bc
    [void]$lf.ShowDialog()
}

$form.Add_KeyDown({
    param($s, $e)
    if ($e.Control -and $e.KeyCode -eq 'N') { $e.SuppressKeyPress = $true; AgregarEmisora; return }
    if ($e.Control -or $e.Alt) { return }
    $foco = $form.ActiveControl
    if ($foco -is [System.Windows.Forms.Button] -and ($e.KeyCode -eq 'Space' -or $e.KeyCode -eq 'Return')) { return }
    switch ($e.KeyCode) {
        'Return' { $e.SuppressKeyPress = $true; Reproducir }
        'Space' { $e.SuppressKeyPress = $true; Pausar }
        'Delete' { $e.SuppressKeyPress = $true; QuitarEmisora }
        'Oemplus' { $e.SuppressKeyPress = $true; Volumen 10 }
        'Add' { $e.SuppressKeyPress = $true; Volumen 10 }
        'OemMinus' { $e.SuppressKeyPress = $true; Volumen -10 }
        'Subtract' { $e.SuppressKeyPress = $true; Volumen -10 }
    }
})
$lista.Add_DoubleClick({ Reproducir })

# Reconexión si la transmisión se corta
$tRec = New-Object System.Windows.Forms.Timer
$tRec.Interval = 8000
$tRec.Add_Tick({
    if ($script:sonando -and $script:actual) {
        $ps = 0; try { $ps = [int]$wmp.playState } catch {}
        if ($ps -eq 1 -or $ps -eq 8 -or $ps -eq 10) {
            try { $wmp.URL = $script:actual.U; $wmp.controls.play() } catch {}
        } elseif ($ps -eq 3 -and $estado.Text -like 'Conectando*') {
            $estado.Text = 'Escuchando ' + $script:actual.N + '.'
            Decir ('Escuchando ' + $script:actual.N)
        }
    }
})
$tRec.Start()

# Buscar actualizaciones cada 90 minutos mientras la app está abierta
$tUpd = New-Object System.Windows.Forms.Timer
$tUpd.Interval = 90 * 60 * 1000
$tUpd.Add_Tick({ try { & (Join-Path $Dir 'Comprobar-Actualizacion.ps1') } catch {} })
$tUpd.Start()

$form.Add_FormClosing({ try { $wmp.controls.stop() } catch {} })
$form.Add_Shown({
    ReconstruirLista ''
    $lista.Focus()
    Decir "$Nombre. Elige una emisora con las flechas y pulsa Intro."
    try { & (Join-Path $Dir 'Comprobar-Actualizacion.ps1') } catch {}
})
[void]$form.ShowDialog()
