# Authored by David Hippisley-Cox
# project: transfer_databases
# analysis plan version: NA
$SourceDb = "{{DATA_ROOT}}\mariadb-12.3.2-winx64\data\aurum_dev"

$TargetDb = "{{DATA_ROOT}}\mariadb-12.3.2-winx64\data\aurum_placeholder"

$Tables = @(
    'consultation',
    'drugissue',
    'observation',
    'patient',
    'practice',
    'problem',
    'referral',
    'staff'
)

$Files = @()

foreach ($Table in $Tables) {

    $Ibd = Join-Path $SourceDb "$Table.ibd"
    $Cfg = Join-Path $SourceDb "$Table.cfg"

    if (-not (Test-Path -LiteralPath $Ibd)) {
        throw "Missing source file: $Ibd"
    }

    if (-not (Test-Path -LiteralPath $Cfg)) {
        throw "Missing source file: $Cfg"
    }

    $Files += "$Table.ibd"
    $Files += "$Table.cfg"
}

Write-Host "Copying tables directly to target..."

& robocopy.exe `
    $SourceDb `
    $TargetDb `
    $Files `
    /J `
    /R:2 `
    /W:5 `
    /COPY:DAT `
    /NP

$Rc = $LASTEXITCODE

if ($Rc -ge 8) {
    throw "Robocopy failed with exit code $Rc"
}

Write-Host "Copy completed successfully. Robocopy exit code: $Rc"