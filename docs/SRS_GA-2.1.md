# Especificación de Requisitos del Sistema (GA-2.1) — SIMERT Digital con NFC

| Campo | Valor |
| :--- | :--- |
| Proyecto | SIMERT Digital con NFC — Municipio de Loja |
| Versión | 1.3.0 (Reglamento SIMERT, Resolución 33-A-2025) |
| Fecha | 16/12/2026 |
| Autores | Anderson Bustos, Carlo Carrión, Hector Campoverde |
| Norma de referencia | Ordenanza Municipal 050-2022 del cantón Loja y Reglamento SIMERT (Resolución 33-A-2025, 17/10/2025) |
| Contrato asociado | `docs/openapi.yaml` (v1.3.0) |
| Modelo de datos | `docs/MODELO_DATOS.md` |

## 1. Propósito y alcance

Sustituir las tarjetas físicas de papel del SIMERT por un sticker NFC adherido
al parabrisas del vehículo, gestionando la sesión de parqueo desde una app
móvil con validación GPS, saldo virtual y conciliación automática de recargas
por correo bancario.

**En alcance:** registro de vehículo y vinculación única del NFC; inicio/fin de
sesión por geocerca; billetera y órdenes de recarga; conciliación por correo;
fiscalización por NFC o placa; catálogo de zonas y tramos; reglas del
Reglamento SIMERT (Resolución 33-A-2025): boleta por exceso o por no registro,
tres fotos, plazos, pago voluntario, consulta por placa y exoneraciones.

**Fuera de alcance (este incremento):** iOS, convenio bancario directo, pagos
con tarjeta, app web para el conductor, notificaciones push, facturación
electrónica, el trámite de la impugnación ante la Comisaría (la app solo
registra su estado) y la emisión del título de crédito (Art. 20).

## 2. Actores

| Actor | Descripción | Rol en el sistema |
| :--- | :--- | :--- |
| Conductor | Persona con vehículo registrado y saldo virtual | `CONDUCTOR` |
| Controlador municipal | Agente que fiscaliza en calle | `CONTROLADOR` |
| Administrador SIMERT | Revoca vínculos NFC, asigna exoneraciones, registra impugnaciones y remisiones, y audita | `ADMIN` |
| Worker de pagos | Proceso automático que lee el correo de recaudación | `SERVICIO` |

## 3. Definiciones

- **Sticker NFC:** etiqueta pasiva adherida al parabrisas, con un `uid` único.
- **Vinculación:** relación 1:1 entre vehículo y sticker, revocable solo por
  administración.
- **Geocerca:** polígono del tramo regulado, con margen urbano de 15 m.
- **Fracción (bloque):** unidad mínima de cobro de la tarjeta SIMERT ($1,50 /
  12 = 12,5 ¢); dura 15 min en Zona A y 30 min en Zona B (Reglamento, Art. 12).
- **Boleta de notificación:** infracción con número, motivo, tres fotos y plazo
  de 10 días hábiles (Reglamento, Art. 14-17).
- **Exoneración:** salvoconducto de discapacidad o vehículo eléctrico; parquea
  sin costo (Reglamento, Art. 8-9 y Disp. Gral. Quinta).
- **Estado fiscal:** `ACTIVO`, `EN_GRACIA`, `VENCIDO` o `SIN_SESION`.

## 4. Requisitos funcionales

### RF-01 (Obligatorio) — Vinculación única del sticker NFC

**Actor:** Conductor. **Endpoints:** `POST /vehiculos`, `POST /vehiculos/{id}/nfc`.

**Precondiciones:** sesión iniciada con rol `CONDUCTOR`; vehículo registrado.

**Flujo principal**
1. El conductor registra placa, marca y modelo.
2. La app lee el `uid` y el `codigo_impreso` (`LJ-XXXX-XXXX`, grabado en el
   NDEF) del sticker del parabrisas en una sola lectura.
3. El servidor verifica que ni el vehículo, ni el `uid`, ni el `codigo_impreso`
   tengan un vínculo activo.
