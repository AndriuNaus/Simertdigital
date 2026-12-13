# Plan de corrección de recursos — GTA S7, Grupo 4 (SIMERT Digital, app Flutter)

> Revisión de imágenes, fuentes y textos de `mobile_app/` con la lista de 12 puntos de la GTA S7.
> Base revisada: rama `docs/tablero-avance` (integración del Sprint 1, incluye `feat/TS-04-vistas-flutter`, commit `af7fe6a`).
> Fecha de la revisión: 10/12/2026. Flutter del equipo: 3.47.x (Dart 3.13).

## 1. Quién revisó qué

| Integrante | Pantallas (archivos en `mobile_app/lib/`) | Recursos transversales |
| :--- | :--- | :--- |
| **Héctor Campoverde** | `pantallas/auth/pantalla_login.dart`, `pantallas/auth/pantalla_registro.dart`, `pantallas/auth/dialogo_recuperacion.dart`, `pantallas/pantalla_puerta.dart`, `pantallas/pantalla_perfil.dart`, `pantallas/conductor/pantalla_inicio_conductor.dart`, `pantalla_iniciar_parqueo.dart`, `shell_conductor.dart` | `main.dart` y configuración l10n, `pubspec.yaml`, ícono de la app (`android/.../res/mipmap-*`, `web/icons`), tipografía (`tema/tema_app.dart`) |
| **Carlo Carrión** | `pantallas/conductor/pantalla_saldo.dart`, `pantalla_confirmar_parqueo.dart`, `pantalla_mi_parqueo.dart`, `pantalla_parqueo_rechazado.dart` | `util/formato.dart` (montos y fechas), `modelos/billetera.dart` |
| **Anderson Bustos** | `pantallas/controlador/pantalla_inicio_controlador.dart`, `pantalla_busqueda_manual.dart`, `pantalla_resultado_verificacion.dart`, `pantalla_novedades.dart`, `shell_controlador.dart`, `pantallas/conductor/pantalla_mis_vehiculos.dart`, `pantalla_vincular_vehiculo.dart` | `widgets/`, `servicios/` (mensajes de NFC y GPS), `modelos/estado_simert.dart`, medición `--analyze-size` |

## 2. Lista de los 12 ítems

Comandos ejecutados desde `mobile_app/` (PowerShell). El conteo de textos usa `tool/contar_textos.py`, que queda en el repositorio para repetir la medición.

