#set document(title: "Predicción de la hospitalización por dengue en Colombia", author: "Grupo 4")
#set page(paper: "us-letter", margin: (x: 1.6cm, top: 1.8cm, bottom: 1.9cm), columns: 2, numbering: "1")
#set columns(gutter: 0.65cm)
#set text(font: "STIX Two Text", size: 10pt, lang: "es", region: "co")
#set par(justify: true, leading: 0.55em, spacing: 0.75em, first-line-indent: 1em)
#set heading(numbering: "1.1")
#show heading.where(level: 1): it => block(above: 1.25em, below: 0.7em, text(11.5pt, weight: "bold", it))
#show heading.where(level: 2): it => block(above: 1em, below: 0.6em, text(10pt, weight: "bold", style: "italic", it))
#set figure(placement: auto)
#set figure.caption(separator: [. ])
#show figure.caption: it => block(width: 100%, align(left, text(8.5pt, it)))
#show figure.where(kind: table): set figure.caption(position: top)
#show figure.where(kind: table): set text(8pt)
#show table.cell: set par(justify: false, leading: 0.45em, first-line-indent: 0pt)
#set table(stroke: none, inset: (x: 3.5pt, y: 2.8pt))
#show raw: set text(font: "DejaVu Sans Mono", size: 0.86em)
#show link: set text(fill: rgb("#12355b"))
#let regla = table.hline(stroke: 0.7pt)
#let fina = table.hline(stroke: 0.35pt)

#place(top + center, scope: "parent", float: true, clearance: 1.2em)[
  #set par(first-line-indent: 0pt, justify: false)
  #text(17pt, weight: "bold")[Predicción de la hospitalización por dengue en Colombia: \ desempeño, límites territoriales y equidad de un modelo \ entrenado con datos de vigilancia]
  #v(0.5em)
  #text(10.5pt)[Gustavo Restrepo Muñoz (2380618), Santiago Velásquez Bedoya (2380378), Nicolás Chaparro (2380530), \ Santiago Hernández Aguado (2380367), Felipe Ortiz Calan (2380642)]
  #v(0.1em)
  #text(9.5pt, style: "italic")[Introducción a la ciencia de los datos, Universidad del Valle, Cali, Colombia. Diciembre de 2026]
  #v(0.7em)
  #block(width: 88%)[
    #set align(left)
    #set par(justify: true)
    #set text(9.5pt)
    *Resumen.* El dengue presiona cada año los servicios de salud de Colombia, y anticipar qué pacientes serán hospitalizados ayudaría a priorizar seguimiento y recursos. Este trabajo evalúa qué tan bien puede predecirse la hospitalización con la información administrativa disponible al notificar un caso, y si el desempeño es equitativo entre grupos de población. Se usaron 581,071 registros del Sivigila de 2022 a 2025, de los cuales el 38.4% corresponde a pacientes hospitalizados. Siguiendo CRISP-DM, se compararon Regresión Logística, Árbol de Decisión, Random Forest y HistGradientBoosting. Todo el preprocesamiento se ajustó dentro de un _Pipeline_, con validación cruzada estratificada de cinco particiones y búsqueda de hiperparámetros. HistGradientBoosting obtuvo el mayor ROC-AUC (0.763 ± 0.002), en empate práctico con Random Forest, y lo confirmó en un conjunto de prueba reservado (0.760). El desempeño depende sobre todo del territorio: baja a 0.613 en municipios no vistos y a 0.721 al predecir 2025 con datos de años anteriores. Con un umbral único, el modelo detecta al 85% de los hospitalizados del régimen subsidiado y al 68% de los del contributivo; un umbral por régimen reduce esa brecha de 16.7 a 3.1 puntos. Se concluye que el modelo sirve para apoyar la priorización dentro de territorios conocidos, pero no para decidir sobre pacientes individuales.

    #v(0.2em)
    *Palabras clave:* dengue, hospitalización, vigilancia epidemiológica, validación cruzada, _gradient boosting_, equidad algorítmica.
  ]
]

= Introducción

