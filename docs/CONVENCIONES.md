# Convenciones del Proyecto — SIMERT Digital con NFC

> Reglas obligatorias para los tres integrantes y para cualquier agente de IA.
> Si una convención choca con `docs/openapi.yaml`, gana el contrato y se corrige
> la convención en este documento.

## 1. Idioma y nombres

| Contexto | Convención | Ejemplo |
| :--- | :--- | :--- |
| Tablas y columnas SQL | `snake_case` español, plural | `sesiones_parqueo`, `saldo_centavos` |
| Campos JSON | `snake_case` español, igual al de la base | `estado_fiscal`, `vence_en` |
| Rutas HTTP | sustantivos en plural, sin verbos | `POST /parqueos`, `GET /zonas` |
| Clases y widgets Dart | `PascalCase` español | `PantallaConductor`, `InsigniaEstado` |
| Variables y funciones Dart | `camelCase` español | `saldoCentavos`, `construirTema` |
| Archivos Dart | `snake_case` español | `pantalla_conductor.dart` |
| Módulos Python | `snake_case` inglés técnico o español | `wallet_service.py` |
| Enumeraciones | MAYÚSCULAS con guion bajo | `EN_GRACIA`, `SIN_SESION` |

Reglas:
- No se mezclan idiomas dentro de un mismo identificador (`getSaldo`, `saldo_get`).
- Los acrónimos se tratan como palabra: `nfcUid`, `NfcUid`, `nfc_uid`.
- Los nombres de tablas citados en `AGENTS.md` (`topup_orders`, `bank_receipts`)
  quedaron normalizados a `ordenes_recarga` y `comprobantes_bancarios`.

## 2. Fechas y horas

- Base de datos: `TIMESTAMPTZ`, siempre en UTC.
- API: RFC 3339 con `Z` (`2026-12-03T14:05:00Z`).
- App: convierte a `America/Guayaquil` (GMT-5) **solo al mostrar**.
- Prohibido `DateTime.now()` para calcular vencimientos: `vence_en` se recibe
  del servidor.
- Los campos de fecha terminan en `_en` (`creado_en`, `vence_en`, `fin_en`).

## 3. Dinero

- Todo monto es `int` en **centavos**: `saldo_centavos`, `monto_centavos`,
  `tarifa_bloque_centavos`.
- Prohibido `float`/`double` para dinero en cualquier capa.
- En Dart se formatea solo en la vista: `formatearMoneda(1250) → "$12.50"`.
- Nunca se resta saldo sin insertar el movimiento correspondiente en la misma
  transacción.

## 4. Identificadores

- Claves primarias: `UUID` v4 (string en JSON).
- Códigos de recarga: `SIM-` + 4 caracteres `[A-Z0-9]` (`SIM-4F7K`).
- Código impreso del sticker: `LJ-` + 4 + `-` + 4 caracteres `[A-Z0-9]`
  (`LJ-7F3K-92QD`).
- Placas: mayúsculas, formato `ABC-1234` (`ABC-123` para motos).
- `Idempotency-Key`: UUID v4 generado por el cliente, uno por operación lógica.

## 5. JSON

- Nombres en `snake_case`; sin abreviaturas inventadas.
- Fechas como string ISO-8601 UTC.
- Booleanos explícitos; se evita enviar `null` cuando el campo es opcional.
- Enumeraciones en MAYÚSCULAS; nunca se envían textos libres para estados.
- Respuesta de listas: `{"items": [...], "siguiente_cursor": "..."}`.

## 6. Errores

Sobre único:

```json
{
  "error": {
    "codigo": "FUERA_DE_GEOCERCA",
    "mensaje": "El vehículo está a 42 m del tramo más cercano (máximo 15 m).",
    "detalle": { "distancia_m": 42 },
    "trace_id": "5d1c8a0f2b6e4c77"
  }
}
```

- `codigo`: identificador estable para la app (nunca se traduce).
- `mensaje`: texto para el usuario, en español.
- `detalle`: datos accionables (campo inválido, distancia, saldo requerido).
- `trace_id`: correlaciona logs; se muestra al usuario al reportar un fallo.

Catálogo cerrado: `VALIDACION_INVALIDA`, `NO_AUTENTICADO`, `SIN_PERMISO`,
`NO_ENCONTRADO`, `CONFLICTO`, `IDEMPOTENCIA_CONFLICTO`, `PLACA_YA_REGISTRADA`,
`NFC_YA_VINCULADO`, `VEHICULO_SIN_NFC`, `SESION_ACTIVA_EXISTENTE`,
`FUERA_DE_GEOCERCA`, `SALDO_INSUFICIENTE`, `ORDEN_EXPIRADA`,
`COMPROBANTE_DUPLICADO`, `REMITENTE_NO_AUTORIZADO`, `MONTO_NO_COINCIDE`,
`INFRACCION_DUPLICADA`, `USUARIO_YA_REGISTRADO`, `TOKEN_RECUPERACION_INVALIDO`,
`GPS_IMPRECISO`, `DEMASIADAS_SOLICITUDES`, `ERROR_INTERNO`.

