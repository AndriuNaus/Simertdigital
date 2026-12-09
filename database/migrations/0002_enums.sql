-- TS-03 · 0002 — Tipos ENUM, espejo de los enum de docs/openapi.yaml
CREATE TYPE rol_usuario         AS ENUM ('CONDUCTOR', 'CONTROLADOR', 'ADMIN', 'SERVICIO');
CREATE TYPE nfc_estado          AS ENUM ('ACTIVO', 'REVOCADO');
CREATE TYPE movimiento_tipo     AS ENUM ('CREDITO', 'DEBITO');
CREATE TYPE movimiento_concepto AS ENUM ('RECARGA', 'PARQUEO', 'REEMBOLSO', 'AJUSTE', 'REVERSO');
CREATE TYPE orden_estado        AS ENUM ('PENDIENTE', 'PAGADA', 'EXPIRADA', 'ANULADA');
CREATE TYPE banco_enum          AS ENUM ('BANCO_DE_LOJA', 'PICHINCHA', 'GUAYAQUIL');
CREATE TYPE comprobante_estado  AS ENUM ('PENDIENTE', 'APLICADO', 'RECHAZADO', 'DUPLICADO');
CREATE TYPE sesion_estado       AS ENUM ('ACTIVA', 'FINALIZADA', 'EXPIRADA');
CREATE TYPE infraccion_estado   AS ENUM ('REGISTRADA', 'PAGADA', 'ANULADA');
-- metodo_consulta y estado_fiscal se crean en 0009 junto con `verificaciones`.
