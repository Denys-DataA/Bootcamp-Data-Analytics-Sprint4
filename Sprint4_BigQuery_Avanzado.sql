-- =====================================================
-- SPRINT 4 - NIVEL 1 - EJERCICIO 1
-- CONSULTA SOBRE TABLA NO OPTIMIZADA (DIAGNÓSTICO)
-- =====================================================

-- Selecciono los datos de las transacciones
-- y la información de las compañías
SELECT t.transaction_id, t.timestamp,
    t.amount,c.company_name,c.country
FROM `sprint3-analytics-denys.sprint3_silver.transactions_clean` AS t
INNER JOIN `sprint3-analytics-denys.sprint3_silver.companies_clean` AS c
ON t.business_id = c.company_id
WHERE t.timestamp >= TIMESTAMP '2022-03-12 00:00:00'
AND t.timestamp < TIMESTAMP '2022-03-13 00:00:00'
AND c.country = 'Germany'
AND t.declined = 0;

-- =====================================================
-- SPRINT 4 - NIVEL 1 - EJERCICIO 2
-- RE-ARQUITECTURA Y OPTIMIZACIÓN DEL ALMACENAMIENTO
-- =====================================================

-- 1. COMPROBACIÓN DE LOS DATOS ORIGINALES (Data Quality)

-- Compruebo el número de transacciones y el intervalo
-- temporal de los datos históricos de la tabla original.

SELECT
    COUNT(*) AS total_transacciones,
    MIN(timestamp) AS fecha_minima,
    MAX(timestamp) AS fecha_maxima,
    COUNTIF(timestamp IS NULL) AS fechas_nulas
FROM
    `sprint3-analytics-denys.sprint3_silver.transactions_clean`;

-- 2. GENERACIÓN DE DATOS RECIENTES (MOCKING DATA)

-- Creo una nueva tabla intermedia en Silver
-- sin modificar la tabla original.
CREATE OR REPLACE TABLE
    `sprint3-analytics-denys.sprint3_silver.transactions_recent`
AS
SELECT
    -- Conservo todas las columnas excepto timestamp
    * EXCEPT(timestamp),

    -- Obtengo la fecha y hora actuales y resto
    -- una cantidad aleatoria de días.
    TIMESTAMP_SUB(
        CURRENT_TIMESTAMP(),
        INTERVAL CAST(RAND() * 50 AS INT64) DAY
    ) AS timestamp

-- Consulto la tabla original de transacciones
FROM
    `sprint3-analytics-denys.sprint3_silver.transactions_clean`;

-- 3. VALIDACIÓN DE LOS DATOS RECIENTES (Data Quality)

-- 3.1. Compruebo que se mantiene el número de registros
-- después de la transformación de las fechas.

SELECT
    'Tabla original' AS tabla,
    COUNT(*) AS total_registros
FROM
    `sprint3-analytics-denys.sprint3_silver.transactions_clean`

UNION ALL
SELECT
    'Tabla reciente' AS tabla,
    COUNT(*) AS total_registros
FROM
    `sprint3-analytics-denys.sprint3_silver.transactions_recent`;

-- 3.2. Compruebo que las fechas generadas se encuentran
-- dentro del intervalo temporal solicitado.
SELECT
    MIN(timestamp) AS fecha_minima,
    MAX(timestamp) AS fecha_maxima,
    CURRENT_TIMESTAMP() AS fecha_actual,
    COUNTIF(timestamp IS NULL) AS fechas_nulas,
    COUNTIF(
        timestamp < TIMESTAMP_SUB(
            CURRENT_TIMESTAMP(), INTERVAL 50 DAY
        )
    ) AS fechas_antiguas,
    COUNTIF(
        timestamp > CURRENT_TIMESTAMP()
    ) AS fechas_futuras
FROM
    `sprint3-analytics-denys.sprint3_silver.transactions_recent`;