El dengue es una de las infecciones transmitidas por mosquitos de mayor carga en el mundo: se estiman 390 millones de infecciones al año, de las cuales unos 96 millones tienen manifestaciones clínicas @bhatt. En Colombia es endémico y aparece en brotes. En 2023, el Instituto Nacional de Salud (INS) analizó 128,132 casos y reportó que el 45.5% fue hospitalizado @ins. Durante un brote, esa demanda compite por camas, personal y pruebas diagnósticas que no crecen al mismo ritmo.

Las secretarías de salud reciben cada caso a través del Sistema Nacional de Vigilancia en Salud Pública (Sivigila). Si con esa notificación pudiera estimarse qué pacientes tienen mayor probabilidad de ser hospitalizados, sería posible ordenar el seguimiento y planear la capacidad con anticipación. El mismo modelo, sin embargo, podría funcionar mejor para unos grupos que para otros y reproducir desigualdades de acceso. De ahí la pregunta de investigación:

#block(inset: (left: 1em, right: 0.6em, y: 0.2em))[
  #set par(first-line-indent: 0pt)
  _¿Qué tan bien puede anticiparse, con la información disponible al notificar un caso de dengue, si el paciente será hospitalizado, y es ese desempeño equitativo entre grupos de población?_
]

La respuesta interesa a las secretarías de salud, que priorizan recursos; a los hospitales, que planean su capacidad; y a quienes evalúan si un modelo de este tipo es suficientemente confiable para usarse.

Hay antecedentes en el país. Zhao et al. @zhao compararon Random Forest y redes neuronales para pronosticar el número de casos a escala nacional y departamental. Velasco et al. @velasco predijeron la hospitalización de 8,814 casos confirmados a partir de los síntomas, y Random Forest fue el clasificador con mayor exactitud. Este trabajo aborda una situación distinta: usa cientos de miles de casos de todo el país, pero *sin información clínica*, porque el conjunto de datos disponible no incluye síntomas ni signos de alarma.

El estudio cierra el ciclo iniciado en los proyectos anteriores del curso y aporta tres elementos nuevos: una evaluación con validación cruzada y búsqueda de hiperparámetros, una medición de cuánto se degrada el modelo fuera de los territorios y años conocidos, y un análisis de equidad con una medida de mitigación. El documento sigue las fases de CRISP-DM @crisp: comprensión del negocio (esta sección), comprensión de los datos (sección 2), preparación y modelado (sección 3), evaluación (sección 4) y despliegue (sección 5).

= Datos

== Fuente y estructura

Se usaron los microdatos de dengue del Sivigila @sivigila, consolidados en el primer proyecto del curso. El conjunto tiene 581,071 registros notificados entre 2022 y 2025, con 20 columnas y 1,046 municipios de ocurrencia (@tab-variables). La variable objetivo, `PAC_HOS`, indica si el paciente fue hospitalizado: 223,360 casos (38.4%) lo fueron, lo que da un problema de clasificación binaria con desbalance moderado.

#figure(
  caption: [Variables predictoras. Todas se registran al notificar el caso.],
  table(
    columns: (auto, 1fr, auto), align: (left, left, left),
    regla, [*Grupo*], [*Variables*], [*Tipo*], fina,
    [Tiempo], [Año y semana epidemiológica], [Numérica],
    [Persona], [Edad (años); sexo; pertenencia étnica; gestante; migrante; desplazado], [Numérica y categóricas],
    [Condición social], [Estrato (1 a 6); régimen de salud], [Ordinal y nominal],
    [Territorio], [Departamento (32 y «exterior»); municipio (1,046); área: cabecera, centro poblado o rural disperso], [Nominales],
    [Notificación], [Tipo de caso: probable, confirmado por laboratorio o por nexo epidemiológico], [Nominal],
    regla,
  ),
) <tab-variables>

La mediana de edad es de 17 años (rango intercuartílico de 9 a 32). El 82.3% de los casos ocurrió en cabeceras municipales, el 50.6% pertenece al régimen subsidiado y el 43.3% al contributivo. Los estratos 1 y 2 reúnen el 79.8% de los registros.

== Análisis exploratorio