| # | Ítem | Resultado | Evidencia |
| :-: | :--- | :--- | :--- |
| 1 | `pubspec.yaml` declara cada carpeta de assets usada, con subcarpetas | **No aplica (hoy)** | No existe la carpeta `assets/` (`Get-ChildItem assets` → no existe) y `pubspec.yaml:71` tiene la sección `# assets:` comentada. Pasa a aplicar cuando se agreguen el logotipo y la fuente (H2, H4). |
| 2 | No hay rutas de assets escritas en las pantallas | **Cumple** | `Select-String -Path (gci -r lib -Filter *.dart) -Pattern "assets/"` → 0 coincidencias. |
| 3 | Las PNG de interfaz tienen variantes 2.0x/3.0x o son vectores | **No aplica** | No hay imágenes de interfaz: `Image.`, `AssetImage`, `SvgPicture` → 0 coincidencias en `lib/`. Todos los gráficos son `Icons.*` (vectoriales, fuente MaterialIcons). |
| 4 | Ninguna fotografía empaquetada pesa más de lo necesario (> 1 080 px) | **No aplica** | No hay fotografías empaquetadas (ver ítem 3). Las fotos de evidencia del controlador se toman con la cámara (`servicios/selector_foto.dart`) y no van en el APK. |
| 5 | Los recursos con transparencia (logotipo) se ven en claro y oscuro | **No aplica (hoy)** | No hay logotipo raster. La marca es `Icon(Icons.local_parking, color: esquema.primary)` en `widgets/navegacion_adaptable.dart:68` y el texto «SIMERT Digital» en `pantalla_login.dart:84`, ambos teñidos por el tema, así que cambian solos con el modo. Captura del teléfono en claro y oscuro: **pendiente del grupo**. |
| 6 | No hay assets declarados que no se usen | **No cumple** → H8 | `pubspec.yaml` no declara assets propios, pero `pubspec.yaml:38` declara `cupertino_icons: ^1.0.8` y el APK empaqueta `assets/flutter_assets/packages/cupertino_icons/assets/CupertinoIcons.ttf` (257 628 B, 115 944 B comprimido; listado del `.apk` con `zipfile`). `Select-String -Pattern "Cupertino"` en `lib/` → 0 usos. Es la mitad de los 234 KB de `flutter_assets`. Este hallazgo **no da error en consola**: solo se ve midiendo el APK. |
| 7 | La fuente está empaquetada, con un archivo por cada peso del tema | **No cumple** → H4 | `pubspec.yaml:86` tiene `# fonts:` comentado; no hay archivos `.ttf/.otf`. Pesos usados en `lib/`: `w700` ×21, `w800` ×19, `w900` ×2, `w600` ×1, `w500` ×1 (más `w400` por defecto). La app usa la fuente del sistema de cada teléfono. |
| 8 | La fuente se aplica desde el tema, no en cada `Text` | **Cumple** (con observación H6) | `fontFamily` / `GoogleFonts` → 0 coincidencias. El `textTheme` se arma una sola vez en `tema/tema_app.dart` (`construirTema`). Observación: hay 7 `TextStyle(...)` sueltos (p. ej. `pantalla_inicio_controlador.dart:278` `const TextStyle(fontWeight: FontWeight.w700)`) y 23 líneas que fijan `FontWeight` en 14 pantallas. |
| 9 | Los textos visibles (incluidos tooltip y semanticLabel) están en ARB | **No cumple** → H1 | No hay archivos `.arb` ni `l10n.yaml`. `python tool/contar_textos.py` cuenta **304 textos** escritos en el código (tabla de la sección 3), de ellos 6 `tooltip:` (p. ej. `pantalla_login.dart:152`, `pantalla_saldo.dart:333`). `semanticLabel:` → 0 (no hay etiquetas de accesibilidad propias). |
| 10 | Los textos con números usan plural; fechas y montos usan el formato del idioma | **No cumple** → H3 | Sin plural: `pantalla_parqueo_rechazado.dart:266` `'${tramo.capacidadCajones} cajones'` (muestra «1 cajones»); `pantalla_novedades.dart:80` y `pantalla_resultado_verificacion.dart:339` `'… min excedidos'`. Fechas a mano: `util/formato.dart:20` lista `_meses` en español, `:44` `'Hoy, $hora'`. Montos a mano: `util/formato.dart:75` `formatoMoneda` arma `'$signo\$${…}.${…}'`. |
| 11 | `MaterialApp` tiene delegados de localización e idiomas soportados, español primero | **Cumple** (con observación) | `main.dart:45` `localizationsDelegates: GlobalMaterialLocalizations.delegates`; `main.dart:40-43` `supportedLocales: [Locale('es','EC'), Locale('es'), Locale('en')]`. Observación: `main.dart:39` fuerza `locale: const Locale('es','EC')`, por eso la app no cambia aunque el teléfono esté en inglés, y falta el delegado propio de la app (`AppLocalizations.delegate`). Se corrige en H1. |
| 12 | El ícono de la app no es el ícono por defecto de Flutter | **No cumple** → H2 | `Get-FileHash android\app\src\main\res\mipmap-mdpi\ic_launcher.png -Algorithm MD5` → `6270344430679711B81476E29878CAA7`, idéntico a `C:\src\flutter\packages\flutter_tools\templates\app\android.tmpl\app\src\main\res\mipmap-mdpi\ic_launcher.png`. Los 5 `mipmap-*` vienen del «Primer commit» (`758a1a1`, 30/11/2026); `web/icons/` también es el de plantilla. |

Resumen: **3 cumplen (2, 8, 11), 5 no cumplen (6, 7, 9, 10, 12), 4 no aplican hoy (1, 3, 4, 5).**

## 3. Textos escritos en los widgets, por pantalla