-- 3.3. Compruebo que ambas tablas conservan
-- las mismas columnas y tipos de datos.
SELECT table_name,column_name,data_type
FROM
    `sprint3-analytics-denys.sprint3_silver.INFORMATION_SCHEMA.COLUMNS`
WHERE
    table_name IN (
        'transactions_clean',
        'transactions_recent'
    )
ORDER BY
    column_name,
    table_name;


-- 4. CREACIÓN DE LA TABLA OPTIMIZADA (PARTITIONING & CLUSTERING)

-- Creo la tabla definitiva en la capa Gold
CREATE OR REPLACE TABLE
    `sprint3-analytics-denys.sprint3_gold.fact_transactions_optimized`
-- Particiono la tabla por la fecha de la transacción
PARTITION BY
    DATE(timestamp)
-- Organizo los datos dentro de cada partición
-- por el identificador de empresa
CLUSTER BY
    business_id
-- Conservo todas las columnas de la tabla reciente
AS
SELECT *
FROM
    `sprint3-analytics-denys.sprint3_silver.transactions_recent`;

-- 5. VALIDACIÓN DE LA TABLA OPTIMIZADA (Data Quality)

-- Comparo el número de registros y el intervalo temporal
-- de la tabla reciente y la tabla optimizada.

SELECT
    'Tabla reciente (Silver)' AS tabla,
    COUNT(*) AS total_registros,
    MIN(timestamp) AS fecha_minima,
    MAX(timestamp) AS fecha_maxima,
    COUNTIF(timestamp IS NULL) AS fechas_nulas
FROM
    `sprint3-analytics-denys.sprint3_silver.transactions_recent`

UNION ALL

SELECT
    'Tabla optimizada (Gold)' AS tabla,
    COUNT(*) AS total_registros,
    MIN(timestamp) AS fecha_minima,
    MAX(timestamp) AS fecha_maxima,
    COUNTIF(timestamp IS NULL) AS fechas_nulas
FROM
    `sprint3-analytics-denys.sprint3_gold.fact_transactions_optimized`;


-- =====================================================
-- SPRINT 4 - NIVEL 1 - EJERCICIO 3
-- LA PRUEBA DEL ALGODÓN (BENCHMARK)
-- =====================================================

-- 1. CONSULTA SOBRE LA TABLA NO OPTIMIZADA

-- Selecciono todas las columnas de la tabla
SELECT *
FROM `sprint3-analytics-denys.sprint3_silver.transactions_recent`    -- Consulto la tabla reciente sin particionamiento
-- Filtro las transacciones de los últimos 30 días
WHERE
    timestamp >= TIMESTAMP_SUB(
        CURRENT_TIMESTAMP(), INTERVAL 30 DAY
    );

-- 2. CONSULTA SOBRE LA TABLA OPTIMIZADA

-- Selecciono todas las columnas de la tabla
SELECT
    *

-- Consulto la tabla optimizada de la capa Gold
FROM
    `sprint3-analytics-denys.sprint3_gold.fact_transactions_optimized`

-- Mantengo exactamente el mismo filtro temporal
WHERE
    timestamp >= TIMESTAMP_SUB(
        CURRENT_TIMESTAMP(), INTERVAL 30 DAY
    );


-- =====================================================
-- SPRINT 4 - NIVEL 1 - EJERCICIO 4
-- SMART CACHING (VISTAS MATERIALIZADAS)
-- =====================================================

-- 1. CREACIÓN DE LA VISTA MATERIALIZADA

-- Creo una vista materializada en la capa Gold
CREATE MATERIALIZED VIEW
    `sprint3-analytics-denys.sprint3_gold.mv_daily_sales`
AS
SELECT
    -- Extraigo la fecha de la transacción sin la hora
    DATE(timestamp) AS sale_date,
    -- Calculo el importe total de las ventas
    SUM(amount) AS total_sales

-- Consulto la tabla optimizada de transacciones
FROM
    `sprint3-analytics-denys.sprint3_gold.fact_transactions_optimized`

