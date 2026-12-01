# Especificación de Requisitos del Sistema (GA-2.1) — SIMERT Digital con NFC

## 1. Requisitos Funcionales
- **RF-01 (Obligatorio):** Vincular por única vez una etiqueta adhesiva NFC al vehículo registrado escaneándola desde la app móvil (`UNIQUE(vehiculo_id, nfc_uid)`).
- **RF-02 (Obligatorio):** Iniciar y gestionar sesión de parqueo desde la app del conductor (sin volver a escanear NFC), validando geocerca GPS autorizada en PostGIS y saldo virtual suficiente.
- **RF-03 (Obligatorio):** Solicitar recargas de saldo virtual por transferencia bancaria y acreditar automáticamente el monto cuando el validador con IA concilie la notificación oficial del banco en el correo de recaudación.
- **RF-04 (Obligatorio):** Permitir al controlador municipal verificar en tiempo real el estado de estacionamiento (`ACTIVO`, `EN_GRACIA`, `VENCIDO`, `SIN_SESION`) acercando su teléfono al sticker NFC del parabrisas (con respaldo manual por placa).
- **RF-05 (Obligatorio):** Impedir sesiones simultáneas por vehículo y evitar débitos duplicados o acreditaciones repetidas mediante transacciones ACID e `Idempotency-Key`.
- **RF-06 (Deseable):** Mostrar nivel de ocupación estimado (`BAJO`, `MEDIO`, `ALTO`) por tramo y franja horaria generado por Minería de Datos.

## 2. Requisitos No Funcionales
- **RNF-01 (Rapidez):** Validación de geocerca GPS (Conductor) y lectura NFC (Controlador) en `< 3 segundos` en el 95% de intentos bajo red móvil 4G.
- **RNF-02 (Seguridad e Integridad):** Aceptar únicamente correos de remitentes bancarios oficiales verificados y garantizar unicidad de `numero_comprobante` en PostgreSQL (`0%` doble acreditación).
- **RNF-03 (Portabilidad y Restricciones):** App móvil en Flutter para Android 10+ con NFC habilitado; recargas conciliadas por correo sin convenios bancarios directos ni soporte iOS en este incremento.
- **RNF-04 (Cumplimiento Normativo):** Aplicar exactamente Ordenanza 050-2022 de Loja: Zona A `$0.50/h` (máx. 2h), Zona B `$0.25/h` (máx. 3h) y `15 minutos` de gracia.