*La epidemia no es estable en el tiempo.* El año 2024 concentra la mitad de los registros y alcanzó 8,821 casos en la semana 21, frente a un máximo de 1,729 en 2022 (@fig-semanas). La proporción de hospitalizados también cambia: 52.8% en 2022, 44.6% en 2023, 33.6% en 2024 y 36.8% en 2025. Esta deriva obliga a comprobar si un modelo entrenado con el pasado sirve para el año siguiente.

#figure(image("../figuras/fig1_semanas.png", width: 92%), caption: [Casos de dengue notificados por semana epidemiológica, 2022-2025.]) <fig-semanas>

*La edad importa, pero no de forma lineal.* La hospitalización es mayor en los extremos de la vida: 48.6% en menores de un año y 47.6% en personas de 70 años o más, frente a 30.9% entre los 30 y los 49 (@fig-edad). Hay además un pico intermedio en adolescentes (44.4%). Por eso la correlación entre edad y hospitalización es casi nula (Pearson −0.03; Spearman −0.04): estos coeficientes solo captan relaciones lineales o monótonas. El hallazgo llevó a permitir una relación no lineal con la edad también en el modelo lineal.

#figure(image("../figuras/fig2_edad.png", width: 92%), caption: [Porcentaje de casos hospitalizados por grupo de edad. La línea discontinua marca el promedio nacional.]) <fig-edad>

*El territorio es el factor que más separa los casos.* La proporción de hospitalizados va del 28% en Valle del Cauca y Antioquia al 81% en Cesar (@fig-dep). Entre los 209 municipios con 500 casos o más, el 10% inferior hospitaliza a menos del 15.2% y el 10% superior a más del 63.6%. Diferencias tan amplias difícilmente se deben solo a la gravedad de la enfermedad: también pueden reflejar la oferta de camas, los criterios de remisión y las prácticas de notificación de cada lugar.

#figure(image("../figuras/fig3_departamentos.png", width: 94%), caption: [Porcentaje de casos hospitalizados en los 17 departamentos con 10,000 registros o más.]) <fig-dep>

Entre las demás variables destacan la gestación (74.5% de hospitalización), el régimen de salud (43.6% en el subsidiado frente a 32.2% en el contributivo) y el estrato (41.9% en el 1 y 25.9% en el 4). El sexo casi no marca diferencia (38.5% en mujeres y 38.3% en hombres).

= Metodología

== Preparación de los datos

La preparación se dividió en dos etapas. La primera corrige codificación y unidades registro por registro. Como no calcula ningún estadístico, puede aplicarse antes de partir los datos:

- *Edad:* se llevó a años a partir de su unidad de medida, pues 8,580 registros venían en meses, días u horas. Las 21 edades superiores a 100 años se trataron como faltantes.
- *Estrato:* los valores vacíos y «SIN DATO» se reconocieron como faltantes (23,504 registros, 4.0%).
- *Semana:* se transformó en seno y coseno, para que la semana 52 y la 1 queden contiguas.
- *Variables excluidas:* el ajuste del caso y su estado final se registran después de la notificación. Incluirlos sería una fuga de información (_data leakage_) @kaufman.
- *Valores extremos:* los adultos mayores, atípicos según el criterio del rango intercuartílico, se conservaron porque son pacientes reales y se hospitalizan más.
- *Duplicados:* el 3.5% de las filas es idéntico a otra. Sin un identificador de paciente no puede saberse si son errores, así que se conservaron y se midió su efecto (sección 4.2).

La segunda etapa contiene todo lo que aprende de los datos y se ejecuta dentro de un `Pipeline` de scikit-learn @sklearn (@tab-pipeline). Así, en cada partición de la validación cruzada, las medianas, escalas, categorías y tasas se calculan solo con los datos de entrenamiento de esa partición.

#figure(
  caption: [Transformaciones dentro del `Pipeline` y su justificación.],
  table(
    columns: (auto, 1fr, 1.25fr), align: left,
    regla, [*Variable*], [*Transformación*], [*Justificación*], fina,
    [Año, semana], [Estandarización], [Escalas comparables para el modelo lineal],
    [Edad], [Mediana; estandarización o _splines_], [La mediana resiste extremos; los _splines_ captan la curva de la @fig-edad],
    [Estrato], [Moda, indicador de faltante y estandarización], [El orden es informativo, y el dato ausente puede serlo],
    [Categóricas], [_One-Hot_ (sin la primera categoría)], [No tienen un orden natural],
    [Municipio], [Tasa suavizada de hospitalización (_target encoding_)], [_One-Hot_ añadiría más de mil columnas],
    regla,
  ),
) <tab-pipeline>

