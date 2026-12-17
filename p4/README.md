# Grupo 4 · Proyecto 4: hospitalización por dengue en Colombia

`notebook_final.ipynb` genera todas las cifras y figuras del artículo: `Pipeline`, validación cruzada estratificada (K = 5), `GridSearchCV`, `RandomizedSearchCV`, análisis de errores y de equidad.

## Contenido

| Archivo | Descripción |
|---|---|
| `notebook_final.ipynb` | Código completo, ya ejecutado |
| `requirements.txt` | Dependencias |
| `datos/dengue_consolidado.parquet` | 581,071 casos del Sivigila (INS), 2022-2025 |

En el repositorio, los datos están en `../datos/procesados/`; el notebook busca en ambas rutas.

## Cómo reproducir

Requiere Python 3.11 o superior y unos 8 GB de RAM libres.

```bash
python -m venv .venv
source .venv/bin/activate          # Windows: .\.venv\Scripts\Activate.ps1
pip install -r requirements.txt
jupyter notebook notebook_final.ipynb
```

Luego, *Run All*. El notebook crea la carpeta `figuras/` y el archivo `resultados.json`.

- **Tiempo:** cerca de 1 h 50 min con 12 hilos, casi todo en la búsqueda de hiperparámetros.
- **Prueba rápida:** con `FRACCION = 0.05` en la primera celda de código corre completo en unos minutos. Las cifras serán distintas a las del artículo.
- **Poca memoria:** bajar `HILOS_RF`.

Todas las particiones, modelos y búsquedas usan `random_state=42`.

## Resultado principal

HistGradientBoosting: ROC-AUC de 0.763 ± 0.002 en validación cruzada y 0.760 en prueba.