4. Se crea el registro `nfc_tags` en estado `ACTIVO`.

**Flujos alternativos**
- `409 NFC_YA_VINCULADO`: el `uid` pertenece a otro vehículo.
- `409 PLACA_YA_REGISTRADA`: la placa ya existe.
- `422 VALIDACION_INVALIDA`: placa fuera del formato `ABC-1234`.

**Postcondición:** `(vehiculo_id, uid)` queda bloqueado por índices únicos
parciales; no se puede reasignar sin `DELETE /vehiculos/{id}/nfc` (solo `ADMIN`).

**Criterios de aceptación**

```gherkin
Escenario: vinculación exitosa
  Dado un vehículo PBX-1234 sin sticker
  Cuando el conductor envía el uid "04A2:7B9C:11:60:80"
  Entonces la respuesta es 201 y el vínculo queda ACTIVO

Escenario: uid duplicado
  Dado un sticker ya vinculado a otro vehículo
  Cuando se intenta vincular de nuevo
  Entonces la respuesta es 409 NFC_YA_VINCULADO y no se crea ningún registro

Escenario: reasignación
  Dado un vínculo revocado por administración
  Cuando otro conductor vincula el mismo uid
  Entonces la operación se permite y queda registrada en auditoría
```

### RF-02 (Obligatorio) — Inicio y fin de sesión por geocerca GPS

**Actor:** Conductor. **Endpoints:** `POST /parqueos`, `POST /parqueos/{id}/finalizar`.

**Precondiciones:** vehículo con sticker `ACTIVO`; saldo suficiente; sin sesión
activa; `Idempotency-Key` en el header.

**Flujo principal**
1. El conductor selecciona su vehículo en la app (no escanea el NFC).
2. La app envía latitud y longitud.
3. El servidor busca el tramo con `ST_DWithin(geom, punto, 15)`.
4. Verifica saldo ≥ costo máximo de la zona y lo **reserva** (débito).
5. Calcula `vence_en` con el reloj del servidor y crea la sesión `ACTIVA`.
6. Al finalizar, calcula los bloques consumidos, cobra y reembolsa el excedente
   en una sola transacción.

**Flujos alternativos**
- `422 FUERA_DE_GEOCERCA`: el punto está a más de 15 m del tramo más cercano.
- `422 SALDO_INSUFICIENTE`: no cubre el costo máximo (A: 100 ¢, B: 75 ¢).
- `422 VEHICULO_SIN_NFC`: el vehículo no tiene sticker activo.
- `409 SESION_ACTIVA_EXISTENTE`: ya hay una sesión `ACTIVA` (índice único).
- Reintento con la misma `Idempotency-Key`: devuelve la sesión original, sin
  segundo débito.

**Postcondición:** una sola sesión `ACTIVA` por vehículo; movimientos de
`PARQUEO` y `REEMBOLSO` en el libro mayor.

**Criterios de aceptación**

```gherkin
Escenario: inicio dentro de la geocerca
  Dado un vehículo con saldo 1250 centavos
  Y una posición a 8 m del eje del tramo 04
  Cuando inicia la sesión
  Entonces responde 201 con estado ACTIVO, vence_en = inicio + 120 min
  Y el saldo baja a 1150 centavos (reserva Zona A)

Escenario: fuera de la geocerca
  Dado un vehículo a 42 m del tramo más cercano
  Cuando intenta iniciar
  Entonces responde 422 FUERA_DE_GEOCERCA con distancia_m = 42
  Y el saldo no cambia

Escenario: doble inicio concurrente
  Dado el mismo vehículo y dos peticiones simultáneas
  Cuando ambas llegan al servidor
  Entonces solo una crea sesión y la otra responde 409 SESION_ACTIVA_EXISTENTE

Escenario: finalización con reembolso
  Dada una sesión de 18 minutos en Zona A (reserva 100 ¢)
  Cuando el conductor finaliza
  Entonces se cobran 25 ¢ (dos fracciones de 15 min) y se reembolsan 75 ¢

Escenario: estancia corta (Reglamento, Art. 12)
  Dada una sesión de 10 minutos en Zona A
  Cuando el conductor finaliza
  Entonces se cobran 13 ¢ (una fracción, 12,5 ¢ redondeado) y se reembolsan 87 ¢

Escenario: vehículo exonerado
  Dado un vehículo con salvoconducto de discapacidad vigente y saldo 0
  Cuando inicia en Zona B
  Entonces responde 201 con monto_reservado_centavos = 0 y maximo_minutos = 120
```