Salida de `python tool/contar_textos.py` (literales visibles; los literales unidos `'a' 'b'` cuentan como uno; se excluyen claves JSON, códigos del contrato como `ACTIVO`, ejemplos de formato como `ABC-1234` y mensajes de `assert`). Es un **piso**: los textos dentro de un `${a ? 'x' : 'y'}` no se cuentan.

| Responsable | Archivo | Textos |
| :--- | :--- | --: |
| Anderson | `pantallas/controlador/pantalla_resultado_verificacion.dart` | 26 |
| Carlo | `pantallas/conductor/pantalla_saldo.dart` | 24 |
| Héctor | `pantallas/conductor/pantalla_iniciar_parqueo.dart` | 23 |
| Anderson | `pantallas/conductor/pantalla_vincular_vehiculo.dart` | 22 |
| Carlo | `pantallas/conductor/pantalla_mi_parqueo.dart` | 20 |
| Carlo | `pantallas/conductor/pantalla_parqueo_rechazado.dart` | 20 |
| Héctor | `pantallas/conductor/pantalla_inicio_conductor.dart` | 17 |
| Héctor | `pantallas/auth/pantalla_login.dart` | 17 |
| Héctor | `pantallas/auth/pantalla_registro.dart` | 15 |
| Anderson | `pantallas/controlador/pantalla_inicio_controlador.dart` | 15 |
| Carlo | `pantallas/conductor/pantalla_confirmar_parqueo.dart` | 14 |
| Anderson | `pantallas/controlador/pantalla_busqueda_manual.dart` | 14 |
| Héctor | `pantallas/auth/dialogo_recuperacion.dart` | 11 |
| Anderson | `pantallas/conductor/pantalla_mis_vehiculos.dart` | 11 |
| Héctor | `pantallas/conductor/shell_conductor.dart` | 6 |
| Anderson | `pantallas/controlador/pantalla_novedades.dart` | 4 |
| Anderson | `pantallas/controlador/shell_controlador.dart` | 4 |
| Héctor | `pantallas/pantalla_perfil.dart` | 4 |
| Héctor | `pantallas/pantalla_puerta.dart` | 2 |
| | **Subtotal pantallas** | **269** |
| Anderson | `servicios/lector_nfc.dart` (7), `servicios/ubicacion.dart` (2), `modelos/estado_simert.dart` (4), `widgets/selector_tema.dart` (2), `widgets/vista_asincrona.dart` (1) | 16 |
| Carlo | `modelos/billetera.dart` (5), `util/formato.dart` (4), `datos/api/error_api.dart` (5) | 14 |
| Héctor | `main.dart` (1), `estado/proveedores.dart` (1), `tema/notificador_tema.dart` (3) | 5 |
| | **Total** | **304** |

Por integrante: Anderson 112 · Héctor 100 (+ la configuración de l10n) · Carlo 92.

## 4. Tabla de hallazgos

