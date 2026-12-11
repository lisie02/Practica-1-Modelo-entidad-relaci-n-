-- Migracion 017 (Practica 9-12, ejercicio 2.2). Tres vistas con propositos distintos.

BEGIN;

-- 1. VISTA DE REPORTE: oculta una reunion de seis tablas.
--    Responde "que impacto tiene cada producto, de que material es y quien lo reporta".
CREATE VIEW public.vista_reporte_impacto AS
SELECT p.id_producto,
       p.nombre           AS producto,
       c.nombre           AS categoria,
       m.nombre           AS material,
       m.reciclable       AS material_reciclable,
       f.nombre           AS fuente,
       i.consumo_energia,
       i.emisiones_co2,
       i.nivel_impacto
FROM public.producto p
JOIN public.categoria c           ON c.id_categoria = p.id_categoria
JOIN public.producto_material pm  ON pm.id_producto = p.id_producto
JOIN public.material m            ON m.id_material  = pm.id_material
JOIN public.impacto_ambiental i   ON i.id_producto  = p.id_producto
JOIN public.fuente f              ON f.id_fuente    = i.id_fuente;

-- 2. VISTA DE SEGURIDAD: usuarios sin correo ni password_hash.
CREATE VIEW public.vista_usuarios_publica AS
SELECT id_usuario, nombre, rol, activo, fecha_registro
FROM public.usuario_ecodata;

-- El rol de consulta de la Practica 4 recibia SELECT sobre toda tabla nueva por los
-- permisos predeterminados de la migracion 006. Se le retira el acceso directo a las
-- tablas con datos sensibles y solo se le deja la vista.
REVOKE ALL ON public.usuario_ecodata,
              public.usuario_sesion_ecodata,
              public.solicitud_acceso
       FROM rol_ecodata_consulta;
GRANT SELECT ON public.vista_usuarios_publica TO rol_ecodata_consulta;

-- 3. VISTA QUE INTENTA ADMITIR UPDATE: una sola tabla, sin agregados ni DISTINCT.
--    WITH CHECK OPTION impide insertar o modificar renglones que la vista no mostraria.
CREATE VIEW public.vista_materiales_reciclables AS
SELECT id_material, nombre, tipo, reciclable
FROM public.material
WHERE reciclable = TRUE
WITH CHECK OPTION;

COMMIT;