-- Excluyo las transacciones rechazadas
WHERE
    declined = 0
-- Agrupo las ventas por día
GROUP BY
    sale_date;

-- 2. CONSULTA DE LA VISTA MATERIALIZADA

SELECT
    -- Selecciono la fecha de las ventas
    sale_date,

    -- Redondeo el importe total a dos decimales
    -- y lo convierto a NUMERIC
    CAST(ROUND(total_sales, 2) AS NUMERIC) AS total_sales

-- Consulto la vista materializada
FROM
    `sprint3-analytics-denys.sprint3_gold.mv_daily_sales`

-- Ordeno los resultados cronológicamente
ORDER BY
    sale_date ASC;

-- 3. VALIDACIÓN DE LA VISTA MATERIALIZADA (Data Quality)

-- Calculo las ventas totales desde la tabla de origen
SELECT
    'Tabla optimizada' AS origen,
    COUNT(DISTINCT DATE(timestamp)) AS total_dias,
    CAST(ROUND(SUM(amount), 2) AS NUMERIC) AS ventas_totales
FROM
    `sprint3-analytics-denys.sprint3_gold.fact_transactions_optimized`
WHERE
    declined = 0

UNION ALL

-- Compruebo las ventas totales desde la vista materializada
SELECT
    'Vista materializada' AS origen,
    COUNT(*) AS total_dias,
    CAST(ROUND(SUM(total_sales), 2) AS NUMERIC) AS ventas_totales
FROM
    `sprint3-analytics-denys.sprint3_gold.mv_daily_sales`;


-- =====================================================
-- SPRINT 4 - NIVEL 2 - EJERCICIO 1
-- PERFILADO DE CLIENTES VIP
-- MÉTRICAS AGREGADAS CON CTEs
-- =====================================================

-- 1. COMPROBACIÓN DE LAS TABLAS DE ORIGEN (Data Quality)

-- Consulto las columnas y tipos de datos
-- de la tabla optimizada de transacciones.

SELECT
    table_name,
    column_name,
    data_type
FROM
    `sprint3-analytics-denys.sprint3_gold.INFORMATION_SCHEMA.COLUMNS`
WHERE
    table_name = 'fact_transactions_optimized'
UNION ALL
-- Consulto las columnas y tipos de datos
-- de la tabla unificada de usuarios.
SELECT
    table_name,
    column_name,
    data_type
FROM
    `sprint3-analytics-denys.sprint3_silver.INFORMATION_SCHEMA.COLUMNS`
WHERE
    table_name = 'users_combined'
-- Ordeno los resultados por tabla y columna
ORDER BY
    table_name,
    column_name;



-- 2. CREACIÓN DE LA CTE VIP_Stats

-- Defino una CTE para calcular las métricas
-- de comportamiento de compra de cada cliente.

WITH VIP_Stats AS (
    SELECT
        -- Identifico al usuario
        user_id,
        -- Calculo el gasto total acumulado
        CAST(ROUND(SUM(amount), 2) AS NUMERIC) AS total_gastado,
        -- Calculo el número de compras realizadas
        COUNT(*) AS num_compras,
        -- Calculo el ticket medio con dos decimales
        ROUND(AVG(amount), 2) AS ticket_medio,
        -- Identifico la compra de mayor importe
        MAX(amount) AS max_compra
    FROM
        `sprint3-analytics-denys.sprint3_gold.fact_transactions_optimized`
    -- Excluyo las transacciones rechazadas
    WHERE
        declined = 0
    -- Agrupo las transacciones por usuario
    GROUP BY
        user_id
    -- Selecciono únicamente los clientes VIP
    HAVING
        SUM(amount) > 500
)
-- Consulto los resultados de la CTE
SELECT
    *
FROM
    VIP_Stats
ORDER BY
    total_gastado DESC;

-- 3. INFORME FINAL DE CLIENTES VIP

-- Defino la CTE con las métricas de compra
-- de los clientes VIP.

