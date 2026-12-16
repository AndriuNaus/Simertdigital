# SIMERT Digital con NFC — Municipio de Loja

Prototipo móvil del proyecto integrador de **Quinto Semestre (UIDE Loja)** para reemplazar
las tarjetas físicas del SIMERT por stickers NFC en el parabrisas, con sesiones de parqueo
validadas por geocerca GPS, saldo virtual y conciliación de recargas por correo bancario.

> **Estado:** la app Flutter de la práctica **GPE S6** vive en `mobile_app/`; el
> esquema PostgreSQL + PostGIS (TS-03) en `database/` y la API REST del contrato
> v1.3.0 (TS-06, TS-10 y TS-19, Reglamento SIMERT Res. 33-A-2025) en `backend/`.

## Documentación del proyecto

| Documento | Contenido |
| :--- | :--- |
| [`docs/SRS_GA-2.1.md`](docs/SRS_GA-2.1.md) | Requisitos RF-01..06 y RNF-01..05 con criterios de aceptación, estados y trazabilidad. |
| [`docs/openapi.yaml`](docs/openapi.yaml) | Contrato de API REST v1.3.0, 32 rutas (fuente única de verdad de campos y errores). |
| [`docs/MODELO_DATOS.md`](docs/MODELO_DATOS.md) | Esquema PostgreSQL/PostGIS de 17 tablas, constraints, índices y datos semilla. |
| [`docs/CONVENCIONES.md`](docs/CONVENCIONES.md) | Nombres, dinero en centavos, fechas UTC, errores, git y DoD. |
| [`docs/ARQUITECTURA.md`](docs/ARQUITECTURA.md) | C4, flujos críticos, despliegue y ADR. |
| [`docs/TABLERO_SCRUM.md`](docs/TABLERO_SCRUM.md) | Backlog TS-01..TS-18 con dependencias y ruta crítica. |
| [`docs/CONTEXTO_PROYECTO.md`](docs/CONTEXTO_PROYECTO.md) | Memoria de decisiones del proyecto. |
| [`AGENTS.md`](AGENTS.md) | Reglas de negocio inamovibles y protocolo para agentes de IA. |

## Entorno local con Docker (TS-05)

Requisitos: Docker Desktop (o Docker Engine con Compose v2).

```bash
cp .env.example .env          # ajusta POSTGRES_PASSWORD y JWT_SECRETO
docker compose up --build     # db (PostGIS) + migraciones + backend + worker
```

| Servicio | Qué hace | Cómo comprobarlo |
| :--- | :--- | :--- |
| `db` | PostgreSQL 16 + PostGIS 3.4, datos en el volumen `datos_db` | `psql "postgresql://simert:<clave>@localhost:5432/simert"` |
| `migraciones` | Aplica `database/migrations/0001`–`0009` (idempotentes) y termina | `docker compose logs migraciones` |
| `backend` | API FastAPI en `http://localhost:8000/v1` (las 32 rutas del contrato) | `curl http://localhost:8000/v1/health` → `{"estado":"ok",…,"base_datos":"ok"}` |
| `worker` | Esqueleto de `worker_pagos`: comprueba la API cada `INTERVALO_SEGUNDOS` | `docker compose logs -f worker` |

Documentación interactiva: `http://localhost:8000/v1/docs`.

### Usuarios de controlador, administración y servicio

El registro público solo crea conductores. Los demás roles y los turnos del
controlador se cargan con un script (ADR-0012):

```bash
docker compose exec backend python -m app.scripts.administracion crear-usuario \
  --rol CONTROLADOR --identificacion 1100000001 --nombres Ana --apellidos Toledo
docker compose exec backend python -m app.scripts.administracion crear-turno \
  --identificacion 1100000001 --zona A \
  --inicio 2026-12-04T13:00:00Z --fin 2026-12-04T21:00:00Z
```

La contraseña se pide por consola (o en la variable `CONTRASENA`). El worker de
pagos usa un usuario de rol `SERVICIO`.

### Pruebas del backend

Las pruebas de integración corren contra un PostGIS real; sin
`DATABASE_URL_PRUEBAS` solo corren las unitarias.

