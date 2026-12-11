-- Migracion 023 (Practica 9-12, ejercicio 4.3). Procedimientos almacenados de EcoData.

BEGIN;

-- =====================================================================
-- 1. registrar_producto: da de alta un producto completo en TRES tablas
--    (producto, producto_material y su subtipo de la jerarquia ISA).
--    Valida todo antes de escribir; si algo falla, RAISE EXCEPTION y PostgreSQL
--    deshace TODO lo que la llamada hubiera escrito (la base queda como estaba).
--    SECURITY DEFINER: corre con los permisos de su dueno, para que el rol de la
--    aplicacion pueda dar de alta productos sin escribir directo en las tablas (4.4).
-- =====================================================================
CREATE PROCEDURE public.registrar_producto(
    p_nombre     TEXT,
    p_categoria  TEXT,
    p_tipo       TEXT,             -- 'reutilizable' o 'desechable'
    p_materiales TEXT[],
    p_marca      TEXT DEFAULT NULL
)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE
    v_id_categoria INT;
    v_id_producto  INT;
    v_faltantes    TEXT;
BEGIN
    -- Validaciones (ninguna escribe nada)
    IF p_nombre IS NULL OR btrim(p_nombre) = '' THEN
        RAISE EXCEPTION 'El nombre del producto es obligatorio.';
    END IF;

    SELECT id_categoria INTO v_id_categoria FROM categoria WHERE nombre = p_categoria;
    IF v_id_categoria IS NULL THEN
        RAISE EXCEPTION 'La categoría "%" no existe. Categorías válidas: %.', p_categoria,
            (SELECT string_agg(nombre, ', ' ORDER BY nombre) FROM categoria);
    END IF;

    IF p_tipo IS NULL OR p_tipo NOT IN ('reutilizable', 'desechable') THEN
        RAISE EXCEPTION 'El tipo debe ser "reutilizable" o "desechable", no "%".', p_tipo;
    END IF;

    IF (p_categoria = 'Productos reutilizables' AND p_tipo = 'desechable')
       OR (p_categoria = 'Productos desechables' AND p_tipo = 'reutilizable') THEN
        RAISE EXCEPTION 'Un producto de la categoría "%" no puede ser de tipo %.', p_categoria, p_tipo;
    END IF;

    IF p_materiales IS NULL OR cardinality(p_materiales) = 0 THEN
        RAISE EXCEPTION 'El producto debe tener al menos un material.';
    END IF;

    SELECT string_agg(x, ', ') INTO v_faltantes
    FROM unnest(p_materiales) AS x
    WHERE NOT EXISTS (SELECT 1 FROM material m WHERE m.nombre = x);
    IF v_faltantes IS NOT NULL THEN
        RAISE EXCEPTION 'Material(es) no registrados en el catálogo: %.', v_faltantes
            USING HINT = 'Primero registre el material en la tabla material.';
    END IF;

    IF EXISTS (SELECT 1 FROM producto WHERE nombre = p_nombre AND id_categoria = v_id_categoria) THEN
        RAISE EXCEPTION 'Ya existe el producto "%" en la categoría "%".', p_nombre, p_categoria;
    END IF;

    -- Escritura en tres tablas
    INSERT INTO producto (nombre, marca, id_categoria)
    VALUES (btrim(p_nombre), p_marca, v_id_categoria)
    RETURNING id_producto INTO v_id_producto;

    INSERT INTO producto_material (id_producto, id_material)
    SELECT DISTINCT v_id_producto, m.id_material
    FROM material m
    WHERE m.nombre = ANY (p_materiales);

    IF p_tipo = 'reutilizable' THEN
        INSERT INTO producto_reutilizable (id_producto) VALUES (v_id_producto);
    ELSE
        INSERT INTO producto_desechable (id_producto) VALUES (v_id_producto);
    END IF;

    RAISE NOTICE 'Producto % registrado: "%" (%), % material(es).',
        v_id_producto, p_nombre, p_tipo, cardinality(p_materiales);
END;
$$;

-- =====================================================================
-- 2. cerrar_periodo_solicitudes: la operacion del ejercicio 2.4 como procedimiento.
--    Toca solicitud_acceso y solicitud_acceso_historico. Devuelve cuantas archivo.
-- =====================================================================
CREATE PROCEDURE public.cerrar_periodo_solicitudes(
    p_corte      TIMESTAMPTZ,
    INOUT p_archivadas INT DEFAULT NULL
)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE
    v_total_antes   BIGINT;
    v_total_despues BIGINT;
BEGIN
    IF p_corte IS NULL OR p_corte > now() THEN
        RAISE EXCEPTION 'La fecha de corte (%) no puede ser nula ni futura.', p_corte;
    END IF;

    SELECT (SELECT COUNT(*) FROM solicitud_acceso) + (SELECT COUNT(*) FROM solicitud_acceso_historico)
    INTO v_total_antes;

    UPDATE solicitud_acceso
    SET estado = 'rechazada', fecha_revision = p_corte,
        observaciones = 'Vencida: sin revision antes del cierre del periodo'
    WHERE estado = 'pendiente' AND fecha_solicitud < p_corte;

    INSERT INTO solicitud_acceso_historico
          (id_solicitud, nombre, correo, motivo, estado, fecha_solicitud,
           revisado_por, fecha_revision, observaciones)
    SELECT id_solicitud, nombre, correo, motivo, estado, fecha_solicitud,
           revisado_por, fecha_revision, observaciones
    FROM solicitud_acceso
    WHERE estado IN ('aprobada', 'rechazada') AND fecha_solicitud < p_corte;
    GET DIAGNOSTICS p_archivadas = ROW_COUNT;

    DELETE FROM solicitud_acceso
    WHERE id_solicitud IN (SELECT id_solicitud FROM solicitud_acceso_historico);

    SELECT (SELECT COUNT(*) FROM solicitud_acceso) + (SELECT COUNT(*) FROM solicitud_acceso_historico)
    INTO v_total_despues;
    IF v_total_antes <> v_total_despues THEN
        RAISE EXCEPTION 'Se perdieron renglones: % antes, % después.', v_total_antes, v_total_despues;
    END IF;
END;
$$;

-- Por omision PostgreSQL deja ejecutar funciones y procedimientos a PUBLIC (todos).
-- Se quita y se otorga solo a quien corresponde (migracion 024).
REVOKE EXECUTE ON PROCEDURE public.registrar_producto(TEXT, TEXT, TEXT, TEXT[], TEXT) FROM PUBLIC;
REVOKE EXECUTE ON PROCEDURE public.cerrar_periodo_solicitudes(TIMESTAMPTZ, INT) FROM PUBLIC;

COMMIT;