El municipio requiere un cuidado especial. El _target encoding_ @micci reemplaza cada municipio por su tasa de hospitalización, suavizada hacia el promedio general cuando hay pocos casos. Como esa tasa se calcula con la variable objetivo, es la transformación con mayor riesgo de fuga. Por ello se aplicó dentro del `Pipeline` y con un ajuste cruzado interno de cinco particiones.

El desbalance se trató con pesos inversamente proporcionales a la frecuencia de cada clase (`class_weight="balanced"`). No se empleó SMOTE: el desbalance es moderado y casi todas las variables son categóricas, por lo que los casos sintéticos interpolados no representarían pacientes plausibles.

Al revisar el proyecto anterior se encontró además un error: los valores de estrato incluían espacios al final, el codificador no los reconocía y asignaba a todos el mismo código. La variable quedaba constante y no aportaba al modelo. En este trabajo se corrigió.

== Modelos

Se compararon cuatro modelos de tres familias:

+ *Regresión Logística* (lineal): es rápida e interpretable, y sirve como referencia.
+ *Árbol de Decisión:* capta interacciones y umbrales con reglas legibles.
+ *Random Forest* (ensamble por _bagging_) @breiman: promedia 150 árboles entrenados con muestras distintas, lo que reduce la varianza.
+ *HistGradientBoosting* (ensamble por _boosting_): construye árboles en secuencia, de modo que cada uno corrige los errores de los anteriores @friedman. Agrupa los valores en histogramas, lo que lo hace viable con cientos de miles de filas.

Los métodos basados en distancias o en núcleos, como KNN y SVM, se descartaron por su costo con este volumen de datos.

== Evaluación y búsqueda de hiperparámetros

Los datos se dividieron en 80% para desarrollo (464,856 registros) y 20% para prueba (116,215), con estratificación por la variable objetivo. *Toda la selección y la comparación de modelos se hizo con validación cruzada estratificada de cinco particiones (K = 5) sobre el conjunto de desarrollo*, con las mismas particiones para todos los modelos. El conjunto de prueba, que es el mismo del proyecto anterior, se reservó para confirmar el resultado. Se fijó `random_state=42` en particiones, modelos y búsquedas.

El criterio de selección fue el ROC-AUC, que mide la capacidad de ordenar los casos sin depender de un umbral. También se reportan exactitud, precisión, _Recall_ y F1. La más relevante para el uso previsto es el _Recall_ (proporción de hospitalizados que el modelo detecta), porque el error más costoso es pasar por alto a un paciente que termina hospitalizado.

La @tab-grilla resume las búsquedas. En los tres primeros modelos se recorrió la grilla completa con `GridSearchCV`. En HistGradientBoosting, donde interactúan cinco hiperparámetros, se evaluaron 25 combinaciones aleatorias con `RandomizedSearchCV`. En total fueron 57 combinaciones y 285 ajustes. Los rangos se eligieron para cubrir desde modelos muy restringidos hasta modelos flexibles, y así observar tanto el subajuste como el sobreajuste.

#figure(
  scope: "parent",
  caption: [Hiperparámetros probados y seleccionados. El rango de AUC corresponde a la peor y la mejor combinación de cada modelo en validación cruzada.],
  table(
    columns: (auto, auto, 1fr, 0.8fr, auto), align: (left, left, left, left, center),
    regla, [*Modelo*], [*Búsqueda*], [*Valores probados*], [*Seleccionados*], [*Rango de AUC*], fina,
    [Regresión Logística], [Grid, 8], [`C`: 0.01, 0.1, 1, 10; edad: lineal o _splines_], [`C` = 10; edad con _splines_], [0.719-0.723],
    [Árbol de Decisión], [Grid, 12], [`max_depth`: 5, 10, 15, sin límite; `min_samples_leaf`: 20, 100, 500], [`max_depth` = 15; `min_samples_leaf` = 100], [0.712-0.739],
    [Random Forest], [Grid, 12], [`max_depth`: 15, 25, sin límite; `min_samples_leaf`: 10, 50; `max_features`: √p, 0.4], [`max_depth` = 25; `min_samples_leaf` = 10; `max_features` = 0.4], [0.738-0.762],
    [HistGradientBoosting], [Randomized, 25], [`learning_rate`: log-uniforme entre 0.02 y 0.3; `max_iter`: 200, 400, 600, 800; `max_leaf_nodes`: 15, 31, 63, 127, 255; `min_samples_leaf`: 20, 50, 100, 200; `l2_regularization`: 0, 1, 10, 50], [`learning_rate` = 0.048; `max_iter` = 800; `max_leaf_nodes` = 255; `min_samples_leaf` = 50; `l2_regularization` = 1], [0.743-0.763],
    regla,
  ),
) <tab-grilla>

