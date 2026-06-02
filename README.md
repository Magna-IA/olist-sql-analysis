# Olist E-Commerce - Análisis SQL

Análisis exploratorio sobre 100,000 pedidos reales del marketplace brasileño Olist _(2016-2018)_, usando PostgreSQL y Python.

## Hallazgos principales

- **Crecimiento sostenido**: los pedidos crecieron 10x entre el enero de 2017 y marzo del 2018, con un pico notable en noviembre del 2017 (+53%) el cual atribuyo a las temporadas de descuentos como y eventos como Black Friday.

- **Concentracioón geográfica**: Sao Paulo representa el 42% del volumen total de pedidos, pero tiene el ticket promedio más bajo entre los 10 estados principales, esto significa que tiene un volumen másivo de productos de bajo valor unitario.

- **Entrega como driver de satisfacción**: existe una correlacion directa entre tiempo de entrega y score de review. Estados con entregas menores a 14 días tienen un promedio que suele rondar entre el 4.1+/5 estrellas, mientras que los que superan 21 días caen a 3.8.

## Estructura del proyecto

olist-sql-analysis/
├── README.md
├── schema.png
├── img/
│ └── viz_entrega_satisfaccion.png
├── notebooks/
│ └── analysis.ipynb
└── sql/
└── queries.sql

## Análisis realizados

### 1. Volumen y tendencia mensual

Para este primer paso, quise reconstruir la línea del tiempo histórica de Olist. Limpié las fechas truncándolas a nivel mensual con DATE_TRUNC y me aseguré de usar un COUNT(DISTINCT) para contar órdenes reales únicas y no productos sueltos. Al tirar los resultados, saltó a la vista una explosión brutal: el negocio creció casi 10x entre 2017 y 2018. El punto más interesante de la gráfica es noviembre de 2017, donde el volumen se disparó un +53% en solo treinta días, estar parado en los datos comerciales me permitió confirmar lo que sospechaba: el Black Friday en Brasil es una auténtica locura y es el verdadero motor que aceleró la plataforma.

### 2. Geografía

Aquí crucé de forma relacional las tablas de órdenes, clientes y pagos para entender de dónde venía el dinero. Descubrí que São Paulo (SP) es el rey indiscutible de la plataforma, concentrando el 42% de todos los pedidos, sin embargo, me topé con un dato curioso: SP tiene el ticket promedio más bajo de los estados principales. El verdadero margen se mueve en la periferia, estados como Bahía (BA) o Santa Catarina (SC) compran muchísimo menos volumen físico, pero cuando abren la cartera, registran tickets un 20% más altos, para el negocio, esto significa que SP es para rotar inventario masivo, pero los estados lejanos son los que dejan el valor real por transacción.

### 3. Categorías — volumen vs revenue

Traducir el catálogo fue un reto en sí mismo. Conecté las tablas de productos con la de traducción usando un LEFT JOIN para mapear los nombres del portugués al inglés sin el riesgo de borrar categorías huérfanas en el camino, al agrupar las ventas, me di cuenta de que las categorías que dominan el día a día no son las que llenan las arcas de la empresa, los artículos cotidianos y de baja gama lideran el conteo de paquetes enviados, pero cuando ves el dinero real, cosas como _watches_gifts_ se consolidaron firmemente en el Top 2 de ingresos totales. Me dejó claro que un buen marketplace no vive solo de vender mucho, sino de saber balancear volumen con margen.

### 4. Tiempo de entrega por estado

Lidiar con las fechas y los tiempos en SQL siempre es batalloso, pero logré calcular los deltas exactos extrayendo los días matemáticos entre el momento de la compra y la recepción real por parte del cliente usando _EXTRACT(DAY FROM INTERVAL)_. São Paulo vuela, operando con entregas de menos de 9 días promedio. En el extremo opuesto, los estados del norte como Roraima (RR) o Amapá (AP) se van hasta los 27 o 29 días de espera. Esto expuso una debilidad estructural gigante en Olist: una dependencia crítica y casi dolorosa de un hub logístico excesivamente centralizado en el sur del país.

