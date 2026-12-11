# EcoData — Environmental impact of everyday products (Databases, IPN ESCOM)

[![CI EcoData](https://github.com/lisie02/Practica-1-Modelo-entidad-relaci-n-/actions/workflows/ci.yml/badge.svg?branch=main)](https://github.com/lisie02/Practica-1-Modelo-entidad-relaci-n-/actions/workflows/ci.yml)

**One command builds the whole database from scratch and runs every query and test:**

```bash
docker compose up --abort-on-container-exit --exit-code-from runner
```

It needs only Docker. It asks for nothing, and exits with code `0` when everything passed
(any failing test makes it exit with an error). Clean up afterwards with `docker compose down -v`.

---

## What the command does

1. Starts **PostgreSQL 18** (`db` service) and waits until it is healthy.
2. The `runner` service executes [`practica9-12/scripts/todo.sh`](practica9-12/scripts/todo.sh):
   - **Rebuilds the `ecodata` database** with `DROP DATABASE` / `CREATE DATABASE` and applies the
     numbered migrations [`practica9-12/migraciones/001…024`](practica9-12/migraciones/) in order:
     schema, data, domain rules, roles, views, indexes, triggers and stored procedures.
   - **Runs the 27 queries of Part 3** in order and prints each question with its result.
   - **Checks known results** ([`scripts/verificar.sh`](practica9-12/scripts/verificar.sh)).
   - **Runs the tests of Parts 2 and 4** ([`practica9-12/pruebas/`](practica9-12/pruebas/)) and the
     batch edit of exercise 2.4.
3. Prints `== TODO TERMINO SIN ERRORES` at the end.

No `.env` file is required. If you want your own credentials, copy `.env.example` to `.env`
and fill it in; `.env` is git-ignored.

### Other commands

| Purpose | Command |
|---|---|
| Rebuild only (exercise 2.1) | `docker compose run --rm runner bash scripts/reconstruir.sh` |
| Index performance (exercise 3.3) | `docker compose run --rm runner psql -X -d ecodata -f rendimiento/3.3-rendimiento.sql` |
| Same schema in MariaDB (exercise 2.3) | `docker compose --profile portabilidad up --abort-on-container-exit --exit-code-from mariadb-runner mariadb mariadb-runner` |
| `universidad_avanzada` (exercises 3.2 and 4.1) | `docker compose --profile universidad up --abort-on-container-exit --exit-code-from universidad-runner mariadb universidad-runner` |

## Continuous integration

[`.github/workflows/ci.yml`](.github/workflows/ci.yml) runs on every pull request. It starts a
PostgreSQL 18 service, rebuilds the schema from the versioned migrations, loads the test data, runs
the queries, verifies known results and runs the trigger and procedure tests.

## Practices 9–12 deliverables

| Part | Document |
|---|---|
| 1. Relational calculus | [`practica9-12/calculo.md`](practica9-12/calculo.md) |
| 2. Creating and editing the database | [`practica9-12/base-y-edicion.md`](practica9-12/base-y-edicion.md), [`practica9-12/portabilidad.md`](practica9-12/portabilidad.md) |
| 3. SQL queries | [`practica9-12/consultas.md`](practica9-12/consultas.md), [`practica9-12/cuestionario-21-40.sql`](practica9-12/cuestionario-21-40.sql), [`practica9-12/cuestionario-21-40.md`](practica9-12/cuestionario-21-40.md), [`practica9-12/rendimiento.md`](practica9-12/rendimiento.md), [`practica9-12/almacen.md`](practica9-12/almacen.md) |
| 4. Triggers and stored procedures | [`practica9-12/disparadores.md`](practica9-12/disparadores.md), [`practica9-12/procedimientos.md`](practica9-12/procedimientos.md) |
| Individual work | [`practica9-12/integrantes/suarez-mendoza-lis-rosaura.md`](practica9-12/integrantes/suarez-mendoza-lis-rosaura.md) |
| Security review of the repository | [`practica9-12/seguridad.md`](practica9-12/seguridad.md) |
| Evidence (terminal output, screenshots) | [`practica9-12/evidencias/`](practica9-12/evidencias/) |

The documents are written in Spanish, the language of the course.

## Project

EcoData stores and queries the environmental impact of everyday products: materials, energy use,
CO₂ emissions, waste and recyclability, always linked to the source of each measurement. Only
measurements taken from a verifiable source are stored; catalog products without a measurement
keep `NULL` instead of invented values. Users, sessions and access requests in the migrations are
**fictitious test data** (`@ejemplo.com`).

Earlier practices (entity-relationship model, normalization, roles and permissions) are in
`docs/`, `modelo/`, `practica4/`, `practica5/` and `proyecto-*`. The original Practice 1 README is
kept in [`docs/README-practica1.md`](docs/README-practica1.md).

| | |
|---|---|
| Student (Practices 9–12, individual work) | Suárez Mendoza Lis Rosaura |
| Group | 3BV1 — Ingeniería en Inteligencia Artificial |
| Course | Bases de Datos, Escuela Superior de Cómputo, Instituto Politécnico Nacional |

## Use of generative AI

Practices 9–12 were developed with the help of a generative AI assistant (Claude, by
Anthropic), used as a step-by-step tutor. It drafted SQL scripts, Docker and CI configuration and
first versions of the documentation. I ran every script against my own database. The results reported
in the documents are the ones my database returned, and the screenshots and terminal outputs in
`practica9-12/evidencias/` are my own. I reviewed and edited the text and am responsible for its content.