= Resultados y evaluación

== Comparación de modelos

La @tab-cv presenta el desempeño en validación cruzada. La línea base, que siempre predice «no hospitalizado», alcanza una exactitud de 61.6% sin detectar un solo hospitalizado, lo que muestra por qué la exactitud no basta. Los cuatro modelos la superan, con desviaciones muy pequeñas entre particiones.

#figure(
  scope: "parent",
  caption: [Desempeño en validación cruzada estratificada (K = 5): media ± desviación estándar, con umbral de 0.5. El tiempo corresponde al ajuste de una partición.],
  table(
    columns: (1.5fr, 1fr, 1fr, 1fr, 1fr, 1fr, auto, auto), align: (left, center, center, center, center, center, center, center),
    regla, [*Modelo*], [*Exactitud*], [*Precisión*], [*Recall*], [*F1*], [*ROC-AUC*], [*Tiempo (s)*], [*Tamaño (MB)*], fina,
    [Línea base (clase mayoritaria)], [0.616 ± 0.000], [0], [0], [0], [0.500 ± 0.000], [-], [-],
    [Regresión Logística], [0.665 ± 0.002], [0.558 ± 0.002], [0.618 ± 0.002], [0.587 ± 0.002], [0.723 ± 0.001], [5.0], [0.02],
    [Árbol de Decisión], [0.670 ± 0.001], [0.559 ± 0.001], [0.677 ± 0.007], [0.612 ± 0.002], [0.739 ± 0.002], [3.2], [0.4],
    [Random Forest], [0.690 ± 0.001], [0.583 ± 0.001], [0.685 ± 0.003], [0.630 ± 0.002], [0.762 ± 0.001], [25.8], [375],
    [*HistGradientBoosting*], [*0.691 ± 0.001*], [*0.584 ± 0.001*], [*0.686 ± 0.003*], [*0.631 ± 0.002*], [*0.763 ± 0.002*], [33.3], [23],
    regla,
  ),
) <tab-cv>

Como las particiones son las mismas, las diferencias pueden medirse partición a partición. HistGradientBoosting supera a la Regresión Logística por 0.040 ± 0.001 y al Árbol de Decisión por 0.024 ± 0.002 en las cinco particiones. Frente a Random Forest la ventaja es de solo 0.0005 ± 0.0006 y se da en cuatro de las cinco: *en la práctica, es un empate*.

Se eligió *HistGradientBoosting* por razones que van más allá de la métrica. Con el mismo desempeño que Random Forest ocupa unas 16 veces menos memoria (23 MB frente a 375 MB), lo que facilita su despliegue. Tarda un poco más en entrenarse y en predecir, pero ambos tiempos son irrelevantes para este uso: unos 34 segundos y 11 milisegundos por cada mil casos. La Regresión Logística sería preferible si cada predicción tuviera que explicarse, a cambio de 0.040 de AUC.

El modelo elegido muestra cierto sobreajuste (AUC de 0.828 en entrenamiento frente a 0.763 en validación). Su mejor combinación usa, además, los valores máximos probados de iteraciones y de hojas. Sin embargo, las cinco mejores combinaciones difieren en menos de 0.001, señal de que ampliar la búsqueda aportaría poco.

En el *conjunto de prueba* el AUC fue de 0.760, coherente con la validación cruzada (@fig-roc). Sobre esos mismos registros, el mejor modelo del proyecto anterior había obtenido 0.690.

