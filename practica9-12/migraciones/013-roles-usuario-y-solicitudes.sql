-- Migracion 013. Reconstruida en la Practica 9-12.
-- La columna usuario_ecodata.rol y la tabla solicitud_acceso existian en la
-- base de trabajo (las usa server.js), pero no estaban en ningun script
-- versionado. Se reconstruyen a partir de las sentencias de server.js para
-- que la base se pueda crear desde cero.

BEGIN;

ALTER TABLE public.usuario_ecodata
    ADD COLUMN IF NOT EXISTS rol VARCHAR(20) NOT NULL DEFAULT 'capturista';

ALTER TABLE public.usuario_ecodata
    ADD CONSTRAINT chk_usuario_rol CHECK (rol IN ('admin', 'capturista'));

CREATE TABLE IF NOT EXISTS public.solicitud_acceso (
    id_solicitud BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    nombre VARCHAR(120) NOT NULL,
    correo VARCHAR(254) NOT NULL,
    motivo TEXT,
    password_hash TEXT NOT NULL,
    estado VARCHAR(10) NOT NULL DEFAULT 'pendiente',
    fecha_solicitud TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    revisado_por BIGINT REFERENCES public.usuario_ecodata(id_usuario) ON DELETE SET NULL,
    fecha_revision TIMESTAMPTZ,
    observaciones VARCHAR(1000),
    CONSTRAINT chk_solicitud_estado CHECK (estado IN ('pendiente', 'aprobada', 'rechazada')),
    CONSTRAINT chk_solicitud_nombre_no_vacio CHECK (BTRIM(nombre) <> ''),
    CONSTRAINT chk_solicitud_correo_no_vacio CHECK (BTRIM(correo) <> '')
);

-- server.js responde "Ya existe una solicitud pendiente para este correo"
-- ante el error 23505: solo puede haber una solicitud pendiente por correo.
CREATE UNIQUE INDEX IF NOT EXISTS uq_solicitud_pendiente_correo
    ON public.solicitud_acceso (LOWER(correo))
    WHERE estado = 'pendiente';

COMMIT;
