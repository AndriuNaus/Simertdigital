# SIMERT Digital con NFC — Municipio de Loja

Prototipo móvil del proyecto integrador de **Quinto Semestre (UIDE Loja)** para reemplazar
las tarjetas físicas del SIMERT por stickers NFC en el parabrisas, con sesiones de parqueo
validadas por geocerca GPS, saldo virtual y conciliación de recargas por correo bancario.

> **Alcance de esta entrega:** práctica **GPE S6 — Tema claro/oscuro y diseño adaptable**,
> implementada únicamente en `mobile_app/`. No se modificaron `backend/` ni `database/`.

## Documentación del proyecto

| Documento | Contenido |
| :--- | :--- |
| [`docs/SRS_GA-2.1.md`](docs/SRS_GA-2.1.md) | Requisitos RF-01..06 y RNF-01..05 con criterios de aceptación, estados y trazabilidad. |
| [`docs/openapi.yaml`](docs/openapi.yaml) | Contrato de API REST v1.1.0, 26 rutas (fuente única de verdad de campos y errores). |
| [`docs/MODELO_DATOS.md`](docs/MODELO_DATOS.md) | Esquema PostgreSQL/PostGIS de 16 tablas, constraints, índices y datos semilla. |
| [`docs/CONVENCIONES.md`](docs/CONVENCIONES.md) | Nombres, dinero en centavos, fechas UTC, errores, git y DoD. |
| [`docs/ARQUITECTURA.md`](docs/ARQUITECTURA.md) | C4, flujos críticos, despliegue y ADR. |
| [`docs/TABLERO_SCRUM.md`](docs/TABLERO_SCRUM.md) | Backlog TS-01..TS-18 con dependencias y ruta crítica. |
| [`docs/CONTEXTO_PROYECTO.md`](docs/CONTEXTO_PROYECTO.md) | Memoria de decisiones del proyecto. |
| [`AGENTS.md`](AGENTS.md) | Reglas de negocio inamovibles y protocolo para agentes de IA. |

## Entorno local con Docker (TS-05)

Requisitos: Docker Desktop (o Docker Engine con Compose v2).

```bash
cp .env.example .env          # ajusta POSTGRES_PASSWORD
docker compose up --build     # db (PostGIS) + backend + worker
```

| Servicio | Qué hace | Cómo comprobarlo |
| :--- | :--- | :--- |
| `db` | PostgreSQL 16 + PostGIS 3.4, datos en el volumen `datos_db` | `psql "postgresql://simert:<clave>@localhost:5432/simert"` |
| `backend` | API FastAPI en `http://localhost:8000/v1` | `curl http://localhost:8000/v1/health` → `{"estado":"ok",…,"base_datos":"ok"}` |
| `worker` | Esqueleto de `worker_pagos`: comprueba la API cada `INTERVALO_SEGUNDOS` | `docker compose logs -f worker` |

Documentación interactiva de lo implementado: `http://localhost:8000/v1/docs`.

Al crear el volumen, `db` aplica las migraciones de **TS-03** (`database/`): 16 tablas,
zonas A/B y los 11 tramos de la 18 de Noviembre. Si ya tenías el volumen de antes,
recréalo con `docker compose down -v`. Para verificar el esquema:

```bash
docker compose exec -T db psql -U simert -d simert -v ON_ERROR_STOP=1 < database/pruebas/verificar_esquema.sql
```

Pruebas del backend sin Docker:

```bash
cd backend && pip install -r requirements-dev.txt && ruff check . && pytest
```

## GPE S6: Tema claro/oscuro y diseño adaptable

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
flutter test                # 27 pruebas: contraste, navegación, rotación y overflow
```

Pruebas incluidas:

- `test/tema_contraste_test.dart`: AA de texto y badges, e impresión de razones para esta tabla.
- `test/pantallas_test.dart`: barra vs riel, persistencia de pestañas con `GlobalKey`,
  selector Sistema/Claro/Oscuro, `Column`→`Row` en 480 dp, maestro-detalle y selección
  conservada al girar, búsqueda por placa/NFC, hoja modal de detalle y ausencia de
  overflow con `textScaler 2.0` en horizontal, compacto y tablet (claro y oscuro).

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
