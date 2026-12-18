$raiz = Split-Path -Parent $PSScriptRoot
$dest = Join-Path $raiz "backups"
$pg = Get-ChildItem $dest -Filter "bdventas-2*.dump" | Sort-Object LastWriteTime -Descending | Select-Object -First 1
$mg = Get-ChildItem $dest -Filter "bdventas-mongo-*.archive.gz" | Sort-Object LastWriteTime -Descending | Select-Object -First 1

Write-Host "== PostgreSQL: restaurando $($pg.Name) en bdventas_restore =="
docker exec dba-u4-pg psql -U postgres -c "DROP DATABASE IF EXISTS bdventas_restore;"
docker exec dba-u4-pg psql -U postgres -c "CREATE DATABASE bdventas_restore;"
docker cp $pg.FullName dba-u4-pg:/tmp/restore.dump
docker exec dba-u4-pg pg_restore -U postgres -d bdventas_restore /tmp/restore.dump
Write-Host "Filas en ventas (original):"
docker exec dba-u4-pg psql -U postgres -d bdventas -t -A -c "SELECT count(*) FROM ventas;"
Write-Host "Filas en ventas (restaurada):"
docker exec dba-u4-pg psql -U postgres -d bdventas_restore -t -A -c "SELECT count(*) FROM ventas;"

Write-Host "== MongoDB: restaurando $($mg.Name) en bdventas_restore =="
docker exec dba-u4-mongo mongosh bdventas_restore --quiet --eval "db.dropDatabase()"
docker cp $mg.FullName dba-u4-mongo:/tmp/restore.archive.gz
docker exec dba-u4-mongo mongorestore --archive=/tmp/restore.archive.gz --gzip '--nsFrom=bdventas.*' '--nsTo=bdventas_restore.*'
Write-Host "Documentos en ventas (original):"
docker exec dba-u4-mongo mongosh bdventas --quiet --eval "db.ventas.countDocuments()"
Write-Host "Documentos en ventas (restaurada):"
docker exec dba-u4-mongo mongosh bdventas_restore --quiet --eval "db.ventas.countDocuments()"