#figure(image("../figuras/fig4_roc.png", width: 88%), caption: [Curvas ROC en el conjunto de prueba. Las de Random Forest y HistGradientBoosting se superponen.]) <fig-roc>

== ¿De dónde proviene el desempeño?

La importancia por permutación mide cuánto cae el AUC al desordenar una variable (@fig-imp). Departamento y municipio, permutados en conjunto, producen una caída de 0.197, cuatro veces la del tipo de caso (0.048), que es la siguiente. Año, edad, régimen y estrato tienen aportes menores, y el sexo, ninguno. Estas importancias describen asociaciones útiles para predecir, no causas.

#figure(image("../figuras/fig6_importancia.png", width: 94%), caption: [Importancia por permutación en el conjunto de prueba (media de cinco repeticiones).]) <fig-imp>

Para saber qué tan frágil es esa dependencia, se repitió la validación cruzada cambiando las variables o la forma de partir los datos (@tab-ablacion). Se desprenden tres lecturas:

- El municipio aporta 0.047 de AUC. Sin ninguna variable territorial, el desempeño cae a 0.638.
- El modelo *no se traslada bien a lugares desconocidos*: si los municipios de validación no aparecen en el entrenamiento, el AUC baja a 0.613.
- Los duplicados casi no inflan el resultado (0.759 sin ellos).

#figure(
  caption: [Sensibilidad de HistGradientBoosting a las variables y al esquema de evaluación.],
  table(
    columns: (1fr, auto), align: (left, center),
    regla, [*Condición*], [*ROC-AUC*], fina,
    table.cell(colspan: 2)[_Validación cruzada (K = 5)_],
    [Modelo completo], [0.763 ± 0.002],
    [Sin filas repetidas], [0.759 ± 0.001],
    [Sin variables sensibles], [0.746 ± 0.002],
    [Sin tipo de caso], [0.741 ± 0.002],
    [Sin municipio], [0.716 ± 0.002],
    [Sin municipio ni departamento], [0.638 ± 0.001],
    [Municipios no vistos en entrenamiento], [0.613 ± 0.015], fina,
    table.cell(colspan: 2)[_Validación temporal (entrenar con los años previos)_],
    [Predicción de 2023], [0.668],
    [Predicción de 2024], [0.655],
    [Predicción de 2025], [0.721],
    regla,
  ),
) <tab-ablacion>

La validación temporal apunta en la misma dirección. Al entrenar solo con años anteriores, el AUC queda entre 0.655 y 0.721, por debajo del 0.763 de la validación cruzada aleatoria. El mejor valor es el de 2025, cuando hay más historia disponible. Esta es la estimación más realista de lo que ocurriría en producción.

== Análisis de errores

El umbral se eligió maximizando F1 sobre las predicciones de validación de los datos de desarrollo, y resultó ser 0.43. En prueba, el modelo detecta al 78.0% de los hospitalizados con una precisión de 54.0% (F1 de 0.638; @fig-conf). El costo es alto: marca como prioritario al 55.6% de los casos, incluido el 41.6% de quienes no serán hospitalizados. Sirve para ordenar una lista de seguimiento, no para descartar pacientes.

#figure(image("../figuras/fig5_confusion.png", width: 74%), caption: [Matriz de confusión en el conjunto de prueba. Los porcentajes son por fila.]) <fig-conf>

Los errores tienen un patrón territorial claro (@fig-err). En los municipios que hospitalizan a menos del 20% de sus casos, el modelo *no detecta al 74% de los hospitalizados*. En los que hospitalizan a más del 65% ocurre lo contrario: *marca al 97% de quienes no serán hospitalizados*. En buena medida, el modelo aprende la práctica habitual de cada lugar y la aplica a casi todos sus pacientes.

#figure(image("../figuras/fig7_errores.png", width: 94%), caption: [Tasas de error en prueba según la proporción de hospitalizados del municipio.]) <fig-err>

El perfil de los hospitalizados no detectados es coherente con lo anterior. Comparados con los detectados, pertenecen más al régimen contributivo (53.1% frente a 31.7%) y a los estratos 3 a 6 (22.0% frente a 10.0%), y proceden de municipios con una tasa mediana de hospitalización menor (30.8% frente a 47.9%). Por edad, el grupo con más falsos negativos es el de 30 a 49 años (33.2%).

