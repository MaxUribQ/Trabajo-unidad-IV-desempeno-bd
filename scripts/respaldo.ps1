$raiz = Split-Path -Parent $PSScriptRoot
$dest = Join-Path $raiz "backups"
$log  = Join-Path $raiz "evidencias\4.7-automatizacion\respaldo-log.txt"
New-Item -ItemType Directory -Force -Path $dest | Out-Null
New-Item -ItemType Directory -Force -Path (Split-Path $log) | Out-Null
$sello = Get-Date -Format "yyyyMMdd-HHmmss"
$fallo = $false

function Registrar($motor, $archivo, $codigo, $seg) {
    $tam = 0
    if (Test-Path $archivo) { $tam = (Get-Item $archivo).Length }
    $estado = "OK"
    if ($codigo -ne 0 -or $tam -le 0) { $estado = "FALLO"; $script:fallo = $true }
    $linea = "{0} | {1} | {2} | duracion {3:N1} s | codigo {4} | {5} bytes | {6}" -f `
        (Get-Date -Format "yyyy-MM-dd HH:mm:ss"), $motor, $estado, $seg, $codigo, $tam, $archivo
    Add-Content -Path $log -Value $linea
    Write-Host $linea
    if ($estado -eq "FALLO") { Add-Content -Path $log -Value "ALERTA: respaldo de $motor fallo" }
}

#postgreSQL(formato custom)
$pgArchivo = Join-Path $dest "bdventas-$sello.dump"
$t = Get-Date
docker exec dba-u4-pg pg_dump -U postgres -Fc -f /tmp/bdventas.dump bdventas
$c = $LASTEXITCODE
if ($c -eq 0) { docker cp dba-u4-pg:/tmp/bdventas.dump $pgArchivo; $c = $LASTEXITCODE }
Registrar "PostgreSQL" $pgArchivo $c ((Get-Date) - $t).TotalSeconds

# mongoDB(archivo comprimido)
$mgArchivo = Join-Path $dest "bdventas-mongo-$sello.archive.gz"
$t = Get-Date
docker exec dba-u4-mongo mongodump --db bdventas --archive=/tmp/bdventas.archive.gz --gzip
$c = $LASTEXITCODE
if ($c -eq 0) { docker cp dba-u4-mongo:/tmp/bdventas.archive.gz $mgArchivo; $c = $LASTEXITCODE }
Registrar "MongoDB" $mgArchivo $c ((Get-Date) - $t).TotalSeconds

#espacio libre en el disco
$unidad = (Get-Item $raiz).PSDrive
$libreGB = [math]::Round($unidad.Free / 1GB, 1)
$total = $unidad.Free + $unidad.Used
$pctLibre = [math]::Round(100 * $unidad.Free / $total, 1)
Add-Content -Path $log -Value ("{0} | Espacio libre: {1} GB ({2} %)" -f (Get-Date -Format "yyyy-MM-dd HH:mm:ss"), $libreGB, $pctLibre)
if ($pctLibre -lt 15) { Add-Content -Path $log -Value "ALERTA: espacio libre bajo (menos de 15 %)"; $fallo = $true }

if ($fallo) { exit 1 } else { exit 0 }