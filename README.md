# Trabajo Unidad IV: Desempeño, optimización y monitoreo de bases de datos

Gestión de Seguridad y Fundamentos de Bases de Datos. PostgreSQL 16.15 y MongoDB 7.0.43 en Docker, sobre un escenario de ventas con 50,000 registros por motor.

## Integrantes

- Maximiliano Uribe Quintero 4-3
- Morales Osuna Alejandro Guadalupe 4-3

## Contenido del trabajo

| Sección | Tema | Documento | Evidencias |
|---|---|---|---|
| 4.1 | Diagnóstico inicial | `docs/4.1-diagnostico.md` | `evidencias/4.1-diagnostico/` |
| 4.2 | Optimización de consultas | `docs/4.2-optimizacion.md` | `evidencias/4.2-optimizacion/` |
| 4.3 | Índices | `docs/4.3-indices.md` | `evidencias/4.3-indices/` |
| 4.4 | Optimización NoSQL | `docs/4.4-nosql.md` | `evidencias/4.4-nosql/` |
| 4.5 | Transacciones y concurrencia | `docs/4.5-concurrencia.md` | `evidencias/4.5-concurrencia/` |
| 4.6 | Monitoreo | `docs/4.6-monitoreo.md` | `evidencias/4.6-monitoreo/` |
| 4.7 | Automatización | `docs/4.7-automatizacion.md` | `evidencias/4.7-automatizacion/` |
| Integrador | Informe final | `docs/informe-final.md` | todas las anteriores |

Cada documento de `docs/` contiene el registro de la práctica: comandos, resultados antes y después, interpretación y conclusión. El punto de partida para revisar el trabajo es `docs/informe-final.md`.

## Estructura del repositorio

```
Trabajo-unidad-IV-desempeno-bd/
├── README.md
├── docker-compose.yml          contenedores dba-u4-pg y dba-u4-mongo
├── .gitignore
├── docs/                       un informe por sección y el informe final
│   ├── 4.1-diagnostico.md
│   ├── 4.2-optimizacion.md
│   ├── 4.3-indices.md
│   ├── 4.4-nosql.md
│   ├── 4.5-concurrencia.md
│   ├── 4.6-monitoreo.md
│   ├── 4.7-automatizacion.md
│   └── informe-final.md
├── sql/                        scripts de PostgreSQL, numerados por orden de ejecución
│   ├── 01-crear-bdventas.sql
│   ├── 02-tabla-y-datos.sql
│   ├── 03-diagnostico-4.1.sql
│   ├── 04-optimizacion-4.2.sql
│   ├── 05-indices-4.3.sql
│   └── 06-monitoreo-4.6.sql
├── mongo/                      scripts de MongoDB, numerados por orden de ejecución
│   ├── 01-diagnostico-4.1.js
│   ├── 02-optimizacion-4.2.js
│   ├── 03-indices-4.3.js
│   ├── 04-nosql-4.4.js
│   ├── 05-inc-atomico.js
│   ├── 06-lectura-escritura.js
│   └── 07-monitoreo-4.6.js
├── scripts/                    respaldo y restauración (PowerShell)
│   ├── respaldo.ps1
│   └── restaurar-prueba.ps1
├── evidencias/                 salidas de comandos (.txt) y capturas (.png) por sección
│   ├── 4.1-diagnostico/
│   ├── 4.2-optimizacion/
│   ├── 4.3-indices/
│   ├── 4.4-nosql/
│   ├── 4.5-concurrencia/
│   ├── 4.6-monitoreo/
│   └── 4.7-automatizacion/
└── backups/                    respaldos locales (excluida de Git)
```

Los scripts de `sql/` y `mongo/` llevan en el nombre la sección a la que pertenecen (por ejemplo `04-optimizacion-4.2.sql`). Las salidas completas de cada script se guardaron como `.txt` en la carpeta de evidencias correspondiente. Las capturas de pantalla se usaron donde no hay una salida de texto equivalente (sesiones interactivas de concurrencia y monitoreo, y verificación de datos iniciales).

## Cómo reproducir el entorno (Windows, CMD)

Requisitos: Docker Desktop y Git.

```cmd
git clone https://github.com/MaxUribQ/Trabajo-unidad-IV-desempeno-bd.git
cd Trabajo-unidad-IV-desempeno-bd
docker compose up -d
docker exec -i dba-u4-pg psql -U postgres < sql\01-crear-bdventas.sql
docker exec -i dba-u4-pg psql -U postgres -d bdventas < sql\02-tabla-y-datos.sql
```

Cargar los mismos datos en MongoDB:

```cmd
mkdir backups
docker exec dba-u4-pg psql -U postgres -d bdventas -c "\copy ventas TO '/tmp/ventas.csv' CSV HEADER"
docker cp dba-u4-pg:/tmp/ventas.csv backups\ventas.csv
docker cp backups\ventas.csv dba-u4-mongo:/tmp/ventas.csv
docker exec dba-u4-mongo mongoimport --db bdventas --collection ventas --type csv --headerline --file /tmp/ventas.csv
```

Verificación:

```cmd
docker exec dba-u4-pg psql -U postgres -d bdventas -t -A -c "SELECT count(*) FROM ventas;"
docker exec dba-u4-mongo mongosh bdventas --quiet --eval "db.ventas.countDocuments()"
```

Conexión:

| Motor | Host y puerto | Base | Usuario |
|---|---|---|---|
| PostgreSQL 16 | `localhost:5433` | `bdventas` | `postgres` (credencial solo de laboratorio) |
| MongoDB 7 | `localhost:27018` | `bdventas` | sin autenticación |

Los puertos 5433 y 27018 evitan chocar con otros contenedores de PostgreSQL y MongoDB del equipo.

## Ejecutar los scripts de cada sección

Los comandos exactos están en cada documento de `docs/`. El patrón general es:

```cmd
docker exec -i dba-u4-pg psql -a -U postgres -d bdventas < sql\<script>.sql
docker exec -i dba-u4-mongo mongosh bdventas --quiet < mongo\<script>.js
```

Respaldo y prueba de restauración:

```cmd
powershell -NoProfile -ExecutionPolicy Bypass -File scripts\respaldo.ps1
powershell -NoProfile -ExecutionPolicy Bypass -File scripts\restaurar-prueba.ps1
```

## algunas notas importantes

- Los datos se generan con `random()`: cada equipo obtiene registros distintos, por lo que los tiempos y planes pueden variar. Dentro de un mismo equipo, PostgreSQL y MongoDB comparten exactamente los mismos registros.
- Las prácticas 4.3 y 4.4 modifican el estado de las bases (crean índices y colecciones de prueba). No se deben ejecutar dos veces sin limpiar antes.
- `mongoimport` agrega documentos, no reemplaza: ejecutar la carga de MongoDB más de una vez duplica los datos.
- Los respaldos de la sección 4.7 se guardan en `backups/` y no se versionan por su tamaño.
- La programación automática del respaldo se diseñó, pero se ejecutó de forma manual. El tablero de monitoreo es una maqueta; no se desplegó Grafana.