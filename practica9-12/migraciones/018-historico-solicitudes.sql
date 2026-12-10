-- Migracion 018 (Practica 9-12, ejercicio 2.4). Tabla historica de solicitudes de acceso.
-- No guarda password_hash: una solicitud archivada ya no necesita el hash de la contrasena.

BEGIN;

CREATE TABLE public.solicitud_acceso_historico (
    id_solicitud    BIGINT PRIMARY KEY,          -- el mismo id: impide archivar dos veces
    nombre          VARCHAR(120) NOT NULL,
    correo          VARCHAR(254) NOT NULL,
    motivo          TEXT,
    estado          VARCHAR(10)  NOT NULL CHECK (estado IN ('aprobada', 'rechazada')),
    fecha_solicitud TIMESTAMPTZ  NOT NULL,
    revisado_por    BIGINT REFERENCES public.usuario_ecodata(id_usuario) ON DELETE SET NULL,
    fecha_revision  TIMESTAMPTZ,
    observaciones   VARCHAR(1000),
    fecha_archivo   TIMESTAMPTZ  NOT NULL DEFAULT CURRENT_TIMESTAMP
);

REVOKE ALL ON public.solicitud_acceso_historico FROM rol_ecodata_consulta;

COMMIT;
