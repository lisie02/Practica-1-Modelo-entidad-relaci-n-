"""Ejercicio 3.4: construye el almacen PublicMunicipalWorks_DWH, lo puebla con su generador
sintetico (semilla 42) y ejecuta las tres consultas analiticas de almacen/consultas/.
Lo usa el servicio "almacen-runner" del perfil "almacen" de compose.yaml."""
import os, pathlib, subprocess, sys, time
import psycopg2

BASE = pathlib.Path(__file__).parent
DSN = os.environ["DATABASE_URL"]

for intento in range(60):
    try:
        psycopg2.connect(DSN).close(); break
    except psycopg2.OperationalError:
        time.sleep(1)

conn = psycopg2.connect(DSN); conn.autocommit = True
cur = conn.cursor()
cur.execute("SELECT version()"); print("==", cur.fetchone()[0])
for f in ["01_operacional.sql", "02_warehouse.sql", "03_triggers.sql"]:
    print("== DDL", f)
    cur.execute((BASE / "dwh" / f).read_text(encoding="utf-8"))

print("== Generador sintetico (semilla 42)", flush=True)
subprocess.run([sys.executable, str(BASE / "dwh" / "generate_synthetic_data.py")], check=True,
               stdout=subprocess.DEVNULL)

def imprimir(sql):
    cur.execute(sql)
    cols = [d[0] for d in cur.description]
    filas = [[("" if v is None else str(v)) for v in r] for r in cur.fetchall()]
    anchos = [max([len(c)] + [len(r[i]) for r in filas]) for i, c in enumerate(cols)]
    print(" | ".join(c.ljust(a) for c, a in zip(cols, anchos)))
    print("-+-".join("-" * a for a in anchos))
    for r in filas:
        print(" | ".join(v.ljust(a) for v, a in zip(r, anchos)))
    print(f"({len(filas)} filas)\n")

print("\n== Cifras del almacen para comparar con el articulo / README del proyecto")
imprimir("""SELECT (SELECT COUNT(*) FROM public.obra)                                   AS obras,
                  (SELECT COUNT(DISTINCT comunidad) FROM warehouse.dim_region WHERE es_actual) AS comunidades,
                  (SELECT COUNT(*) FROM warehouse.fact_obra_mensual)                  AS filas_obra_mes,
                  (SELECT COUNT(*) FROM public.propuestas_obras)                      AS propuestas,
                  (SELECT COUNT(*) FROM public.votos_propuestas)                      AS votos""")
imprimir("""SELECT COUNT(*) FILTER (WHERE c1_desviacion_costo) AS c1,
                  COUNT(*) FILTER (WHERE c2_retraso)          AS c2,
                  COUNT(*) FILTER (WHERE c3_inconsistencia)   AS c3,
                  COUNT(*)                                     AS filas
           FROM warehouse.v_anomalias_deteccion""")

for f in sorted((BASE / "consultas").glob("a*.sql")):
    texto = f.read_text(encoding="utf-8")
    print("=" * 70); print(f.name)
    print("\n".join(l[3:] for l in texto.splitlines() if l.startswith("-- ")))
    print("-" * 70)
    imprimir(texto)
print("== almacen: terminado")
