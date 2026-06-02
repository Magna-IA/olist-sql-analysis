-- ============================================================
-- Olist E-Commerce — Análisis SQL
-- Dataset: Brazilian E-Commerce Public Dataset by Olist
-- Autor: René
-- Descripción: 6 análisis de negocio sobre 100,000 pedidos reales
-- ============================================================


-- ============================================================
-- ANÁLISIS 1 — Volumen y tendencia mensual
-- ¿Cómo evolucionó el número de pedidos mes a mes entre 2016 y 2018?
-- ¿Hay algún mes con caída o pico notable?
-- Nota: se usa DATE_TRUNC para agrupar por mes y COUNT(DISTINCT)
-- para contar órdenes únicas, no items individuales.
-- Los meses de 2016 y sep/oct 2018 tienen datos incompletos
-- por fase piloto y corte del dataset respectivamente.
-- ============================================================

SELECT
    DATE_TRUNC('month', o.order_purchase_timestamp::timestamp) AS mes,
    COUNT(DISTINCT oi.order_id) AS ordenes,
    ROUND(SUM(oi.price)::numeric, 2) AS revenue
FROM order_items oi
JOIN orders o ON o.order_id = oi.order_id
GROUP BY mes
ORDER BY mes DESC;


-- ============================================================
-- ANÁLISIS 2 — Geografía
-- ¿Cuáles son los 10 estados con más pedidos?
-- ¿Y los 10 con mayor ticket promedio por pedido?
-- Nota: SP lidera en volumen pero tiene el ticket promedio más bajo.
-- Estados como BA y SC tienen tickets ~20% más altos que SP.
-- ============================================================

SELECT
    COUNT(DISTINCT o.order_id) AS pedidos,
    c.customer_state AS estado,
    ROUND(AVG(op.payment_value)::numeric, 2) AS promedio,
    ROUND(SUM(op.payment_value)::numeric, 2) AS total
FROM orders o
JOIN customers c ON c.customer_id = o.customer_id
JOIN order_payments op ON op.order_id = o.order_id
GROUP BY estado
ORDER BY pedidos DESC
LIMIT 10;


-- ============================================================
-- ANÁLISIS 3A — Categorías más vendidas en volumen
-- ¿Cuáles son las 5 categorías con más pedidos?
-- Nota: LEFT JOIN con tabla de traducción para mapear nombres
-- del portugués al inglés sin perder categorías sin traducción.
-- ============================================================

SELECT
    COUNT(DISTINCT o.order_id) AS pedidos,
    p.product_category_name AS categoria,
    t.product_category_name_english AS category_english
FROM order_items o
JOIN products p ON p.product_id = o.product_id
LEFT JOIN product_category_translation t
    ON p.product_category_name = t.product_category_name
GROUP BY categoria, category_english
ORDER BY pedidos DESC
LIMIT 5;


-- ============================================================
-- ANÁLISIS 3B — Categorías con mayor revenue
-- ¿Las 5 que más venden son las que más ingresos generan?
-- Hallazgo: watches_gifts no está en top 5 por volumen
-- pero es #2 en revenue total.
-- ============================================================

SELECT
    COUNT(DISTINCT o.order_id) AS pedidos,
    p.product_category_name AS categoria,
    t.product_category_name_english AS category_english,
    ROUND(SUM(o.price)::numeric, 2) AS revenue
FROM order_items o
JOIN products p ON p.product_id = o.product_id
LEFT JOIN product_category_translation t
    ON p.product_category_name = t.product_category_name
GROUP BY categoria, category_english
ORDER BY revenue DESC
LIMIT 5;


-- ============================================================
-- ANÁLISIS 4 — Tiempo de entrega por estado
-- ¿Cuál es el promedio de días entre compra y entrega por estado?
-- ¿Qué estados tienen peor desempeño logístico?
-- Nota: se convierte el intervalo a segundos con EPOCH y se
-- divide entre 86400 para obtener días exactos.
-- SP entrega en ~9 días; RR tarda hasta ~29 días.
-- ============================================================

SELECT
    c.customer_state AS estado,
    ROUND(
        AVG(
            EXTRACT(EPOCH FROM (
                o.order_delivered_customer_date::timestamp -
                o.order_purchase_timestamp::timestamp
            )) / 86400
        )::numeric, 2
    ) AS tiempo_entrega
FROM orders o
JOIN customers c ON c.customer_id = o.customer_id
WHERE o.order_delivered_customer_date IS NOT NULL
GROUP BY c.customer_state
ORDER BY tiempo_entrega DESC;


-- ============================================================
-- ANÁLISIS 5 — Satisfacción vs tiempo de entrega
-- ¿Existe relación entre días de entrega y score de review?
-- Se agrupan los tiempos en rangos con CASE WHEN dentro de un CTE.
-- Hallazgo: entregas <14 días promedian 4.1+/5 estrellas;
-- entregas >21 días caen a ~3.8/5.
-- ============================================================

WITH tiempo_entrega AS (
    SELECT
        c.customer_state AS estado,
        ROUND(
            AVG(
                EXTRACT(EPOCH FROM (
                    o.order_delivered_customer_date::timestamp -
                    o.order_purchase_timestamp::timestamp
                )) / 86400
            )::numeric, 2
        ) AS tiempo_entrega,
        ROUND(AVG(ro.review_score)::numeric, 2) AS puntuacion
    FROM orders o
    JOIN customers c ON c.customer_id = o.customer_id
    JOIN order_reviews ro ON ro.order_id = o.order_id
    WHERE o.order_delivered_customer_date IS NOT NULL
    GROUP BY c.customer_state
    ORDER BY tiempo_entrega DESC
)
SELECT *,
    CASE
        WHEN tiempo_entrega <= 7  THEN '0-7 días'
        WHEN tiempo_entrega <= 14 THEN '8-14 días'
        WHEN tiempo_entrega <= 21 THEN '15-21 días'
        WHEN tiempo_entrega <= 28 THEN '22-28 días'
        WHEN tiempo_entrega > 28  THEN 'Más de 28 días'
    END AS rango_entrega
FROM tiempo_entrega;


-- ============================================================
-- ANÁLISIS 6 — Crecimiento mensual de revenue (Window Function)
-- Revenue total por mes y crecimiento porcentual Month-over-Month.
-- Fórmula: ((revenue_actual - revenue_anterior) / revenue_anterior) * 100
-- Se usa LAG() para acceder al mes anterior dentro del CTE.
-- Nota: se filtra el período 2017-01 a 2018-08 para excluir
-- meses con datos incompletos que distorsionan los porcentajes.
-- ============================================================

WITH revenue_mensual AS (
    SELECT
        DATE_TRUNC('month', o.order_purchase_timestamp::timestamp) AS mes,
        ROUND(SUM(op.payment_value)::numeric, 2) AS revenue_actual
    FROM order_payments op
    JOIN orders o ON o.order_id = op.order_id
    WHERE DATE_TRUNC('month', o.order_purchase_timestamp::timestamp)
          BETWEEN '2017-01-01' AND '2018-08-01'
    GROUP BY mes
    ORDER BY mes
)
SELECT *,
    LAG(revenue_actual) OVER (ORDER BY mes) AS revenue_anterior,
    ROUND(
        (
            (revenue_actual - LAG(revenue_actual) OVER (ORDER BY mes)) /
            LAG(revenue_actual) OVER (ORDER BY mes) * 100
        )::numeric, 2
    )::text || '%' AS crecimiento_mom
FROM revenue_mensual;