| ID | Ítem | Evidencia | Causa | Corrección concreta (archivo y cambio) | Prioridad | Responsable |
| :-: | :-: | :--- | :--- | :--- | :-: | :--- |
| **H1** | 9, 11 | 304 textos en el código, 0 `.arb` (sección 3). `main.dart:39` fuerza `es_EC`. | La app se escribió solo en español sin capa de localización; el idioma quedó fijo en `main.dart`. | **Infraestructura (Héctor):** crear `mobile_app/l10n.yaml` con `arb-dir: lib/l10n`, `template-arb-file: app_es.arb`, `output-localization-file: app_localizations.dart`; en `pubspec.yaml` agregar `intl: any` en `dependencies` y `generate: true` bajo `flutter:`; crear `lib/l10n/app_es.arb` y `lib/l10n/app_en.arb`; en `main.dart` cambiar la línea 45 por `localizationsDelegates: AppLocalizations.localizationsDelegates`, la 40 por `supportedLocales: AppLocalizations.supportedLocales` y borrar la 39 (`locale:`). Importar `import 'l10n/app_localizations.dart';` (**no** `package:flutter_gen`, que Flutter retiró en 3.32). **Pantallas (cada uno):** reemplazar cada literal, p. ej. `pantalla_login.dart:185` `const Text('Ingresar')` → `Text(AppLocalizations.of(context)!.loginIngresar)` con `"loginIngresar": "Ingresar"` en `app_es.arb`. | **Alta**: impide escalar; la app solo puede existir en español y cambiar un texto exige buscarlo en el código. | Héctor (infraestructura + sus pantallas); Héctor, Carlo y Anderson (sus pantallas) |
| **H2** | 12 | MD5 del `ic_launcher.png` igual al de la plantilla de Flutter (ítem 12). | Se usó el proyecto de `flutter create` y nunca se cambió el ícono. | Agregar `flutter_launcher_icons` en `dev_dependencies`; crear `mobile_app/icono/icono_simert.png` (1024×1024, fondo `#004B87`, ícono P blanco) **fuera de `assets/`** para no empaquetarlo; en `pubspec.yaml` agregar el bloque `flutter_launcher_icons:` con `android: true`, `image_path: icono/icono_simert.png`, `adaptive_icon_background: "#004B87"`, `adaptive_icon_foreground: icono/icono_simert_frente.png`, `web: {generate: true}`; ejecutar `dart run flutter_launcher_icons`. Esto reescribe `android/app/src/main/res/mipmap-*` y `web/icons/`. | **Alta**: rompe algo visible; es lo primero que ve el conductor en su teléfono y no identifica al Municipio. | Héctor |
| **H3** | 10 | `pantalla_parqueo_rechazado.dart:266` («1 cajones»), `pantalla_novedades.dart:80`, `pantalla_resultado_verificacion.dart:84` y `:339`; `util/formato.dart:20`, `:44`, `:75`. | Los textos con número se arman con interpolación y los formatos de fecha y dinero se escribieron a mano en español. | En `app_es.arb`: `"tramoCajones": "{n, plural, =1{1 cajón} other{{n} cajones}}"`, `"minutosExcedidos": "{n, plural, =1{1 min excedido} other{{n} min excedidos}}"`. En `util/formato.dart`: `formatoMoneda` usa `NumberFormat.simpleCurrency(locale: locale, name: 'USD').format(centavos / 100)`; `formatoFechaCorta` usa `DateFormat.MMMd(locale).add_Hm()` y borra la lista `_meses` (líneas 20-33); «Hoy/Ayer» pasan a `app_es.arb`. | **Media**: degrada la calidad (error gramatical visible) pero no bloquea el uso. | Carlo (`formato.dart` y sus pantallas); Anderson (novedades y resultado) |
| **H4** | 7 | `pubspec.yaml:86` `# fonts:` comentado; 0 archivos `.ttf`; el tema usa 6 pesos (400–900). | Se confió en la fuente del sistema; cada marca de teléfono (Samsung, Xiaomi) muestra otra tipografía y los pesos 800/900 se ven distintos o sintetizados. | Crear `mobile_app/assets/fuentes/` con `Inter-Regular.ttf`, `Inter-Medium.ttf`, `Inter-Bold.ttf` (OFL). En `pubspec.yaml`: `fonts: - family: Simert` con `- asset: assets/fuentes/Inter-Regular.ttf` + `weight: 400`, `Inter-Medium.ttf` + `weight: 500`, `Inter-Bold.ttf` + `weight: 700` (**cada archivo con su `weight`**). En `tema/tema_app.dart` (`construirTema`): `ThemeData(colorScheme: esquema, useMaterial3: true, fontFamily: 'Simert')`. Junto con H5 se reducen los pesos a 3 para no sumar 6 archivos al APK. | **Media**: degrada la calidad visual entre dispositivos. | Héctor |
| **H5** | 7, 8 | 23 líneas con `FontWeight.w500…w900` en 14 archivos de pantallas y widgets (`Select-String -Pattern "FontWeight\.w(500\|600\|800\|900)"`). | Cada pantalla ajusta el peso en vez de pedir un estilo del `textTheme`. | En `tema_app.dart` fijar los pesos en el `textTheme` (`displaySmall`/`headlineSmall`/`titleLarge` → `w700`, `labelLarge` → `w500`) y en las pantallas cambiar `.copyWith(fontWeight: FontWeight.w800)` por el estilo del tema sin `fontWeight`. `w800` y `w900` pasan a `w700`. | **Baja**: orden y mantenimiento. | Cada uno en sus pantallas (Héctor coordina el tema) |
| **H6** | 8 | `pantalla_inicio_controlador.dart:278` `const TextStyle(fontWeight: FontWeight.w700)`; otros 6 `TextStyle(color: …)` (p. ej. `pantalla_registro.dart:152`). | Estilos creados a mano en vez de partir de `Theme.of(context).textTheme`. | Reemplazar por `textos.bodyMedium?.copyWith(color: esquema.error)` y `textos.titleSmall`. | **Baja** | Anderson (`pantalla_inicio_controlador.dart`, `pantalla_busqueda_manual.dart`, `pantalla_resultado_verificacion.dart`, `pantalla_vincular_vehiculo.dart`), Héctor (`pantalla_registro.dart`, `dialogo_recuperacion.dart`) |
| **H7** | 1, 2, 5 | Al hacer H2 y H4 aparecerán los primeros assets (fuentes y, si se agrega, el logotipo del login). | — (preventivo) | Crear `lib/recursos/recursos_app.dart` con `abstract final class RecursosApp { static const String logo = 'assets/imagenes/logo.png'; }`; declarar en `pubspec.yaml` `assets: - assets/imagenes/` (con `2.0x/` y `3.0x/`); probar el logo en claro y oscuro. | **Baja** | Héctor |
| **H8** | 6 | `pubspec.yaml:38` `cupertino_icons: ^1.0.8`; `CupertinoIcons.ttf` de 116 KB comprimidos dentro del APK; 0 usos de `CupertinoIcons` en `lib/`. | Dependencia que deja la plantilla de `flutter create`; como ningún widget usa esos íconos, el *tree-shaking* de íconos no la reduce y se empaqueta completa. | Borrar la línea 38 de `pubspec.yaml` (`cupertino_icons: ^1.0.8`) y el comentario de las líneas 36-37; `flutter pub get`. Medido: ver sección 5. | **Baja**: un asset sin uso; no rompe nada visible. | Héctor |

