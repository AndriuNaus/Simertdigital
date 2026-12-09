# database/ — Esquema PostgreSQL 16 + PostGIS 3.4 (TS-03)

Implementa `docs/MODELO_DATOS.md`: 16 tablas, enums, índices GIST y únicos
parciales, funciones de dominio y semillas de Loja.

| Archivo | Contenido |
| :--- | :--- |
| `migrations/0001`–`0009` | Extensiones, enums, catálogo, usuarios/NFC, billetera, parqueo, soporte, semillas y fiscalización. |
| `seeds/tramos.geojson` | Los 11 tramos de la calle 18 de Noviembre (para QGIS, geojson.io o el dashboard TS-13). |
| `aplicar_migraciones.sh` | Aplica las migraciones en orden, cada una en su transacción y parando en el primer error. |
| `pruebas/verificar_esquema.sql` | 37 comprobaciones de las reglas de negocio; termina en `ROLLBACK`. |

## Uso

```bash
docker compose up -d db          # la primera vez aplica las migraciones sola
docker compose exec -T db psql -U simert -d simert -v ON_ERROR_STOP=1 < database/pruebas/verificar_esquema.sql
```

Las migraciones solo corren al **crear** el volumen. Si ya tenías `datos_db`
de TS-05, recréalo (borra los datos locales):

```bash
docker compose down -v && docker compose up -d db
```

Contra otra base (requiere `psql` local):

```bash
DATABASE_URL=postgresql://simert:clave@localhost:5432/simert ./database/aplicar_migraciones.sh
```

## Funciones para el backend (TS-06 / TS-10)

| Función | Uso |
| :--- | :--- |
| `liquidar_sesion(sesion, fin)` | Devuelve `monto_cobrado_centavos` y `reembolso_centavos` al finalizar. |
| `estado_fiscal(sesion, ahora)` | `ACTIVO`, `EN_GRACIA`, `VENCIDO` o `SIN_SESION`, con la gracia de la zona. |
| `sugerir_infraccion(minutos)` | Sanción, cepo y grúa según la Ordenanza 050-2022. |

## Pendiente de validar

- **`capacidad_cajones` es una estimación** por longitud (una acera, 70 % útil,
  6 m por cajón). Reemplazar con el conteo real del dataset KDD (TS-01).
- **Ejes de los tramos** tomados de OpenStreetMap (© colaboradores de
  OpenStreetMap, ODbL): de Imbabura a Celica, 11 cuadras. Ramón Pinto y Juan
  José Peña son calles **paralelas** a la 18 de Noviembre, así que no pueden ser
  los extremos del tramo como decían los documentos; confirmar los límites con
  el levantamiento del dataset y ajustar en las pruebas de campo (TS-15).