La causa principal de este techo es probablemente la información ausente. Según el INS, en 2023 se hospitalizó al 12.5% de los casos sin signos de alarma, al 84.8% de los que los presentaban y al 97.4% de los graves @ins. La clasificación clínica, que determina en gran parte la decisión de hospitalizar, *no está en el conjunto de datos*.

Por último, las probabilidades están infladas por el uso de pesos de clase: entre los casos con una probabilidad predicha de 0.5 a 0.6, la proporción observada de hospitalizados es 0.44. Deben leerse como un puntaje de orden, no como un riesgo literal.

== Análisis de sesgo y equidad

Se adoptó el criterio de igualdad de oportunidad @hardt: un paciente que será hospitalizado debería tener la misma probabilidad de ser detectado sin importar su grupo, es decir, el _Recall_ debería ser similar. Las métricas por grupo se calcularon en cada partición de la validación cruzada (@tab-equidad y @fig-equidad).

#figure(
  caption: [Desempeño por grupo en validación cruzada (umbral de 0.43). «Hosp.»: proporción real de hospitalizados. FPR: tasa de falsos positivos.],
  table(
    columns: (1fr, auto, auto, auto, auto), align: (left, center, center, center, center),
    regla, [*Grupo*], [*Hosp.*], [*Recall*], [*FPR*], [*AUC*], fina,
    [Mujeres], [0.39], [0.787 ± 0.003], [0.415], [0.765],
    [Hombres], [0.38], [0.782 ± 0.003], [0.416], [0.760], fina,
    [Cabecera (urbano)], [0.38], [0.775 ± 0.001], [0.410], [0.759],
    [Rural disperso], [0.42], [0.828 ± 0.008], [0.464], [0.765], fina,
    [Estrato 1], [0.42], [0.835 ± 0.004], [0.445], [0.783],
    [Estrato 2], [0.38], [0.789 ± 0.004], [0.448], [0.744],
    [Estrato 3], [0.32], [0.634 ± 0.008], [0.343], [0.706],
    [Estratos 4 a 6], [0.26], [0.468 ± 0.024], [0.215], [0.704], fina,
    [Contributivo], [0.32], [0.675 ± 0.003], [0.339], [0.733],
    [Subsidiado], [0.44], [0.854 ± 0.004], [0.489], [0.775], fina,
    [Sin pertenencia étnica], [0.39], [0.784 ± 0.002], [0.422], [0.758],
    [Afrodescendiente], [0.30], [0.767 ± 0.015], [0.247], [0.838],
    [Indígena], [0.48], [0.861 ± 0.012], [0.435], [0.808],
    regla,
  ),
) <tab-equidad>

#figure(image("../figuras/fig8_equidad.png", width: 96%), caption: [Recall por grupo: media y desviación estándar en las cinco particiones. La línea discontinua marca el valor global.]) <fig-equidad>

*El modelo es equitativo por sexo, pero no por condición socioeconómica.* La diferencia entre hombres y mujeres es de 0.6 puntos. En cambio, se detecta al 85.4% de los hospitalizados del régimen subsidiado y solo al 67.5% de los del contributivo. Por estrato, la detección cae del 83.5% en el 1 al 46.8% en los estratos 4 a 6. Entre áreas la diferencia es menor: 82.8% en la zona rural dispersa y 77.5% en la cabecera.

El sesgo opera en dos sentidos. A los grupos de mayor ingreso se les pasan por alto más hospitalizaciones; a los de menor ingreso se les asignan más falsas alarmas (48.9% en el subsidiado frente a 33.9% en el contributivo). Parte se explica porque la tasa real de hospitalización difiere, y con un umbral único los grupos de tasa más baja lo superan con menos frecuencia. Pero no todo es territorio: entre municipios con tasas similares (35% a 50%), la detección sigue siendo del 91.1% en el subsidiado y del 73.5% en el contributivo.