### RF-03 (Obligatorio) — Recarga por transferencia y conciliación por correo

**Actores:** Conductor, Worker de pagos. **Endpoints:** `POST /billetera/recargas`,
`GET /billetera/recargas/{id}`, `POST /billetera/acreditaciones`.

**Flujo principal**
1. El conductor pide una recarga de 1.00 a 500.00 USD.
2. El sistema crea `ordenes_recarga` con código `SIM-XXXX` y vencimiento a 24 h.
3. El conductor transfiere indicando el código en el concepto.
4. El worker lee el correo, valida el remitente bancario, extrae monto,
   referencia y comprobante.
5. Verifica `UNIQUE(numero_comprobante)` y acredita en una transacción
   `SERIALIZABLE`, marcando la orden como `PAGADA`.

**Flujos alternativos**
- Remitente no autorizado → `REMITENTE_NO_AUTORIZADO`, no se acredita.
- Comprobante ya usado → `200 aplicada:false, motivo: COMPROBANTE_DUPLICADO`.
- Orden inexistente, expirada o monto distinto → rechazo registrado en
  `comprobantes_bancarios.motivo_rechazo`.

**Criterios de aceptación**

```gherkin
Escenario: recarga exitosa
  Dada una orden SIM-4F7K por 500 centavos en estado PENDIENTE
  Cuando el worker procesa el comprobante 00123456789 del Banco de Loja
  Entonces el saldo aumenta 500 centavos una sola vez
  Y la orden pasa a PAGADA

Escenario: doble acreditación
  Dado un comprobante ya aplicado
  Cuando el worker lo procesa de nuevo (otro mensaje_id)
  Entonces responde 200 con aplicada:false y motivo COMPROBANTE_DUPLICADO
  Y el saldo no cambia

Escenario: remitente falso
  Dado un correo de "soporte@banco-loja-seguro.com"
  Cuando el worker lo procesa
  Entonces se rechaza y se registra REMITENTE_NO_AUTORIZADO
```

### RF-04 (Obligatorio) — Fiscalización por NFC o placa

**Actor:** Controlador. **Endpoints:** `GET /fiscalizacion/consulta`,
`POST /fiscalizacion/infracciones`, `GET /fiscalizacion/infracciones`,
`POST /fiscalizacion/infracciones/{id}/evidencia`, `GET /fiscalizacion/resumen`,
`GET /fiscalizacion/verificaciones`.

**Flujo principal**
1. El controlador acerca el teléfono al sticker o busca por código impreso o
   placa.
2. El servidor resuelve vehículo → sesión vigente, calcula `estado_fiscal` y
   guarda la consulta en `verificaciones`.
3. Devuelve minutos restantes o excedidos y la infracción sugerida.
4. Si procede, emite la boleta: por exceso de tiempo (sesión `VENCIDO`) o por
   no registrar la ocupación (`SIN_REGISTRO`, por placa, aunque el vehículo no
   use la app). El monto lo calcula el servidor.
5. Toma las tres fotos obligatorias: incumplimiento, vehículo con placa y zona,
   y boleta fijada en el parabrisas (JPEG/PNG, máx. 5 MB cada una).
6. La pantalla de inicio del controlador muestra su turno, sector y los
   contadores por estado desde `GET /fiscalizacion/resumen`.

**Criterios de aceptación**

