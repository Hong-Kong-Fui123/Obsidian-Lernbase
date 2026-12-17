<#
.SYNOPSIS
  AZ-802-Lernfortschritt über GitHub zwischen Schul-PC und Home-Lab synchronisieren.

.DESCRIPTION
  -Start : git pull + aktuelle Fortschrittsdatei als Downloads\az802-import.json bereitlegen (in der App importieren)
  ohne   : neuesten App-Export (Downloads\az802-fortschritt*.json) mit dem Stand im Repo zusammenführen,
           committen und pushen. Nichts geht verloren: pro Frage gewinnt der neuere Eintrag,
           Prüfungsergebnisse werden vereinigt.

.EXAMPLE
  .\az802-sync.ps1 -Start
  .\az802-sync.ps1
  .\az802-sync.ps1 -Export "D:\Mein\export.json"
#>
param(
    [switch]$Start,
    [string]$Repo = (Split-Path $PSScriptRoot -Parent),
    [string]$Export
)

$ErrorActionPreference = 'Stop'
$ziel      = Join-Path $Repo 'Fortschritt\az802-fortschritt.json'
$downloads = Join-Path $HOME 'Downloads'
$utf8      = New-Object System.Text.UTF8Encoding $false

function G {
    & git -C $Repo @args
    if ($LASTEXITCODE -ne 0) { throw "git $($args -join ' ') fehlgeschlagen" }
}

function Lies($pfad) {
    [System.IO.File]::ReadAllText($pfad, $utf8) | ConvertFrom-Json
}

function Datum($s) {
    if ($null -eq $s) { return [datetime]::MinValue }
    [datetime]$s
}

# Vereinigung zweier Objekte, $b gewinnt bei gleichen Schlüsseln
function Vereinige($a, $b) {
    $r = [ordered]@{}
    foreach ($o in @($a, $b)) {
        if ($null -ne $o) { foreach ($p in $o.PSObject.Properties) { $r[$p.Name] = $p.Value } }
    }
    New-Object psobject -Property $r
}

# Fragen: pro Frage gewinnt der Eintrag mit neuerem Datum (bei Gleichstand mehr Versuche)
function VereinigeFragen($a, $b) {
    $r = [ordered]@{}
    foreach ($o in @($a, $b)) {
        if ($null -eq $o) { continue }
        foreach ($p in $o.PSObject.Properties) {
            $v = $r[$p.Name]; $n = $p.Value
            if ($null -eq $v -or
                (Datum $n.date) -gt (Datum $v.date) -or
                ((Datum $n.date) -eq (Datum $v.date) -and $n.timed -ge $v.timed)) {
                $r[$p.Name] = $n
            }
        }
    }
    New-Object psobject -Property $r
}

Push-Location $Repo
try {
    G rev-parse --is-inside-work-tree | Out-Null
    G pull --rebase --autostash

    # ---------- Start: Stand holen ----------
    if ($Start) {
        if (-not (Test-Path $ziel)) { Write-Host "Noch kein Fortschritt im Repo ($ziel)." -ForegroundColor Yellow; return }
        $imp = Join-Path $downloads 'az802-import.json'
        Copy-Item $ziel $imp -Force
        Write-Host "Aktueller Stand bereit: $imp  -> in der App importieren." -ForegroundColor Green
        return
    }

    # ---------- Ende: Export zusammenführen ----------
    if (-not $Export) {
        $datei = Get-ChildItem $downloads -Filter 'az802-fortschritt*.json' -File |
                 Sort-Object LastWriteTime -Descending | Select-Object -First 1
        if (-not $datei) { throw "Kein Export gefunden: $downloads\az802-fortschritt*.json" }
        $Export = $datei.FullName
    }
    Write-Host "Export: $Export"
    $neu = Lies $Export
    if ($neu.v -ne 1) { Write-Warning "Unbekannte Dateiversion v=$($neu.v) – trotzdem fortfahren." }

    if (Test-Path $ziel) {
        $alt = Lies $ziel
        $neu.gelesen = Vereinige $alt.gelesen $neu.gelesen
        $neu.quiz    = Vereinige $alt.quiz    $neu.quiz
        $neu.marken  = Vereinige $alt.marken  $neu.marken
        $neu.nz.quiz = Vereinige $alt.nz.quiz $neu.nz.quiz

        $a = $alt.nz.az802; $b = $neu.nz.az802
        $b.questions = VereinigeFragen $a.questions $b.questions
        $b.notes     = Vereinige $a.notes    $b.notes
        $b.learning  = Vereinige $a.learning $b.learning

        $ex = @{}
        foreach ($e in (@($a.exams) + @($b.exams))) { if ($null -ne $e) { $ex[[string]$e.date] = $e } }
        $b.exams = @($ex.Values | Sort-Object { Datum $_.date } -Descending)
    }
    else {
        New-Item (Split-Path $ziel) -ItemType Directory -Force | Out-Null
    }

    $json = $neu | ConvertTo-Json -Depth 30 -Compress
    [System.IO.File]::WriteAllText($ziel, $json, $utf8)

    G add -- $ziel
    & git -C $Repo diff --cached --quiet
    if ($LASTEXITCODE -eq 0) {
        Write-Host "Keine Änderung – nichts zu pushen." -ForegroundColor Yellow
    }
    else {
        G commit -m "AZ-802 Fortschritt $env:COMPUTERNAME $(Get-Date -Format 'yyyy-MM-dd HH:mm')"
        G push
        Write-Host "Gepusht." -ForegroundColor Green
    }

    # Export wegräumen, damit er nicht erneut verarbeitet wird
    $archiv = Join-Path $downloads 'az802-verarbeitet'
    New-Item $archiv -ItemType Directory -Force | Out-Null
    Move-Item $Export (Join-Path $archiv ("{0:yyyyMMdd-HHmmss}_{1}" -f (Get-Date), (Split-Path $Export -Leaf))) -Force

    $q = @($neu.nz.az802.questions.PSObject.Properties).Count
    $p = @($neu.nz.az802.exams)
    Write-Host ("Fragen: {0} | Prüfungen: {1} | Letzte: {2} %" -f $q, $p.Count, $p[0].score)
}
finally {
    Pop-Location
}