```bash
docker compose up -d db
docker compose exec db createdb -U simert simert_pruebas
cd backend && pip install -r requirements-dev.txt
export DATABASE_URL_PRUEBAS=postgresql+asyncpg://simert:<clave>@localhost:5432/simert_pruebas
ruff check . && pytest
```

## Diseño del PDF (rojo/amarillo) y modo demostración

Las 13 vistas de `mobile_app/` siguen el diseño "SIMERT Digital – Pantallas de
la app": cabeceras rojas con franja amarilla, tarjetas blancas, botones
amarillo/negro y la fuente del cliente **Lato** de la GPE S7 (títulos en su
negrita real de 700). Todos los textos nuevos de las pantallas ya traducidas en
la GPE S7 (login, inicio, saldo, iniciar parqueo y resultado) salen del ARB
(`lib/l10n/app_es.arb` y `app_en.arb`); el login conserva el logotipo, el
selector de idioma, la muestra tipográfica y la ayuda con plural ICU. Las reglas de negocio
siguen siendo las de `AGENTS.md` (sin reescanear el NFC, sin elegir duración ni
"extender tiempo"; el PDF solo manda en lo visual).

| Pieza | Archivo |
| :-- | :-- |
| Paleta, tipografía y `ThemeExtension` `SimertMarca` + `SimertEstadoColors` | `lib/tema/tema_app.dart` |
| Cabecera, lienzo adaptable, tarjetas, placa, mapa, anillo, pulso NFC | `lib/widgets/simert_ui.dart` |
| Servidor en memoria (mismas reglas y códigos de error del contrato) | `lib/datos/demo/servidor_demo.dart` |
| NFC, GPS y cámara simulados | `lib/datos/demo/servicios_demo.dart` |

**Tarifas vigentes del SIMERT de Loja** (Municipio de Loja; reforma de la
ordenanza 001-2014): Zona A $0.50/h (máx. 2 h), Zona B $0.25/h (máx. 3 h),
15 min de gracia y sanciones de $3, $5 + cepo, $10 + cepo y $40 + grúa.

### Modo demostración (sin backend)

La app funciona completa sin `docker compose`: en el login, toca
**"Probar en modo demostración"** o compila con

```bash
flutter run --dart-define=SIMERT_DEMO=true
```

| Cuenta | Cédula | Contraseña |
| :-- | :-- | :-- |
| Conductora (María) | `1104567890` | `simert2026` |
| Controlador (Carlos) | `1100000001` | `simert2026` |

- **Conductor:** saldo $4.50, LBC-1234 con sticker activo y LCD-0587 revocado.
  En "Iniciar parqueo" se elige la ubicación simulada (dentro, fuera de zona o
  GPS impreciso) para ver la pantalla 7. Las recargas `SIM-XXXX` se acreditan
  solas a los pocos segundos.
- **Controlador:** cada "Verificar vehículo" lee un sticker distinto:
  KAB-3021 (ACTIVO), PBA-4471 (VENCIDO, $5 + cepo), LCB-0912 (SIN SESIÓN) y
  GBA-2210 (EN GRACIA). También se puede buscar por placa o código impreso.
- Los datos viven en memoria y se reinician al salir del modo demo (Perfil →
  "Salir del modo demo").

## TS-04: pantallas conectadas al contrato v1.1.0

Desde TS-04 la app ya no usa datos de demostración: cada pantalla consume la API
de `docs/openapi.yaml` mediante `SimertApi` (Dio) y proveedores de Riverpod. Las
pantallas del PDF "SIMERT Digital – Pantallas de la app" son solo referencia
visual; donde contradicen `AGENTS.md` mandan los documentos.