### 5. Satisfacción vs entrega

Este análisis nació para intentar explicar el porqué de las calificaciones, diseñé "buckets" o contenedores dinámicos de tiempo con un _CASE WHEN_ para clasificar las entregas por rangos de días y cruzarlas directo con el score de las reseñas. Los números demostraron que la paciencia del usuario moderno es matemática pura: si el paquete llega en menos de 14 días, la calificación se mantiene fuerte en un piso de 4.1+ de 5 estrellas, en el momento en que la logística se rompe y pasa de los 21 días, la reputación del vendedor se desploma a un promedio crítico de 3.8. La velocidad de entrega no es un lujo; es el driver de retención más poderoso que tienen.

### 6. Crecimiento mensual de revenue

Este fue, por mucho, el análisis más complejo del proyecto y lo sentí como mi examen de graduación en SQL. Diseñé una estructura basada en un CTE para consolidar los ingresos mensuales limpios y, encima de eso, le monté una función de ventana analítica LAG() para poder viajar secuencialmente en el tiempo, fila por fila, y calcular la tasa de crecimiento
porcentual Month-over-Month (MoM):

Crecimiento MoM = ((Revenue_actual - Revenue_anterior) / Revenue_anterior ) \* 100

El query funcionó de manera excelente y capturó la maduración financiera de la empresa de principio a fin, detallando cómo pasaron de procesar ~138K BRL en enero de 2017 a consolidar un ecosistema estable de más de ~1.16M BRL mensuales, manteniendo una tasa de crecimiento promedio del 8% mensual en su época dorada.

# ¿Realmente aprendí algo de esto?

Si algo me dejó claro este dataset, es que la teoría se cae a pedazos cuando te topas con el mundo real. Viniendo de entornos controlados y bases de datos de laboratorio, el primer golpe fue técnico: toparme con un laberinto de UUIDs gigantescos, valores nulos impredecibles y fechas críticas guardadas como simple texto (VARCHAR). Entender que la conversión de tipos de datos (como forzar ::timestamp sobre la marcha para poder usar DATE_TRUNC) no es un paso opcional, sino el inicio que sostiene la calidad de cualquier análisis, fue mi primera gran lección. Aunque sigo puliendo mi camino en esto, entender la estructura inherente de los datos cambió por completo mi perspectiva.

Por otro lado, los datos me enseñaron a ser "detective" de negocios. Ver que noviembre de 2016 estaba completamente vacío y que diciembre registraba una sola orden solitaria de 10.90 BRL me hizo dudar de mi query durante un buen rato, al final, la lógica no mentía: era el reflejo exacto de la fase piloto de una empresa ajustando sus engranes.
Ver esa orden de 10 reales me hizo entender que ningún negocio empieza siendo perfecto, una visión que ya he comenzado a madurar para mis propios proyectos como OvenOps. El valor de mapear la estacionalidad aquí me abrió los ojos sobre cómo implementar modelos de temporalidad similares para optimizar la producción real, estimando picos y valles antes de que ocurran.

## Limitaciones y próximos pasos

- El dataset cubre hasta agosto 2018 — los últimos meses están incompletos
  y fueron excluidos del análisis de tendencia.
- Un análisis de cohortes de clientes mostraría retención y LTV,
  métricas clave para un marketplace.
- Cruzar datos de geolocation con tiempo de entrega permitiría
  confirmar la hipótesis del centro logístico en SP.

## Reproducir el análisis

1. Instalar dependencias: `pip install psycopg2-binary sqlalchemy pandas matplotlib seaborn jupyter`
2. Crear base de datos: `CREATE DATABASE olist;`
3. Cargar datos: `python load_data.py`
4. Abrir notebook: `jupyter notebook notebooks/analysis.ipynb`