## 5. Tamaño de la app (`flutter build apk --analyze-size`)

Comando (modo release, no depuración), en `mobile_app/`:

```powershell
flutter build apk --release --analyze-size --target-platform android-arm64
```

> Medido el 10/12/2026 en la PC de Héctor con Flutter 3.47.7 / Dart 3.13.5. Como `pubspec.yaml:22` pide `sdk: ^3.13.7` (Flutter 3.47.9 del equipo), para compilar se bajó la restricción a `^3.13.5` **solo en local y sin commit**. Antes de entregar, conviene repetir la medición con Flutter 3.47.9; el tamaño no debería cambiar de forma apreciable.

Resumen copiado de la salida:

```text
√ Built build\app\outputs\flutter-apk\app-release.apk (18.7MB)
app-release.apk (total compressed)                                         19 MB
  META-INF/
    androidx                                                                3 KB
  assets/
    flutter_assets                                                        234 KB
  classes.dex                                                             402 KB
  lib/
    arm64-v8a                                                              18 MB
    Dart AOT symbols accounted decompressed size                            6 MB
      package:flutter                                                       3 MB
      package:simert_movil                                                242 KB
      package:flutter_localizations                                       197 KB
      package:riverpod                                                    113 KB
      package:intl                                                         76 KB
      package:dio                                                          58 KB
      package:nfc_manager                                                  39 KB
      (…)
    armeabi-v7a                                                            80 KB
    x86_64                                                                115 KB
  resources.arsc                                                          135 KB
Font asset "MaterialIcons-Regular.otf" was tree-shaken, reducing it from 1645184 to 8972 bytes (99.5% reduction).
```

Contenido de `assets/flutter_assets` (listado del `.apk`, bytes comprimidos):

| Archivo | Comprimido | Observación |
| :--- | --: | :--- |
| `packages/cupertino_icons/assets/CupertinoIcons.ttf` | 115 944 | **Sin uso** (H8) |
| `NOTICES.Z` | 104 382 | Licencias, obligatorio |
| `shaders/ink_sparkle.frag` (×2) y `stretch_effect.frag` | 14 053 | Material 3 |
| `fonts/MaterialIcons-Regular.otf` | 5 309 | Ya recortado por *tree-shaking* |
| Manifiestos | ~400 | |
| **Total** | **239 948 (234 KB)** | 1,2 % del APK |