| # PDF | Pantalla | Archivo (`mobile_app/lib/pantallas/`) | Endpoints |
| :-- | :-- | :-- | :-- |
| 1 | Login conductor / controlador | `auth/pantalla_login.dart` (+ registro y recuperación) | `POST /auth/login`, `/auth/registro`, `/auth/recuperacion[/confirmar]`, `/auth/refresh` |
| 2 | Vincular vehículo (3 pasos) | `conductor/pantalla_vincular_vehiculo.dart` | `POST /vehiculos`, `POST /vehiculos/{id}/nfc` |
| 3 | Inicio del conductor | `conductor/pantalla_inicio_conductor.dart` | `GET /billetera`, `/vehiculos`, `/parqueos/activo`, `/zonas` |
| 4 | Iniciar parqueo | `conductor/pantalla_iniciar_parqueo.dart` | GPS + `GET /zonas/{codigo}/tramos` (sin reescanear NFC) |
| 5 | Confirmar parqueo | `conductor/pantalla_confirmar_parqueo.dart` | `POST /parqueos` con `Idempotency-Key` (reserva el máximo; sin elegir duración) |
| 6 | Mi parqueo | `conductor/pantalla_mi_parqueo.dart` | `GET /parqueos/activo`, `POST /parqueos/{id}/finalizar` (sin "extender tiempo") |
| 7 | Fuera de zona / rechazo | `conductor/pantalla_parqueo_rechazado.dart` | Códigos `FUERA_DE_GEOCERCA`, `GPS_IMPRECISO`, `SALDO_INSUFICIENTE`, `VEHICULO_SIN_NFC`, `SESION_ACTIVA_EXISTENTE` |
| 8 | Saldo, recarga e historial | `conductor/pantalla_saldo.dart` | `POST /billetera/recargas` (código `SIM-XXXX` del servidor), `GET /billetera/recargas/{id}`, `/billetera/movimientos` |
| 9 | Mis vehículos | `conductor/pantalla_mis_vehiculos.dart` | `GET /vehiculos` (revocar es solo de administración) |
| 10 | Inicio del controlador | `controlador/pantalla_inicio_controlador.dart` | NFC + `GET /fiscalizacion/consulta?nfc_uid=`, `/fiscalizacion/resumen`, `/fiscalizacion/verificaciones` |
| 11–12 | Resultado ACTIVO / VENCIDO + novedad | `controlador/pantalla_resultado_verificacion.dart` | `POST /fiscalizacion/infracciones`, `POST /fiscalizacion/infracciones/{id}/evidencia` |
| 13 | Búsqueda manual / sin conexión | `controlador/pantalla_busqueda_manual.dart` | `GET /fiscalizacion/consulta?codigo_impreso=` o `?placa=` |

La URL de la API se configura al compilar (por defecto el backend de
`docker compose`; el emulador Android usa `10.0.2.2`):

```bash
flutter run --dart-define=SIMERT_API_URL=http://192.168.1.20:8000/v1
```

## GPE S6: Tema claro/oscuro y diseño adaptable

> **Nota (TS-04):** las pantallas prototipo de esta práctica (`pantalla_principal.dart`,
> `pantalla_conductor.dart`, `pantalla_controlador.dart` y `pantalla_inicio.dart`, con
> datos de demostración) se reemplazaron por las pantallas conectadas a la API de la
> sección anterior. Quedan en el historial de git (commit `5027a98`). La navegación
> adaptable de 600 dp vive ahora en `lib/widgets/navegacion_adaptable.dart` y el tema
> no cambió.

### 1. Asignación de pantallas por integrante

| # | Pantalla | Archivo | Integrante | Punto de la rúbrica |
| :-- | :-- | :-- | :-- | :-- |
| 1 | Principal / navegación | `mobile_app/lib/pantallas/pantalla_principal.dart` | **Anderson Bustos** | `MediaQuery.sizeOf` con umbral **600 dp** (`NavigationBar` < 600, `NavigationRail` >= 600) y `GlobalKey` en el `IndexedStack` para conservar el estado de las pestañas. |
| 2 | Conductor / Parqueo | `mobile_app/lib/pantallas/pantalla_conductor.dart` | **Hector Campoverde** | Vehículo con NFC vinculado, saldo virtual, orden de recarga y tarjeta de sesión que pasa de `Column` a `Row` con `LayoutBuilder` en **480 dp**. |
| 3 | Controlador / Fiscalización | `mobile_app/lib/pantallas/pantalla_controlador.dart` | **Carlo Carrión** | Búsqueda por placa/NFC y vista maestro-detalle con `LayoutBuilder` desde **840 dp**, conservando el vehículo seleccionado al girar. |