```gherkin
Escenario: vehículo activo
  Dada una sesión con vence_en en 45 minutos
  Cuando el controlador consulta el sticker
  Entonces estado_fiscal = ACTIVO y no hay infracción sugerida

Escenario: dentro de la gracia
  Dada una sesión vencida hace 9 minutos
  Cuando se consulta
  Entonces estado_fiscal = EN_GRACIA y no se sugiere infracción

Escenario: infracción
  Dada una sesión vencida hace 25 minutos
  Cuando el controlador registra la infracción
  Entonces monto_centavos = 300 y cepo = false

Escenario: sin sesión
  Dado un vehículo sin sesión vigente
  Cuando se consulta
  Entonces estado_fiscal = SIN_SESION

Escenario: boleta por no registrar la ocupación
  Dada la placa LBC-0999 que no está en la app
  Cuando el controlador emite una boleta SIN_REGISTRO
  Entonces responde 201 con numero_boleta, vehiculo_id nulo y vence_plazo_en
  Y una segunda boleta SIN_REGISTRO de esa placa el mismo día responde 409

Escenario: salvoconducto
  Dado un vehículo con salvoconducto de discapacidad vigente
  Cuando el controlador emite una boleta SIN_REGISTRO
  Entonces responde 422 VEHICULO_EXONERADO
```

### RF-07 (Obligatorio) — Reglamento SIMERT: notificaciones, plazos y exoneraciones

**Fuente:** Resolución 33-A-2025 del Municipio de Loja (Art. 8, 9, 11, 14-17,
19 y Disp. Gral. Quinta). **Actores:** Conductor, Administrador.
**Endpoints:** `GET /infracciones?placa=`, `POST /infracciones/{id}/pago`,
`POST /admin/infracciones/{id}/estado`, `PUT /admin/vehiculos/{id}/exoneracion`,
`POST /admin/vehiculos/{id}/exoneracion/revocar`.

**Flujo principal**
1. Cualquier usuario consulta las notificaciones de una placa (Art. 11). El
   propietario ve fotos y observación; un tercero, solo los datos de la boleta.
2. El propietario paga con su saldo dentro de los 10 días hábiles (Art. 16).
   Una boleta impugnada se puede pagar hasta que la Comisaría resuelva
   (Art. 17 num. 4).
3. La administración registra la impugnación (Art. 15), la remisión a la
   Comisaría cuando venció el plazo (Art. 17 num. 3) o la anulación (Art. 14).
4. La administración asigna o revoca exoneraciones (Art. 8-9); el conductor
   no puede autodeclararse.
5. Cada boleta se avisa por correo a la Administración y a la Comisaría
   (Art. 17), si `CORREOS_AVISO_INFRACCION` está configurado.

**Criterios de aceptación**

```gherkin
Escenario: pago voluntario
  Dada una boleta REGISTRADA de 300 ¢ y saldo 500 ¢
  Cuando el propietario paga
  Entonces la boleta queda PAGADA, el saldo baja a 200 ¢ y hay un movimiento MULTA

Escenario: fuera de plazo
  Dada una boleta REGISTRADA con vence_plazo_en en el pasado
  Cuando el propietario paga
  Entonces responde 422 PLAZO_VENCIDO

Escenario: remisión antes de tiempo
  Dada una boleta REGISTRADA dentro del plazo
  Cuando la administración la remite a la Comisaría
  Entonces responde 409 TRANSICION_INVALIDA
```

### RF-05 (Obligatorio) — Integridad transaccional e idempotencia

- Índice único parcial `ux_sesion_activa_por_vehiculo`.
- `Idempotency-Key` obligatoria en inicio, fin y acreditación; tabla
  `claves_idempotencia` con huella SHA-256 y retención de 24 h.
- Toda mutación de saldo ocurre en `SERIALIZABLE` con `SELECT ... FOR UPDATE`
  sobre la billetera y la sesión.
- `CHECK (saldo_centavos >= 0)` como última barrera.
- El reloj del servidor es la única fuente de `vence_en`.

