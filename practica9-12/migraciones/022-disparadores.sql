-- Migracion 022 (Practica 9-12, ejercicio 4.2). Tres disparadores de EcoData.
-- La justificacion de cada uno (por que no basta CHECK, UNIQUE o una llave foranea)
-- esta en disparadores.md.

BEGIN;

-- =====================================================================
-- 1. BEFORE: no se registran mediciones de un producto desactivado.
--    Regla: un producto con borrado logico (producto.activo = FALSE, migracion 009)
--    ya no forma parte del catalogo, asi que no debe recibir mediciones nuevas.
--    Un CHECK no puede leer otra tabla, y la llave foranea solo exige que el producto exista.
-- =====================================================================
CREATE FUNCTION public.rechazar_medicion_producto_inactivo()
RETURNS trigger
LANGUAGE plpgsql
AS $$
DECLARE
    v_nombre text;
    v_activo boolean;
BEGIN
    SELECT nombre, activo INTO v_nombre, v_activo
    FROM public.producto
    WHERE id_producto = NEW.id_producto;

    IF v_activo IS FALSE THEN
        RAISE EXCEPTION 'No se puede registrar una medición para "%": el producto está desactivado.', v_nombre
            USING ERRCODE = 'integrity_constraint_violation',
                  HINT = 'Reactive el producto (activo = TRUE) o registre la medición en otro producto.';
    END IF;
    RETURN NEW;
END;
$$;

CREATE TRIGGER trg_impacto_producto_activo
BEFORE INSERT OR UPDATE OF id_producto ON public.impacto_ambiental
FOR EACH ROW
EXECUTE FUNCTION public.rechazar_medicion_producto_inactivo();

-- =====================================================================
-- 2. AFTER de auditoria: quien cambio que medicion y cuando.
-- =====================================================================
CREATE TABLE public.auditoria_impacto (
    id_auditoria      BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    operacion         VARCHAR(6)  NOT NULL CHECK (operacion IN ('INSERT', 'UPDATE', 'DELETE')),
    id_impacto        INT         NOT NULL,
    datos_anteriores  JSONB,
    datos_nuevos      JSONB,
    usuario_bd        TEXT        NOT NULL,   -- rol de PostgreSQL que hizo el cambio
    usuario_app       TEXT,                   -- usuario de la web, si la aplicacion lo informa
    cuando            TIMESTAMPTZ NOT NULL DEFAULT clock_timestamp()
);

-- La funcion de auditoria se ejecuta con los permisos de QUIEN modifica (no es SECURITY DEFINER)
-- para registrar su rol real con current_user. Por eso el rol de aplicacion, que inserta
-- mediciones, necesita INSERT en la auditoria; pero no puede leerla, cambiarla ni borrarla.
REVOKE ALL ON public.auditoria_impacto FROM rol_ecodata_app, rol_ecodata_consulta;
GRANT INSERT ON public.auditoria_impacto TO rol_ecodata_app;

CREATE FUNCTION public.auditar_impacto()
RETURNS trigger
LANGUAGE plpgsql
AS $$
BEGIN
    INSERT INTO public.auditoria_impacto
           (operacion, id_impacto, datos_anteriores, datos_nuevos, usuario_bd, usuario_app)
    VALUES (TG_OP,
            CASE WHEN TG_OP = 'DELETE' THEN OLD.id_impacto ELSE NEW.id_impacto END,
            CASE WHEN TG_OP IN ('UPDATE', 'DELETE') THEN to_jsonb(OLD) END,
            CASE WHEN TG_OP IN ('INSERT', 'UPDATE') THEN to_jsonb(NEW) END,
            current_user,
            current_setting('ecodata.usuario_app', true));
    RETURN NULL;   -- en un AFTER el valor devuelto se ignora
END;
$$;

CREATE TRIGGER trg_auditoria_impacto
AFTER INSERT OR UPDATE OR DELETE ON public.impacto_ambiental
FOR EACH ROW
EXECUTE FUNCTION public.auditar_impacto();

-- =====================================================================
-- 3. Dato derivado: producto.consultas_totales = renglones de bitacora_consulta del producto.
--    La web muestra "los productos mas consultados" en cada pagina; contar 120 000
--    renglones en cada visita es caro, asi que el total se guarda y se mantiene al dia.
--    Disparadores POR SENTENCIA con tablas de transicion: una carga de 100 000 renglones
--    hace una sola actualizacion por producto, no 100 000.
-- =====================================================================
ALTER TABLE public.producto
    ADD COLUMN consultas_totales INT NOT NULL DEFAULT 0
    CONSTRAINT chk_consultas_totales_no_negativo CHECK (consultas_totales >= 0);

-- Punto de partida coherente con los 120 000 renglones ya cargados (migracion 020).
UPDATE public.producto p
SET consultas_totales = (SELECT COUNT(*) FROM public.bitacora_consulta b
                         WHERE b.id_producto = p.id_producto);

CREATE FUNCTION public.mantener_consultas_totales()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
BEGIN
    IF TG_OP IN ('INSERT', 'UPDATE') THEN
        UPDATE public.producto p
        SET consultas_totales = p.consultas_totales + n.cuantas
        FROM (SELECT id_producto, COUNT(*) AS cuantas FROM nuevas GROUP BY id_producto) n
        WHERE p.id_producto = n.id_producto;
    END IF;
    IF TG_OP IN ('DELETE', 'UPDATE') THEN
        UPDATE public.producto p
        SET consultas_totales = p.consultas_totales - v.cuantas
        FROM (SELECT id_producto, COUNT(*) AS cuantas FROM viejas GROUP BY id_producto) v
        WHERE p.id_producto = v.id_producto;
    END IF;
    RETURN NULL;
END;
$$;
REVOKE EXECUTE ON FUNCTION public.mantener_consultas_totales() FROM PUBLIC;

CREATE TRIGGER trg_consultas_totales_ins
AFTER INSERT ON public.bitacora_consulta
REFERENCING NEW TABLE AS nuevas
FOR EACH STATEMENT
EXECUTE FUNCTION public.mantener_consultas_totales();

CREATE TRIGGER trg_consultas_totales_del
AFTER DELETE ON public.bitacora_consulta
REFERENCING OLD TABLE AS viejas
FOR EACH STATEMENT
EXECUTE FUNCTION public.mantener_consultas_totales();

CREATE TRIGGER trg_consultas_totales_upd
AFTER UPDATE ON public.bitacora_consulta
REFERENCING OLD TABLE AS viejas NEW TABLE AS nuevas
FOR EACH STATEMENT
EXECUTE FUNCTION public.mantener_consultas_totales();

COMMIT;