Pantalla de apoyo (no cuenta para la defensa individual): `mobile_app/lib/pantallas/pantalla_inicio.dart`
con indicadores, leyenda de estados y ancho/clase de ventana actual.

### 2. Arquitectura del tema

- **Semilla institucional:** `Color(0xFF004B87)` (azul del Municipio de Loja) en
  `ColorScheme.fromSeed`.
- **Una sola función:** `construirTema(Brightness brillo)` genera tanto `temaClaro` como
  `temaOscuro`; solo cambian la `Brightness` y la paleta semántica.
- **Extensión semántica:** `ThemeExtension<SimertEstadoColors>` con pares `fondo`/`texto`
  para `ACTIVO`, `EN_GRACIA`, `VENCIDO` y `SIN_SESION` en ambos modos. Se consume con
  `Theme.of(context).extension<SimertEstadoColors>()!`.
- **Selector:** `ValueNotifier<ThemeMode>(ThemeMode.system)` en
  `lib/tema/notificador_tema.dart`, conectado a `MaterialApp.themeMode` mediante
  `ValueListenableBuilder` y a un `PopupMenuButton` en la AppBar con las opciones
  **Sistema / Claro / Oscuro**.
- **Cero colores quemados:** las pantallas y widgets usan exclusivamente
  `Theme.of(context).colorScheme`, `Theme.of(context).extension<SimertEstadoColors>()!`
  y `Theme.of(context).textTheme`. Verificación:

  ```bash
  cd mobile_app
  grep -rnE "Colors\.|Color\(0x" lib/pantallas lib/widgets   # sin resultados
  ```

### 3. Contraste WCAG 2.1

Razón calculada con la fórmula oficial `(L1 + 0.05) / (L2 + 0.05)` sobre luminancia relativa.
**AA exige >= 4.5:1** para texto normal; AAA, >= 7:1. Los valores se verifican y se imprimen
con `flutter test test/tema_contraste_test.dart`.

| Elemento | Modo claro (texto / fondo) | Razón claro | Modo oscuro (texto / fondo) | Razón oscuro |
| :-- | :-- | --: | :-- | --: |
| Texto principal (`onSurface` / `surface`) | `#191C20` / `#F8F9FF` | **16.27:1** | `#E1E2E8` / `#111318` | **14.37:1** |
| Texto secundario (`onSurfaceVariant` / `surface`) | `#43474E` / `#F8F9FF` | **8.88:1** | `#C3C6CF` / `#111318` | **10.88:1** |
| Badge `ACTIVO` | `#14532D` / `#D7F0DC` | **7.54:1** | `#9BE7B8` / `#0F3D26` | **8.46:1** |
| Badge `EN_GRACIA` | `#6E4700` / `#FFF1CC` | **7.29:1** | `#FFD98A` / `#4A3512` | **8.59:1** |
| Badge `VENCIDO` | `#8C1D18` / `#FFDAD6` | **7.05:1** | `#FFB4AB` / `#5C1D1A` | **7.52:1** |
| Badge `SIN_SESION` | `#33475B` / `#E3E9F0` | **7.83:1** | `#C9D8E5` / `#2C3A46` | **8.02:1** |

> Todos los pares superan AA (>= 4.5:1) y, de hecho, alcanzan AAA (>= 7:1).

### 4. Capturas para la defensa (4 por pantalla)

Guardar las imágenes en `docs/capturas/gpe-s6/` con los nombres indicados y reemplazar cada
espacio por la imagen con esta sintaxis (ejemplo de la primera celda):

```markdown
![Claro](docs/capturas/gpe-s6/pantalla-principal-claro.png)
```

Para la captura de **texto 200 %**: Ajustes de Android → Pantalla → Tamaño de fuente
→ máximo (o `textScaler: TextScaler.linear(2.0)` en una prueba).