**Criterios de aceptación**

```gherkin
Escenario: reintento de red
  Dado un inicio de sesión ya aplicado con la clave K
  Cuando el cliente repite la petición con la misma clave y cuerpo
  Entonces recibe la misma respuesta 201 y no hay segundo débito

Escenario: misma clave, otro cuerpo
  Dado un uso previo de la clave K
  Cuando se repite con un cuerpo distinto
  Entonces responde 409 IDEMPOTENCIA_CONFLICTO

Escenario: concurrencia de saldo
  Dadas 50 peticiones concurrentes de acreditación
  Cuando terminan
  Entonces el saldo final es exactamente la suma de las aplicadas
```

### RF-06 (Deseable) — Ocupación estimada por tramo

**Endpoint:** `GET /zonas/{codigo}/tramos` (extensible con `ocupacion`).

**Criterio:** clasificar cada tramo en `BAJO` (< 50 %), `MEDIO` (50–80 %) o
`ALTO` (> 80 %) usando la serie histórica del pipeline KDD y la ocupación
actual; el cálculo no bloquea el flujo de parqueo.

## 5. Reglas de negocio

### 5.1 Tarifas (Ordenanza 050-2022 y Reglamento SIMERT, Art. 12)

| Zona | Tarifa | Bloque de cobro | Máximo continuo | Gracia |
| :--- | --: | :--- | --: | --: |
| A — Centro Histórico (incluye 18 de Noviembre) | $0.50/h | fracción de 15 min = 12,5 ¢ | 120 min | 15 min |
| B — Perímetro regulado | $0.25/h | fracción de 30 min = 12,5 ¢ | 180 min | 15 min |

Cobro: prepago del costo máximo al iniciar y reembolso de bloques no usados al
finalizar. Fracción de bloque se cobra completa. Sin reembolso si la sesión
vence por tiempo sin finalizarse.

### 5.2 Sanciones por exceso

| Exceso sobre `vence_en` | Monto | Medida |
| :--- | --: | :--- |
| 16 – 30 min | $3.00 | — |
| 31 – 60 min | $5.00 | Cepo |
| 61 – 120 min | $10.00 | Cepo |
| > 121 min | $40.00 | Grúa |

### 5.3 Estados fiscales

| Estado | Condición | Acción del controlador |
| :--- | :--- | :--- |
| `ACTIVO` | `ahora < vence_en` | Ninguna |
| `EN_GRACIA` | `vence_en ≤ ahora < vence_en + 15 min` | Advertir, no sancionar |
| `VENCIDO` | `ahora ≥ vence_en + 15 min` | Registrar infracción |
| `SIN_SESION` | Sin sesión vigente | Consultar/registrar según normativa |

## 6. Requisitos no funcionales

| ID | Requisito | Métrica verificable | Cómo se verifica |
| :--- | :--- | :--- | :--- |
| RNF-01 | Rapidez | Geocerca y lectura NFC < 3 s en el 95 % de intentos (4G) | Prueba `k6` con 50 usuarios; `p95 < 3000 ms` |
| RNF-02 | Seguridad e integridad | 0 % doble acreditación; solo remitentes oficiales | `pytest` de concurrencia + casos de correo falso |
| RNF-03 | Portabilidad | Flutter/Android 10+; sin iOS en este incremento | `flutter build apk` + matriz de dispositivos |
| RNF-04 | Cumplimiento normativo | Tarifas, fracciones, máximos y gracia exactos de la Ordenanza 050-2022 y del Reglamento SIMERT | Pruebas de tarifa por zona y tabla de sanciones |
| RNF-05 | Usabilidad y accesibilidad | Contraste WCAG AA (≥ 4.5:1) y texto al 200 % sin recortes | `test/tema_contraste_test.dart` + pruebas de overflow |

## 7. Matriz de trazabilidad

