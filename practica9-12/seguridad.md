# Revisión de datos sensibles del repositorio

Revisé las 111 confirmaciones de **todas** las ramas (no solo los archivos actuales) buscando
contraseñas, tokens, cadenas de conexión con credenciales, llaves privadas, respaldos de la base y
datos personales. Comandos usados:

```bash
git log --all --diff-filter=A --name-only --format= | sort -u | grep -iE "\.env$|dump|backup|\.pem$|\.key$|id_rsa|secret"
git grep -nIiE "password\s*[:=]|PGPASSWORD=|postgres(ql)?://[^ ]*:[^ ]*@|ghp_|AKIA|BEGIN .*PRIVATE" $(git rev-list --all)
git log --all --format='%ae' | sort | uniq -c
```

## Hallazgos

| # | Hallazgo | Dónde | Riesgo | Acción |
|---|---|---|---|---|
| 1 | Contraseña de PostgreSQL escrita en claro: `POSTGRES_PASSWORD: 262607` | `compose.yml` (versiones antiguas) y `entorno/compose.yml`, en el historial de varias ramas. **El repositorio es público.** | Medio. Es el contenedor local `practica1`, y su puerto 5432 estaba publicado en todas las interfaces del equipo. Si esa contraseña se usa en otro servicio, el riesgo es alto. | **Corregido en el código:** `entorno/compose.yml` lee `PRACTICA1_PASSWORD` del `.env` y publica el puerto solo en `127.0.0.1`. **Hay que rotarla** (pasos abajo). |
| 2 | Correos personales en los metadatos de las confirmaciones (autor) | Historial de git, visible en GitHub | Bajo: es información que GitHub muestra en todo repositorio público. | Opcional: activar *Keep my email addresses private* en GitHub y usar el correo `noreply` en las confirmaciones nuevas. |
| 3 | Nombres y boletas de estudiantes | `docs/README-practica1.md` (antes `README.md`) | Bajo: los pide la entrega académica. | Decisión personal; si se prefiere, dejar solo el nombre. |
| 4 | Respaldo de la base `ecodata_backup.dump` | No se encontró en el historial; está en `.gitignore` | — | Ninguna. |
| 5 | `.env` real | Nunca se confirmó; está en `.gitignore`. Solo existe `.env.example`, sin valores reales | — | Ninguna. |
| 6 | `SESSION_SECRET`, `DB_PASSWORD` de la web | `server.js` los lee de variables de entorno; los ejemplos solo traen marcadores | — | Ninguna. |
| 7 | Contraseñas de `usuario_ecodata` | La web guarda `password_hash` con scrypt y sal; los datos de prueba usan un texto que no es un hash válido | — | Ninguna. La vista de seguridad (2.2) oculta el hash al rol de consulta. |
| 8 | Contraseñas de `ecodata_web`, `usr_ecodata_*` | Se asignan con `\password` en `psql`, nunca en archivos | — | Ninguna. |
| 9 | Credenciales del contenedor de las Prácticas 9-12 y de la CI | `compose.yaml` usa `${POSTGRES_PASSWORD:-solo_desarrollo_local}`; `ci.yml` usa `solo_ci` | Ninguno: son bases desechables que solo existen dentro de la red de Docker o del flujo de CI, sin puertos publicados. | Documentado en ambos archivos. |

## Pasos para rotar la contraseña del hallazgo 1

Cambiar el archivo no basta: la contraseña sigue en el historial público, y el volumen de Docker
conserva la contraseña con la que se creó. Lo que la vuelve inútil es **cambiarla**.

```powershell
# 1. Crear .env (no se versiona) con una contraseña nueva
Copy-Item .env.example .env
# Editar .env y poner PRACTICA1_PASSWORD=<una contraseña nueva y larga>

# 2. Cambiarla dentro del contenedor practica1 (el volumen ya existe)
docker start practica1
docker exec -it practica1 psql -U lis -d escuela -c "\password lis"

# 3. Comprobar que el contenedor arranca leyendo el .env
docker compose -f entorno/compose.yml --env-file .env up -d
```

Si `262607` se usó en cualquier otra cuenta, también hay que cambiarla ahí.

## ¿Limpiar el historial?

Se puede eliminar el texto de **todas** las confirmaciones con `git filter-repo`:

```bash
pip install git-filter-repo
git clone --mirror https://github.com/lisie02/Practica-1-Modelo-entidad-relaci-n-.git repo-limpio.git
cd repo-limpio.git
echo "262607==>***REMOVED***" > ../reemplazos.txt
git filter-repo --replace-text ../reemplazos.txt
git push --force --mirror
```

**No lo hice antes de la entrega.** Reescribe todas las confirmaciones de todas las ramas,
incluidas las de mis compañeras en prácticas anteriores. Cambiaría los identificadores y las fechas de
confirmación que el profesor usa para calificar, y quien tenga una copia clonada tendría que volver a
clonar. Como la contraseña ya fue pública, quien la haya copiado la conserva aunque se limpie el
historial. Por eso la medida efectiva es **rotarla**. La limpieza queda como paso opcional
después de la calificación, avisando antes a las compañeras.