WITH VIP_Stats AS (
    SELECT
        user_id,
        CAST(ROUND(SUM(amount), 2) AS NUMERIC) AS total_gastado,
        COUNT(*) AS num_compras,
        ROUND(AVG(amount), 2) AS ticket_medio,
        MAX(amount) AS max_compra
    FROM
        `sprint3-analytics-denys.sprint3_gold.fact_transactions_optimized`
    WHERE
        declined = 0
    GROUP BY
        user_id
    HAVING
        SUM(amount) > 500
)
SELECT
    v.user_id,
    CONCAT(u.name, ' ', u.surname) AS nombre_completo,
    u.email,
    v.num_compras,
    v.ticket_medio,
    v.max_compra,
    v.total_gastado
-- Consulto la CTE
FROM
    VIP_Stats AS v
-- Relaciono las métricas con los datos personales
INNER JOIN
    `sprint3-analytics-denys.sprint3_silver.users_combined` AS u
-- Establezco la condición de unión
ON
    v.user_id = u.user_id
-- Ordeno los clientes de mayor a menor gasto acumulado
ORDER BY
    v.total_gastado DESC;


-- =====================================================
-- SPRINT 4 - NIVEL 2 - EJERCICIO 2
-- ANÁLISIS DE TENDENCIAS
-- WINDOW FUNCTIONS SOBRE VISTAS
-- =====================================================

-- 1. COMPROBACIÓN DE LA VISTA MATERIALIZADA

-- Consulto las ventas totales por día
-- disponibles en la vista materializada.

SELECT
    sale_date,
    CAST(ROUND(total_sales, 2) AS NUMERIC) AS total_sales
FROM
    `sprint3-analytics-denys.sprint3_gold.mv_daily_sales`
ORDER BY
    sale_date ASC;

-- 2. OBTENCIÓN DE LAS VENTAS DEL DÍA ANTERIOR

SELECT
    -- Selecciono la fecha de venta
    sale_date AS Fecha,

    -- Obtengo las ventas del día actual
    total_sales AS Ventas_Hoy,

    -- Recupero las ventas de la fila anterior
    -- siguiendo el orden cronológico
    LAG(total_sales) OVER (
        ORDER BY sale_date ASC
    ) AS Ventas_Ayer

FROM
    `sprint3-analytics-denys.sprint3_gold.mv_daily_sales`

ORDER BY
    Fecha ASC;

-- 3. CÁLCULO DE LA VARIACIÓN PORCENTUAL
-- E INFORME FINAL DE TENDENCIAS

-- Defino una CTE para obtener las ventas
-- del día actual y del día anterior.

WITH Comparativa_Ventas AS (

    SELECT
        sale_date AS Fecha,
        total_sales AS Ventas_Hoy,

        -- Recupero las ventas del día anterior
        LAG(total_sales) OVER (
            ORDER BY sale_date ASC
        ) AS Ventas_Ayer

    FROM
        `sprint3-analytics-denys.sprint3_gold.mv_daily_sales`
)

-- Selecciono las cuatro columnas solicitadas
SELECT
    Fecha,

    -- Redondeo los importes para su presentación
    CAST(ROUND(Ventas_Hoy, 2) AS NUMERIC) AS Ventas_Hoy,
    CAST(ROUND(Ventas_Ayer, 2) AS NUMERIC) AS Ventas_Ayer,

    -- Calculo la variación porcentual
    -- respecto a las ventas del día anterior
    ROUND(
        SAFE_DIVIDE(
            Ventas_Hoy - Ventas_Ayer,
            Ventas_Ayer
        ) * 100,
        2
    ) AS Diff_Percentual

FROM
    Comparativa_Ventas

-- Ordeno los resultados cronológicamente
ORDER BY
    Fecha ASC;


-- =====================================================
-- SPRINT 4 - NIVEL 2 - EJERCICIO 3
-- TOTALES ACUMULADOS (RUNNING TOTALS SOBRE VISTAS)
-- =====================================================