| RF | Endpoint(s) | Tablas | Prueba |
| :--- | :--- | :--- | :--- |
| RF-01 | `POST /auth/registro`, `POST /vehiculos`, `POST /vehiculos/{id}/nfc` | `usuarios`, `billeteras`, `vehiculos`, `nfc_tags` | `test_nfc_unico`, `test_registro` |
| RF-02 | `POST /parqueos`, `POST /parqueos/{id}/finalizar` | `sesiones_parqueo`, `tramos`, `billeteras` | `test_geocerca`, `test_sesion_unica`, `test_gps_impreciso` |
| RF-03 | `POST /billetera/recargas`, `POST /billetera/acreditaciones` | `ordenes_recarga`, `comprobantes_bancarios` | `test_conciliacion` |
| RF-04 | `/fiscalizacion/consulta`, `/fiscalizacion/infracciones` (+ `/evidencia`), `/fiscalizacion/resumen`, `/fiscalizacion/verificaciones` | `sesiones_parqueo`, `infracciones`, `verificaciones`, `turnos_controlador` | `test_fiscalizacion`, `test_resumen_turno` |
| Cuentas | `POST /auth/login`, `/auth/refresh`, `/auth/recuperacion`, `/auth/recuperacion/confirmar` | `usuarios`, `recuperaciones_contrasena` | `test_recuperacion_un_solo_uso` |
| RF-07 | `/infracciones`, `/infracciones/{id}/pago`, `/admin/infracciones/{id}/estado`, `/admin/vehiculos/{id}/exoneracion` | `infracciones`, `evidencias_infraccion`, `vehiculos`, `movimientos_billetera` | `test_reglamento` |
| RF-05 | Todos los `POST` críticos | `claves_idempotencia`, `sesiones_parqueo` | `test_idempotencia`, `test_concurrencia` |
| RF-06 | `GET /zonas/{codigo}/tramos` | `tramos` | `test_ocupacion` |
| RNF-04 | Catálogo | `zonas` | `test_tarifas_ordenanza` |

## 8. Supuestos y restricciones

- El correo de recaudación es accesible por IMAP o Gmail API con credenciales
  de servicio; no existe convenio bancario ni webhook.
- Los remitentes bancarios oficiales son Banco de Loja, Pichincha y Guayaquil;
  cualquier otro dominio se rechaza aunque el asunto sea verosímil.
- El GPS del teléfono puede tener error de ±10 m; el margen de 15 m lo absorbe.
  Si la app reporta `precision_m` mayor a 15 m, el inicio se rechaza con
  `GPS_IMPRECISO` sin cobrar (umbral a revisar en TS-15).
- La app no opera sin conexión: la geocerca y el saldo se validan en servidor.
- **Pendiente de la Ordenanza 050-2022:** el monto por no registrar la
  ocupación (Art. 27) se configura con `MULTA_SIN_REGISTRO_CENTAVOS` y vale
  300 ¢ de forma provisional; la gracia de 15 min y la tabla de sanciones
  tampoco están en el reglamento y deben confirmarse con la ordenanza.
- El plazo de 10 días hábiles cuenta lunes a viernes; los feriados no se
  descuentan hasta tener un calendario oficial.

## 9. Historial de cambios

| Versión | Fecha | Cambio |
| :--- | :--- | :--- |
| 1.0.0 | 25/11/2026 | Versión inicial con RF-01..06 y RNF-01..04. |
| 1.1.0 | 03/12/2026 | Criterios de aceptación, flujos alternativos, estados fiscales, modelo de cobro por bloques, matriz de trazabilidad y RNF-05. |
| 1.2.0 | 03/12/2026 | Registro y recuperación de cuenta, código impreso del sticker, verificaciones y turnos del controlador, foto de evidencia y `GPS_IMPRECISO` (contrato v1.1.0, 16 tablas). |
| 1.3.0 | 16/12/2026 | Reglamento SIMERT (Resolución 33-A-2025): cobro por fracciones, boleta por no registro con tres fotos y número, plazos y pago voluntario, consulta por placa, exoneraciones y RF-07 (contrato v1.3.0, 17 tablas). |
