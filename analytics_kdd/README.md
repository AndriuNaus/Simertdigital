# analytics_kdd — Pipeline KDD del SIMERT (calle 18 de Noviembre)

Pipeline de minería de datos del proyecto (TS-01): limpieza, análisis
exploratorio y codificación de las **3,157 observaciones** del levantamiento de
la calle 18 de Noviembre, para dejar la matriz que consumen los modelos y el
dashboard (TS-12 y TS-13).

## Contenido

| Archivo | Qué es |
| :--- | :--- |
| `proyecto_kdd_simert.ipynb` | Notebook del pipeline (una sola celda, de punta a punta). |
| `dataset_preprocesado_ml.csv` | Salida lista para modelos: **3,157 × 86** columnas codificadas (`num__` y `cat__`), sin nulos ni infinitos. |
| `sintetico.py` | Generador de datos sintéticos calibrado (**TS-09**). |
| `tests/test_sintetico.py` | Pruebas de calibración del generador contra el dataset real. |

## Cómo correrlo

```bash
python -m venv .venv && source .venv/bin/activate
pip install -r requirements.txt
jupyter lab proyecto_kdd_simert.ipynb
```

El notebook lee `18N PARA R.csv` desde su propio directorio. Ese archivo es el
levantamiento en crudo y **no se versiona**: contiene identificadores y datos
personales (sexo aparente, grupo etario, acompañantes). Se solicita al
Municipio o a la Dirección de Tránsito. Sin él se puede trabajar con
`dataset_preprocesado_ml.csv`, que ya es la salida del pipeline.

Salidas que produce el notebook:

- `dataset_limpio_proyecto.csv` — registros limpios, sin columnas descartadas.
- `dataset_preprocesado_ml.csv` — matriz codificada (el archivo versionado).

## Decisiones del pipeline

- **Columnas descartadas:** `ID`, `CALLE PRINCIPAL`, `SENALIZACION`,
  `SEXO APARENTE`, `GRUPO ETARIO`, `ACOMPANANTES` y los conteos de
  acompañantes. Son irrelevantes para el cobro y reducen datos personales.
- **`HORA` (0–23):** se extrae de `HORA INICIO` antes de descartar las horas
  en texto, para el análisis de demanda por franja.
- **`SUPERIOR_60_MIN`:** variable objetivo derivada de
  `DURACION TOTAL (MIN) > 60`, marcador de sobreestadía.
- **Preprocesamiento:** imputación por mediana (numéricas) y moda
  (categóricas), escalado estándar y `OneHotEncoder(handle_unknown="ignore")`.
  No se recortan las duraciones reales, aunque sean colas largas.
- **Foco SIMERT:** el resumen ejecutivo compara duración y uso de tarjeta solo
  en maniobras `PERMITIDA`, que es donde aplica la Ordenanza 050-2022.

## Siguiente

- TS-09: generador de datos sintéticos calibrado con estas distribuciones.
- TS-12: modelos de ocupación (Random Forest / XGBoost) sobre esta matriz.

## Datos sintéticos (TS-09)

```bash
python -m analytics_kdd.sintetico --eventos 50000 --dias 365 --semilla 42
pytest analytics_kdd/tests -q
```

Genera `dataset_sintetico.csv` (50,000 eventos, unos 7.6 MB) y muestra un
resumen que compara la distribución sintética con la real. El archivo no se
versiona porque se regenera en 3 segundos con la semilla fija; el generador y
las pruebas sí están en el repositorio.

**Cómo calibra.** Cada evento sintético es una observación real completa
elegida al azar (*bootstrap* por filas), así que conserva las correlaciones del
levantamiento: el uso de tarjeta SIMERT solo aparece en maniobras permitidas
(las 274 observaciones con tarjeta son `PERMITIDA`), las de doble fila nunca la
usan, y la ocupación viene con el mismo tramo y la misma hora. Lo único que se
inventa es la fecha exacta: se respeta el día de la semana observado y se
sortea una fecha de ese día dentro del rango pedido.

**Columnas numéricas.** El CSV de entrada trae `TRAMO NRO`, `HORA` y
`DURACION TOTAL (MIN)` estandarizadas. `ESCALADO` invierte esa transformación
con los parámetros recuperados al ajustar los valores a la rejilla de enteros:
horas 7–19, tramos 1–11, duración mediana 3 min y media 14.9 min. El ajuste
cuadra con `SUPERIOR_60_MIN`: el 6 % de los registros supera los 60 minutos.

**Salida.** `id_evento`, `fecha_hora` (hora local de Loja, `-05:00`), `hora`,
`dia_semana`, `tramo`, `tramo_nombre`, `duracion_min`, `tipo_maniobra`,
`uso_tarjeta_simert`, `vehiculo`, `motivo`, `nivel_ocupacion`,
`flujo_vehicular`, `clima` y `control_municipal`.

**Pruebas.** Comparan media y mediana de duración (±10 %), porcentaje de
estadías sobre 60 min (±1 punto), perfil horario (coseno > 0.98), proporción de
tarjeta/maneobras/control y lluvia (±2 puntos), reparto de días y tramos
(±3 puntos), rango de fechas, ausencia de nulos y determinismo por semilla.