-- 1. COMPROBACIÓN DE LA VISTA MATERIALIZADA

-- Consulto las ventas totales por día
-- disponibles en la vista materializada.
SELECT
    sale_date AS Fecha,
    CAST(ROUND(total_sales, 2) AS NUMERIC) AS Ventas_Del_Dia
FROM
    `sprint3-analytics-denys.sprint3_gold.mv_daily_sales`
ORDER BY
    Fecha ASC;


  -- 2. CÁLCULO DE LAS VENTAS ACUMULADAS YTD
SELECT
    -- Selecciono la fecha de venta
    sale_date AS Fecha,
    -- Redondeo las ventas diarias a dos decimales
    CAST(ROUND(total_sales, 2) AS NUMERIC) AS Ventas_Del_Dia,
    -- Calculo las ventas acumuladas por año
    CAST(
        ROUND(
            SUM(total_sales) OVER (
                -- Divido los datos por año
                PARTITION BY EXTRACT(YEAR FROM sale_date)
                -- Establezco el orden cronológico
                ORDER BY sale_date ASC
                -- Acumulo desde la primera fila del año
                -- hasta la fila actual
                ROWS BETWEEN UNBOUNDED PRECEDING
                AND CURRENT ROW
            ), 2
        ) AS NUMERIC
    ) AS Ventas_Acumuladas_YTD
-- Reutilizo los datos de la vista materializada
FROM `sprint3-analytics-denys.sprint3_gold.mv_daily_sales`
ORDER BY
    Fecha ASC;

-- =====================================================
-- SPRINT 4 - NIVEL 2 - EJERCICIO 4
-- FIDELIZACIÓN Y VALOR DEL CLIENTE
-- FILTRAJE AVANZADO
-- =====================================================

-- 1. COMPROBACIÓN DE LOS DATOS DE ORIGEN

-- Consulto los campos necesarios para identificar
-- las compras aceptadas de cada cliente.

SELECT
    user_id,
    transaction_id,
    timestamp,
    amount,
    declined
FROM
    `sprint3-analytics-denys.sprint3_silver.transactions_clean`

-- Excluyo las transacciones rechazadas
WHERE
    declined = 0

-- Ordeno las transacciones por usuario y fecha
ORDER BY
    user_id ASC,
    timestamp ASC,
    transaction_id ASC
LIMIT 20;


-- 2. NUMERACIÓN Y FILTRADO DE LAS PRIMERAS COMPRAS

SELECT
    user_id,
    transaction_id,
    timestamp,
    amount,
    -- Numero cronológicamente las compras
    -- realizadas por cada usuario
    ROW_NUMBER() OVER (
        PARTITION BY user_id
        ORDER BY timestamp ASC, transaction_id ASC
    ) AS numero_compra
FROM
    `sprint3-analytics-denys.sprint3_silver.transactions_clean`
-- Excluyo las transacciones rechazadas
WHERE
    declined = 0
-- Conservo únicamente las tres primeras compras
-- de cada cliente
QUALIFY
    numero_compra <= 3
ORDER BY
    user_id ASC,
    numero_compra ASC;


-- 3. CÁLCULO DE LAS MÉTRICAS DE FIDELIZACIÓN

WITH Primeras_Compras AS (
    SELECT
        user_id,
        timestamp,
        amount,
        -- Numero las compras de cada cliente
        ROW_NUMBER() OVER (
            PARTITION BY user_id
            ORDER BY timestamp ASC, transaction_id ASC
        ) AS numero_compra
    FROM
        `sprint3-analytics-denys.sprint3_silver.transactions_clean`
    -- Excluyo las transacciones rechazadas
    WHERE
        declined = 0
    -- Conservo únicamente las tres primeras compras
    QUALIFY
        numero_compra <= 3
)
SELECT
    user_id,
    -- Obtengo la fecha de la tercera compra
    MAX(
        IF(numero_compra = 3, DATE(timestamp), NULL)
    ) AS fecha_tercera_compra,
    -- Obtengo el importe exacto de la tercera compra
    MAX(
        IF(numero_compra = 3, amount, NULL)
    ) AS importe_tercera_compra,
    -- Calculo el ticket medio de las tres primeras compras
    CAST(ROUND(AVG(amount), 2) AS NUMERIC)
        AS media_tres_primeras