#### Pantalla 1 — Principal (Anderson Bustos)

| Claro | Oscuro | Horizontal | Texto 200 % |
| :---: | :---: | :---: | :---: |
| _Pegar captura_<br>`pantalla-principal-claro.png` | _Pegar captura_<br>`pantalla-principal-oscuro.png` | _Pegar captura_<br>`pantalla-principal-horizontal.png` | _Pegar captura_<br>`pantalla-principal-texto-200.png` |

#### Pantalla 2 — Conductor / Parqueo (Hector Campoverde)

| Claro | Oscuro | Horizontal | Texto 200 % |
| :---: | :---: | :---: | :---: |
| _Pegar captura_<br>`pantalla-conductor-claro.png` | _Pegar captura_<br>`pantalla-conductor-oscuro.png` | _Pegar captura_<br>`pantalla-conductor-horizontal.png` | _Pegar captura_<br>`pantalla-conductor-texto-200.png` |

#### Pantalla 3 — Controlador / Fiscalización (Carlo Carrión)

| Claro | Oscuro | Horizontal | Texto 200 % |
| :---: | :---: | :---: | :---: |
| _Pegar captura_<br>`pantalla-controlador-claro.png` | _Pegar captura_<br>`pantalla-controlador-oscuro.png` | _Pegar captura_<br>`pantalla-controlador-horizontal.png` | _Pegar captura_<br>`pantalla-controlador-texto-200.png` |

### 5. Cómo ejecutar y verificar

```bash
cd mobile_app
flutter pub get
flutter run                 # Android 10+; también sirve: flutter run -d chrome
flutter analyze             # debe terminar con "No issues found!"
flutter test                # 37 pruebas: contraste, cliente API, flujos y overflow
```

Pruebas incluidas:

- `test/tema_contraste_test.dart`: AA de texto y badges, e impresión de razones para esta tabla.
- `test/cliente_api_test.dart`: modelos espejo del contrato, `Bearer` y renovación ante
  401, `Idempotency-Key`, sobre de errores, multipart de evidencia y lectura NDEF.
- `test/flujo_conductor_test.dart` y `test/flujo_controlador_test.dart`: los flujos de
  cada pantalla contra una API falsa (`test/apoyo/`), barra vs riel y ausencia de
  overflow con `textScaler 2.0`.
- `test/formato_test.dart`: centavos, placas, códigos impresos y hora de Loja.

### 6. Robustez aplicada

- `SafeArea` en el `body` de las tres pantallas (edge-to-edge de Android 15/16).
- `SingleChildScrollView` / `CustomScrollView` / `ListView` en todas las pantallas; la
  búsqueda y el diálogo de recarga quedan accesibles con el teclado en horizontal.
- Sin alturas fijas de contenido; `Text` con `softWrap` y `maxLines` + `overflow` donde el
  espacio es acotado, para soportar `textScaler` al 200 % sin recortes.
- Comentarios justificativos junto a cada umbral (`600`, `480`, `840` dp).

### 7. Estructura relevante

```text
mobile_app/
├── lib/
│   ├── main.dart                        # theme/darkTheme/themeMode + edge-to-edge
│   ├── tema/
│   │   ├── tema_app.dart                # seed, construirTema(), SimertEstadoColors
│   │   └── notificador_tema.dart        # ValueNotifier<ThemeMode>(system)
│   ├── pantallas/
│   │   ├── pantalla_principal.dart      # 600 dp: NavigationBar / NavigationRail
│   │   ├── pantalla_inicio.dart         # indicadores y demo de estados
│   │   ├── pantalla_conductor.dart      # 480 dp: Column / Row + recarga
│   │   └── pantalla_controlador.dart    # 840 dp: lista / maestro-detalle
│   ├── widgets/                         # insignias, etiquetas, encabezado, selector
│   ├── modelos/                         # EstadoSimert, vehículos y sesión
│   ├── datos/datos_demo.dart            # mocks de los 11 tramos de la Zona A
│   └── util/formato.dart                # hora, duración y moneda
└── test/                                # contraste WCAG y pruebas adaptables
```