*Mitigación.* Se compararon dos alternativas, definidas con los datos de desarrollo y medidas en prueba (@tab-mitigacion). La primera retira las variables sensibles (sexo, etnia, estrato, régimen, desplazamiento y migración). La segunda mantiene el modelo y fija un umbral por régimen de salud, de modo que todos alcancen el _Recall_ global; va de 0.36 en el contributivo a 0.49 en el subsidiado.

#figure(
  caption: [Alternativas de mitigación en el conjunto de prueba. La brecha es la diferencia de Recall, en puntos porcentuales, entre los grupos con mayor y menor valor.],
  table(
    columns: (1fr, auto, auto, auto), align: (left, center, center, center),
    regla, [], [*Umbral \ único*], [*Sin var. \ sensibles*], [*Umbral por \ régimen*], fina,
    [ROC-AUC], [0.760], [0.745], [0.760],
    [Recall], [0.780], [0.788], [0.781],
    [Precisión], [0.540], [0.522], [0.531],
    [Falsos positivos], [0.416], [0.450], [0.431], fina,
    [Brecha por régimen], [16.7], [9.1], [*3.1*],
    [Brecha por estrato], [32.8], [*11.3*], [15.3],
    [Brecha por área], [5.7], [5.5], [*1.2*],
    [Brecha por etnia], [13.1], [*9.7*], [11.6],
    regla,
  ),
) <tab-mitigacion>

El umbral por régimen reduce la brecha entre regímenes de 16.7 a 3.1 puntos y la de estrato a menos de la mitad, sin reentrenar y con un costo de 1.6 puntos más de falsos positivos. Retirar las variables sensibles corrige mejor la brecha por estrato, pero sacrifica 0.016 de AUC y no elimina las diferencias, porque otras variables, como el municipio, las reflejan de forma indirecta. Se recomienda el umbral por régimen, con una advertencia: no resuelve todas las brechas, y la detección en población afrodescendiente baja ligeramente, de 73.5% a 71.8%. Adoptarlo sería, en cualquier caso, una decisión de política pública y no solo técnica.

= Conclusiones y trabajo futuro

+ *La hospitalización puede anticiparse de forma moderada.* HistGradientBoosting alcanzó un ROC-AUC de 0.763 ± 0.002 en validación cruzada y 0.760 en prueba. Con un umbral de 0.43 detecta a 78 de cada 100 hospitalizados, pero marca a más de la mitad de los casos.
+ *El modelo aprende sobre todo el territorio.* Dónde ocurre el caso pesa más que cualquier característica del paciente. Por eso el desempeño cae en municipios no vistos (0.613) y en años futuros (0.655 a 0.721).
+ *El desempeño no es equitativo por condición socioeconómica.* Un umbral por régimen reduce la brecha de 16.7 a 3.1 puntos con un costo bajo.

*Limitaciones.* El objetivo es la hospitalización _registrada_, que refleja también la oferta de servicios y los criterios locales, no solo la gravedad. Faltan los signos de alarma y las comorbilidades. El tipo de caso podría actualizarse después de la notificación inicial; sin esa variable, el AUC sería de 0.741. Los hiperparámetros se eligieron con las mismas particiones con que se comparan los modelos, lo que puede introducir un leve optimismo @cawley; el resultado en prueba indica que es pequeño. Esa partición de prueba, además, ya se había usado en el proyecto anterior.

*Trabajo futuro.* La mejora prioritaria es incorporar la clasificación clínica del caso. También convendría agregar clima, población y camas disponibles por municipio, calibrar las probabilidades y usar la validación temporal como esquema principal.

*Despliegue.* En producción, el `Pipeline` completo se guardaría como un solo archivo y asignaría un puntaje a los casos nuevos cada semana, para que la secretaría de salud ordene su lista de seguimiento. Haría falta reentrenarlo al menos una vez al año, vigilar el _Recall_ por territorio y por grupo, no usarlo en municipios sin historia y mantener siempre la decisión en manos del personal de salud.

*Disponibilidad.* El código y los datos están en #link("https://github.com/bypipe27/grupo-4-p1")[github.com/bypipe27/grupo-4-p1].

#set text(8.5pt)
#set par(first-line-indent: 0pt, leading: 0.5em)
#bibliography("referencias.yml", title: "Referencias", style: "ieee")