FROM
    Primeras_Compras
-- Agrupo las compras por cliente
GROUP BY
    user_id
-- Conservo los clientes que han alcanzado
-- al menos su tercera compra
HAVING
    COUNT(*) = 3
ORDER BY
    user_id ASC;


-- 4. INFORME FINAL DE FIDELIZACIÓN DE CLIENTES

WITH Primeras_Compras AS (

    SELECT
        user_id,
        timestamp,
        amount,

        ROW_NUMBER() OVER (
            PARTITION BY user_id
            ORDER BY timestamp ASC, transaction_id ASC
        ) AS numero_compra

    FROM
        `sprint3-analytics-denys.sprint3_silver.transactions_clean`

    WHERE
        declined = 0

    QUALIFY
        numero_compra <= 3
),

-- Calculo las métricas utilizando únicamente
-- las tres primeras compras de cada cliente

Metricas_Fidelizacion AS (

    SELECT
        user_id,

        MAX(
            IF(numero_compra = 3, DATE(timestamp), NULL)
        ) AS fecha_tercera_compra,

        MAX(
            IF(numero_compra = 3, amount, NULL)
        ) AS importe_tercera_compra,

        CAST(ROUND(AVG(amount), 2) AS NUMERIC)
            AS media_tres_primeras

    FROM
        Primeras_Compras

    GROUP BY
        user_id

    HAVING
        COUNT(*) = 3
)

-- Selecciono las seis columnas solicitadas
SELECT
    m.user_id,

    -- Concateno el nombre y los apellidos
    CONCAT(u.name, ' ', u.surname) AS nombre_completo,

    u.email,

    -- Incorporo las métricas de fidelización
    m.fecha_tercera_compra,
    m.importe_tercera_compra,
    m.media_tres_primeras

FROM
    Metricas_Fidelizacion AS m

-- Relaciono las métricas con los datos personales
INNER JOIN
    `sprint3-analytics-denys.sprint3_silver.users_combined` AS u

ON
    m.user_id = u.user_id

ORDER BY
    m.user_id ASC;



-- =====================================================
-- SPRINT 4 - NIVEL 3 - EJERCICIO 1
-- DESANIDAMIENTO Y APLANAMIENTO DE DATOS (UNNESTING)
-- =====================================================

-- 1. COMPROBACIÓN DE LAS TABLAS DE ORIGEN

-- Compruebo las columnas y los tipos de datos
-- de las transacciones y del catálogo de productos.

SELECT
    table_name,
    column_name,
    data_type
FROM
    `sprint3-analytics-denys.sprint3_silver.INFORMATION_SCHEMA.COLUMNS`
WHERE
    table_name IN (
        'transactions_clean',
        'products_clean'
    )
ORDER BY
    table_name,
    column_name;


-- 2. DESANIDAMIENTO DEL ARRAY DE PRODUCTOS

SELECT
    -- Selecciono los datos de la transacción
    t.transaction_id,
    t.timestamp,
    t.amount AS total_ticket,

    -- Obtengo el identificador individual del producto
    producto_id AS product_sku

FROM
    `sprint3-analytics-denys.sprint3_silver.transactions_clean` AS t

-- Transformo los elementos del Array en filas individuales
CROSS JOIN
    UNNEST(t.product_ids) AS producto_id

-- Excluyo las transacciones rechazadas
WHERE
    t.declined = 0

ORDER BY
    t.transaction_id ASC
LIMIT 20;

-- 3 Y 4. CRUCE CON EL CATÁLOGO DE PRODUCTOS
-- Y CREACIÓN DE LA TABLA PLANA