**Interpretación.** El APK pesa 18,7 MB y casi todo es código nativo: `libflutter.so` (11,7 MB, el motor) y `libapp.so` (6,6 MB, el código Dart compilado, del que nuestro paquete `simert_movil` es solo 242 KB). Los assets son 234 KB, y la mitad es una fuente de íconos que la app no usa.

**Mejoras medidas** (se compiló otra vez cada variante):

| Variante | Tamaño del APK | Cambio |
| :--- | --: | :--- |
| APK universal (`flutter build apk --release`, 3 ABI) | 55 582 100 B (53,0 MB) | referencia de lo que se instalaría si se reparte un solo APK |
| APK arm64 (medición base) | 19 611 746 B (18,7 MB) | −65 % frente al universal |
| APK arm64 **sin `cupertino_icons`** (H8) | 19 495 472 B (18,6 MB) | **−116 274 B**; `flutter_assets` baja de 234 KB a 121 KB (**−48 %**) |

Propuesta concreta: (1) aplicar H8 (borrar `cupertino_icons`), ahorro medido de 116 KB; (2) distribuir como App Bundle (`flutter build appbundle`) o con `--split-per-abi`, para que cada teléfono descargue ~18,7 MB y no 53 MB; (3) en H4 empaquetar solo 3 pesos de la fuente (400, 500, 700) y no 6, y volver a medir para que la fuente no se coma lo ganado en (1).

## 6. Indicador de escalabilidad

Número de archivos que hay que tocar a mano para cada cambio.

| Cambio | Hoy | Archivos hoy | Después de las correcciones | Archivos después |
| :--- | :-: | :--- | :-: | :--- |
| (a) Logotipo | **12** | `widgets/navegacion_adaptable.dart` (ícono de la barra), `pantalla_login.dart` (marca del login), 5 `android/.../mipmap-*/ic_launcher.png`, 5 `web/` (`favicon.png` + 4 `icons/Icon-*.png`) | **4** (0 de código) | `icono/icono_simert.png` (fuente del ícono, regenera los 10 PNG con `dart run flutter_launcher_icons`) y `assets/imagenes/logo.png` con sus variantes `2.0x/` y `3.0x/`; la ruta vive solo en `lib/recursos/recursos_app.dart` (H2, H7) |
| (b) Tipografía | **16** | `pubspec.yaml`, `tema/tema_app.dart` y los 14 archivos de pantallas y widgets que fijan `FontWeight` (H5) | **4** (0 de código) | `pubspec.yaml` (rutas de la familia `Simert`) y los 3 `.ttf` de `assets/fuentes/`; el tema usa `fontFamily: 'Simert'` y los pesos salen del `textTheme` (H4, H5) |
| (c) Texto del botón principal «Iniciar parqueo» | **2** (y no se puede traducir) | `pantalla_inicio_conductor.dart:94` (botón) y `pantalla_iniciar_parqueo.dart:91` (título de la pantalla a la que lleva) | **1** por idioma | `lib/l10n/app_es.arb` (clave `iniciarParqueo`; `app_en.arb` para inglés) (H1) |
| **Total** | **30** | | **9** | **−70 %**, y ningún cambio de marca, fuente o texto exige tocar código Dart |

## 7. Correcciones de prioridad alta en la GPE S7 (jueves)

Cada integrante aplica H1 (textos al ARB) sobre su propia pantalla. La infraestructura de H1 la deja lista Héctor **antes** del jueves para que los demás puedan trabajar en paralelo, cada uno en su rama `feat/gpe-s7-<pantalla>`.

