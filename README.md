# Trabajo Unidad IV: Desempeño, optimización y monitoreo de BD

PostgreSQL 16 y MongoDB 7 en Docker.

## Levantar el entorno
docker compose up -d

## Crear datos
docker exec -i dba-u4-pg psql -U postgres < sql/01-crear-bdventas.sql
docker exec -i dba-u4-pg psql -U postgres -d bdventas < sql/02-tabla-y-datos.sql

## Conexión
- PostgreSQL: localhost:5433, usuario postgres, base bdventas
- MongoDB: localhost:27018, base bdventas

## Integrantes
- Maximiliano Uribe Quintero 4-3
- .....