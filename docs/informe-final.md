# Informe final: Desempeño, optimización y monitoreo de bases de datos

**Proyecto integrador: DBA de una tienda** | PostgreSQL 16.15 y MongoDB 7.0.43 (Docker) | Fecha: 2026-12-17
**Integrantes:** Maximiliano Uribe Quintero 4-3, Alejandro Guadalupe Morales Osuna 4-3.
**Datos:** tabla/colección `ventas` con 50,000 registros por motor.

## 1. Entorno y datos de prueba (punto 41)

Contenedores nuevos y aislados (`dba-u4-pg` en el puerto 5433 y `dba-u4-mongo` en el 27018), definidos en `docker-compose.yml` para que el entorno sea reproducible. La tabla se creó con el script del instructivo y se cargó con `generate_series`; MongoDB se cargó desde un CSV exportado de PostgreSQL, por lo que ambos motores tienen los mismos registros. Evidencia: `evidencias/4.1-diagnostico/00-versiones.png` y `01-pg-verificacion-datos.png`.

## 2. Línea base y consulta costosa (puntos 42 y 43)

Consulta representativa: búsqueda por cliente (`idcliente = 101`, 24 resultados de 50,000).

| | PostgreSQL | MongoDB |
|---|---|---|
| Plan | Seq Scan | COLLSCAN |
| Registros examinados | 50,000 | 50,000 |
| Tiempo | 13.779 ms | 92 ms |

Segunda consulta costosa: filtro por mes con una función sobre la columna (`EXTRACT`): **47.634 ms** con `SELECT *`. Reescrita como rango y con solo las columnas necesarias: **3.748 ms** (~12.7 veces menos), y la estimación del optimizador pasó de 1 fila a 2,172 (reales: 2,178). La proyección en MongoDB bajó de 138 a 29 ms, aunque parte de la mejora puede deberse a caché en frío. Detalle: `docs/4.1-diagnostico.md` y `docs/4.2-optimizacion.md`.

## 3. Índices y costo de escritura (punto 44)

| Consulta | PostgreSQL (tiempo antes → después) | MongoDB (documentos examinados antes → después) |
|---|---|---|
| Por cliente | 37.667 ms → 0.539 ms | 50,000 → 24 |
| Estado + rango de fecha | 3.579 ms → 0.656 ms | 50,000 → 1,075 |

Costo de escritura al insertar 50,000 registros: PostgreSQL pasó de 147.7 ms a 552.9 ms con 3 índices (~3.7 veces más lento); MongoDB, de 871 ms a 1,279 ms (~1.5 veces). Con un índice en `fecha_venta`, el filtro por rango lo usa y el filtro con `EXTRACT` no.

**Conjunto mínimo:** `idcliente` y `(estado, fecha_venta)`. **No se recomiendan:** índices solos en `estado` o `ciudad` (poca selectividad), en `importe` (no se filtra) ni `fecha_venta` aislado, salvo que existan consultas por fecha sin estado. Detalle: `docs/4.3-indices.md`.

## 4. Agregación y esquema documental en MongoDB (punto 45)

El índice `{estado:1, fecha_venta:-1}` elimina la etapa de ordenamiento y reduce los documentos examinados de 50,000 a 24,905 (exactamente los devueltos). En el pipeline del top 10 de clientes por ventas pagadas, el `$match` usa el índice y el primer lugar es el cliente 181 con 207,847.27.

Entre el modelo referenciado y el desnormalizado, la lectura fue similar (66.4 ms contra 60.4 ms), pero actualizar el nombre de un cliente toca 1 documento contra 24, y el desnormalizado ocupa 49 % más espacio. **Decisión:** mantener el modelo referenciado como fuente de verdad. Detalle: `docs/4.4-nosql.md`.

## 5. Concurrencia (punto 46)

- **Bloqueo en PostgreSQL:** una transacción sin confirmar (pid 82) dejó esperando a otra (pid 91), visible en `pg_stat_activity` con `wait_event_type = Lock`. Al confirmar la primera, la segunda continuó.
- **Deadlock:** al modificar dos filas en orden inverso, PostgreSQL abortó una transacción con `deadlock detected` (`deadlocks = 1`). Se previene accediendo a los recursos en orden consistente.
- **MongoDB:** con dos clientes concurrentes y 5,000 operaciones cada uno, `$inc` atómico dio **10,000** exactos; leer y luego escribir dio **5,409** (46 % de actualizaciones perdidas).

Detalle: `docs/4.5-concurrencia.md`.

## 6. Monitoreo, alertas y tablero (punto 47)

Se obtuvieron métricas en ambos motores (tamaño, conexiones, operaciones, caché, índices usados). PostgreSQL: caché 99.88 %, conexiones al 9 % del máximo. MongoDB: caché WiredTiger al 2.3 %. Se diseñó un tablero de 9 indicadores con unidades y 3 alertas (conexiones, consulta larga o bloqueo, disco o respaldo). En el incidente simulado, una consulta de larga duración (pid 270) se detectó en `pg_stat_activity` y se canceló con `pg_cancel_backend`. Detalle: `docs/4.6-monitoreo.md`.

## 7. Respaldo y restauración (punto 48)

Scripts de respaldo para ambos motores, con registro y alerta por fallo. Respaldo exitoso: PostgreSQL 0.7 s (651,405 bytes) y MongoDB 1.0 s (2,287,535 bytes), con código de salida 0. La restauración de prueba se verificó con 50,000 registros en ambos motores. La alerta se comprobó en un fallo real (contenedores apagados), con código de salida 1. Detalle: `docs/4.7-automatizacion.md`.

## 8. Conclusiones (punto 49)

1. **El mayor beneficio vino del diseño de acceso, no del hardware.** Los recursos estaban holgados; el costo estaba en leer 50,000 registros para devolver pocos. Los índices y la reescritura de filtros redujeron el trabajo de forma drástica.
2. **Los índices tienen costo.** Insertar fue 3.7 veces más lento en PostgreSQL con 3 índices, además de ocupar espacio; por eso se propone un conjunto mínimo.
3. **Se mide con evidencia.** Las métricas más confiables fueron las de trabajo (registros examinados), porque los milisegundos varían con la caché en frío y con la herramienta de medición. Los tiempos de PostgreSQL y MongoDB no son comparables 1 a 1.
4. **La concurrencia se resuelve distinto.** PostgreSQL bloquea y espera; MongoDB depende de que la operación sea atómica.
5. **Un respaldo solo cuenta si se restaura.** La prueba de restauración y la alerta convierten el respaldo en un procedimiento verificable.

## Limitaciones

Volumen pequeño (50,000 registros), un solo equipo y carga sintética. Los datos aleatorios difieren entre equipos. La programación automática del respaldo se diseñó, pero no se activó. El tablero es una maqueta; no se desplegó Grafana. En la práctica 4.5 no se capturó la consulta del saldo final de PostgreSQL, por lo que se reporta el valor esperado.

## Índice de evidencias

Pues creo que esta en `README.md` y las carpetas `evidencias/4.1-diagnostico` a `evidencias/4.7-automatizacion`.