Uso de códigos HTTP: `400` cuerpo mal formado, `401` sin token válido,
`403` rol insuficiente, `404` recurso inexistente, `409` conflicto de estado,
`422` regla de negocio incumplida, `429` límite de peticiones, `500` error no
controlado (nunca se filtra el stack trace).

## 7. Paginación

- `?limite=20&cursor=<opaco>`; máximo 100.
- El cursor codifica `(creado_en, id)` en base64; no se documenta su formato.
- Sin `offset`: evita saltos cuando entran registros nuevos.

## 8. Idempotencia

- Obligatoria en `POST /parqueos`, `POST /parqueos/{id}/finalizar` y
  `POST /billetera/acreditaciones`.
- Retención: 24 h (`claves_idempotencia.expira_en`).
- Misma clave + mismo cuerpo → misma respuesta y código original.
- Misma clave + cuerpo distinto → `409 IDEMPOTENCIA_CONFLICTO`.
- La huella es SHA-256 del JSON normalizado (claves ordenadas, sin espacios).

## 9. Autenticación y roles

- JWT `Bearer`; `access_token` de 15 min y `refresh_token` de 7 días.
- Claims: `sub` (usuario_id), `rol`, `exp`, `iat`, `jti`.
- Roles: `CONDUCTOR`, `CONTROLADOR`, `ADMIN`, `SERVICIO`.
- El token de `SERVICIO` solo puede llamar a `/billetera/acreditaciones`.
- Nunca se registra el token ni la contraseña en logs.

## 10. Git y revisión

- Ramas: `main` (estable), `dev` (integración) y `feat/TS-XX-descripcion`.
- Commits: `tipo(TS-XX): resumen en imperativo` —
  `feat(TS-03): agrega migraciones de sesiones y geocercas`.
- Tipos: `feat`, `fix`, `docs`, `test`, `refactor`, `chore`, `ci`.
- Un PR por tarea, con: qué cambia, cómo se probó y captura si toca UI.
- Nadie hace merge sin `flutter analyze`/`ruff` y pruebas en verde.

## 11. Estilo de código

**Python (backend y worker)**
- Python 3.11+, tipos en todas las firmas, Pydantic v2 para entrada/salida.
- `ruff format` + `ruff check`; línea máxima 88.
- SQLAlchemy 2.0 async; ninguna consulta en los routers (capa `repositories`).
- Errores de dominio como excepciones propias, traducidas a HTTP en un
  `exception_handler` central.

**Dart (app móvil)**
- `dart format` y `flutter analyze` sin observaciones.
- Widgets sin colores literales: `colorScheme` o `ThemeExtension`.
- Estado con Riverpod; los widgets no llaman a `http` directamente.
- Nombres de archivos en `snake_case`; una pantalla por archivo.

**SQL**
- Migraciones numeradas e idempotentes (`IF NOT EXISTS`).
- Sin lógica de negocio en triggers salvo geocerca y `actualizado_en`.
- Todo índice nuevo se justifica con la consulta que lo usa.

## 12. Pruebas

- Backend: `pytest` + `httpx.AsyncClient`; cada RF tiene al menos una prueba de
  camino feliz y una de error. Concurrencia con `asyncio.gather`.
- Móvil: `flutter test`; contraste WCAG y overflow con `textScaler 2.0`.
- Nombres de prueba en español descriptivo:
  `test_no_permite_dos_sesiones_activas`.
- Cobertura mínima: servicios críticos (parqueo, billetera, conciliación) 80 %.

## 13. Documentación

| Cambio | Documento que se actualiza |
| :--- | :--- |
| Nuevo endpoint o campo | `docs/openapi.yaml` **primero**, luego el código |
| Nueva tabla o restricción | `docs/MODELO_DATOS.md` + migración |
| Nueva decisión técnica | `docs/ARQUITECTURA.md` (ADR) + `docs/CONTEXTO_PROYECTO.md` |
| Avance o bloqueo de tarea | `docs/TABLERO_SCRUM.md` |
| Cambio de alcance | `docs/SRS_GA-2.1.md` |

## 14. Definición de terminado (DoD)

Una tarea está terminada cuando:

1. Cumple su criterio de aceptación del `TABLERO_SCRUM.md`.
2. El contrato y el modelo de datos reflejan el cambio.
3. Tiene pruebas automatizadas que pasan en local y en CI.
4. `flutter analyze` / `ruff check` sin observaciones.
5. La documentación afectada está actualizada y el tablero marca `Completado`.