-- Creo la tabla plana en la capa Gold
CREATE OR REPLACE TABLE
    `sprint3-analytics-denys.sprint3_gold.dim_transactions_flat`
AS
SELECT
    -- Selecciono los datos de la transacción
    t.transaction_id,
    t.timestamp,
    t.amount AS total_ticket,
    -- Obtengo el identificador individual del producto
    producto_id AS product_sku,
    -- Incorporo el nombre y el precio del producto
    p.name AS product_name,
    p.price AS product_price
FROM
    `sprint3-analytics-denys.sprint3_silver.transactions_clean` AS t
-- Transformo los elementos del Array en filas individuales
CROSS JOIN
    UNNEST(t.product_ids) AS producto_id
-- Relaciono cada producto con el catálogo maestro
INNER JOIN
    `sprint3-analytics-denys.sprint3_silver.products_clean` AS p
-- Establezco la condición de unión
ON
    producto_id = p.product_id
-- Excluyo las transacciones rechazadas
WHERE
    t.declined = 0;


-- =====================================================
-- SPRINT 4 - NIVEL 3 - EJERCICIO 2
-- RANKING DE VENTAS (AGREGACIÓN SIMPLE)
-- =====================================================

-- 1. OBTENCIÓN DEL TOP 5 DE PRODUCTOS MÁS VENDIDOS

SELECT product_name,
    -- Calculo el número de unidades vendidas
    COUNT(*) AS unidades_vendidas
-- Consulto la tabla plana creada en el ejercicio anterior
FROM `sprint3-analytics-denys.sprint3_gold.dim_transactions_flat`
GROUP BY
    product_name
ORDER BY
    unidades_vendidas DESC,
    product_name ASC
LIMIT 5;


-- =====================================================
-- SPRINT 4 - NIVEL 3 - EJERCICIO 3
-- AUTOMATIZACIÓN DEL PIPELINE Y VISUALIZACIÓN
-- =====================================================

-- 1. CREACIÓN DE LA FUNCIÓN PERSISTENTE (UDF)

-- Creo una función reutilizable para centralizar
-- el cálculo del precio con IVA del 21 %.

CREATE OR REPLACE FUNCTION
    `sprint3-analytics-denys.sprint3_gold.calculate_tax`
    (amount NUMERIC)

RETURNS NUMERIC

AS (
    ROUND(amount * NUMERIC '1.21', 2)
);

-- 2. COMPROBACIÓN DE LA FUNCIÓN UDF

-- Compruebo el cálculo del precio con IVA
-- utilizando un importe de ejemplo.

SELECT
    100 AS precio_original,

    `sprint3-analytics-denys.sprint3_gold.calculate_tax`
    (NUMERIC '100') AS precio_con_iva;


-- 3. ACTUALIZACIÓN DE LA TABLA PLANA

CREATE OR REPLACE TABLE
    `sprint3-analytics-denys.sprint3_gold.dim_transactions_flat`
AS
SELECT
    -- Conservo los datos de la transacción
    t.transaction_id,
    t.timestamp,
    t.amount AS total_ticket,
    -- Conservo los datos individuales del producto
    producto_id AS product_sku,
    p.name AS product_name,
    p.price AS product_price,
    -- Aplico la función reutilizable de cálculo del IVA
    `sprint3-analytics-denys.sprint3_gold.calculate_tax`(
        CAST(p.price AS NUMERIC)
    ) AS product_price_tax_inc
FROM
    `sprint3-analytics-denys.sprint3_silver.transactions_clean` AS t
-- Desanido el Array de productos
CROSS JOIN
    UNNEST(t.product_ids) AS producto_id
-- Incorporo los datos del catálogo maestro
INNER JOIN
    `sprint3-analytics-denys.sprint3_silver.products_clean` AS p
ON
    producto_id = p.product_id
-- Excluyo las transacciones rechazadas
WHERE
    t.declined = 0;

