| Integrante | Corrección alta en la GPE | Pantalla | Textos a migrar | Hecho cuando… |
| :--- | :--- | :--- | --: | :--- |
| Héctor | H1 infraestructura (`l10n.yaml`, `app_es.arb`, `app_en.arb`, `main.dart:39-45`) + H1 en su pantalla | `pantallas/auth/pantalla_login.dart` | 17 | `flutter gen-l10n` genera `lib/l10n/app_localizations.dart`; con el teléfono en inglés el login cambia de idioma |
| Héctor | H1 en su segunda pantalla (incluye el botón principal «Iniciar parqueo») | `pantallas/conductor/pantalla_inicio_conductor.dart` | 17 | `python tool/contar_textos.py` muestra 0 en ese archivo |
| Carlo | H1 en su pantalla | `pantallas/conductor/pantalla_saldo.dart` | 24 | 0 textos en el archivo (los montos con `NumberFormat` quedan para H3) |
| Anderson | H1 en su pantalla (incluye el plural de «min excedidos», adelanta H3) | `pantallas/controlador/pantalla_resultado_verificacion.dart` | 26 | 0 textos en el archivo y plural ICU en el ARB |

H2 (ícono, Héctor) es alta pero no es una pantalla: se hace en la misma semana, fuera de la GPE. Las demás pantallas de cada integrante (sección 1) se migran en el Sprint 2 con la tarea del tablero que se abra para esto.

## 8. Avance aplicado el 10/12/2026 (rama `feat/gpe-s7-l10n`)

Las correcciones de la GPE de los tres integrantes se adelantaron en la rama `feat/gpe-s7-l10n`, con un commit por pantalla para que cada uno pueda revisar y explicar el suyo el jueves:

| Commit | Qué cambia | Responsable |
| :--- | :--- | :--- |
| `feat(TS-04): monta la localización con ARB` | `l10n.yaml`, `lib/l10n/app_es.arb` (plantilla) y `app_en.arb`; `pubspec.yaml` con `intl` y `generate: true`; `main.dart` usa `AppLocalizations.localizationsDelegates` / `supportedLocales` y **ya no fija** `locale: es_EC`; `test/localizacion_test.dart` | Héctor |
| `… textos del inicio del conductor` | `pantalla_inicio_conductor.dart` 17 → 0 textos; el título de `pantalla_iniciar_parqueo.dart` usa la misma clave `iniciarParqueo` | Héctor |
| `… textos del login` | `pantalla_login.dart` 17 → 0 textos (18 claves `login*`, incluido el tooltip Mostrar/Ocultar) | Héctor |
| `… textos de la pantalla de saldo` | `pantalla_saldo.dart` 24 → 0 textos | Carlo |
| `… resultado de verificación con plurales` | `pantalla_resultado_verificacion.dart` 26 → 0 textos; plural ICU en «Queda 1 min / Quedan N min» y «N min excedidos» | Anderson |

Resultados medidos:

- `python tool/contar_textos.py`: **304 → 218** textos en el código (−86). Faltan las demás pantallas de la sección 1.
- Indicador (c), botón principal: **2 → 1** archivo (`lib/l10n/app_es.arb`, clave `iniciarParqueo`), ya cumplido.
- `flutter analyze`: sin observaciones. `flutter test`: 42 pruebas en verde, incluidas las nuevas de inglés, plural e idioma no soportado (cae al español).

## 9. Cómo repetir las mediciones

```powershell
cd mobile_app
python tool/contar_textos.py            # conteo por archivo
python tool/contar_textos.py --detalle  # cada texto con archivo:línea
Select-String -Path (Get-ChildItem -Recurse lib -Filter *.dart) -Pattern "assets/"
Get-FileHash android\app\src\main\res\mipmap-mdpi\ic_launcher.png -Algorithm MD5
flutter build apk --release --analyze-size --target-platform android-arm64
```

## 10. Pendiente que solo el grupo puede aportar

- ✓ Login en **modo claro y oscuro**, teléfono de Héctor (12/12/2026): la marca se lee en los dos modos (ítem 5). Están en el PDF de la entrega.
- Pendiente: login e inicio del conductor con el teléfono en **inglés**, instalando la app compilada desde `feat/gpe-s7-l10n` (ítems 9 y 11). El mensaje «No hay conexión…» seguirá en español porque `datos/api/error_api.dart` aún no está en el ARB, y eso también es evidencia.
- Pendiente: el **ícono por defecto** en el lanzador del teléfono (ítem 12).
