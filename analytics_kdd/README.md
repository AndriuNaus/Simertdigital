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
