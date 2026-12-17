-- ==================================================
-- SQL AVANCADO
-- Projeto: Analise de Faturamento Hospitalar
-- ==================================================

-- 01 - Base de contas

WITH base AS (

    SELECT
        account_id,
        hospital_id,
        attendance_type,
        account_value,
        outstanding_value
    FROM analytics.fact_accounts

),

-- 02 - Contas acima da media geral

acima_media AS (

    SELECT *
    FROM base
    WHERE account_value > (
        SELECT AVG(account_value)
        FROM base
    )

),

-- 03 - Ranking geral das contas em aberto

ranking_geral AS (

    SELECT
        account_id,
        hospital_id,
        outstanding_value,

        ROW_NUMBER() OVER (
            ORDER BY outstanding_value DESC,
                     account_id
        ) AS numero_linha,

        RANK() OVER (
            ORDER BY outstanding_value DESC
        ) AS ranking,

        DENSE_RANK() OVER (
            ORDER BY outstanding_value DESC
        ) AS ranking_denso

    FROM base
    WHERE outstanding_value > 0

),

-- 04 - Ranking por hospital

ranking_hospital AS (

    SELECT
        account_id,
        hospital_id,
        outstanding_value,

        ROW_NUMBER() OVER (
            PARTITION BY hospital_id
            ORDER BY outstanding_value DESC,
                     account_id
        ) AS posicao

    FROM base
    WHERE outstanding_value > 0

),

top5_hospital AS (

    SELECT *
    FROM ranking_hospital
    WHERE posicao <= 5

),

-- 05 - Analise de Pareto

pareto AS (

    SELECT
        account_id,
        outstanding_value,

        SUM(outstanding_value) OVER (
            ORDER BY outstanding_value DESC,
                     account_id
            ROWS BETWEEN UNBOUNDED PRECEDING
                AND CURRENT ROW
        ) AS saldo_acumulado,

        SUM(outstanding_value) OVER ()
            AS saldo_total,

        COUNT(*) OVER ()
            AS total_contas_abertas

    FROM base
    WHERE outstanding_value > 0

),

pareto_prioritario AS (

    SELECT *
    FROM pareto

    WHERE saldo_acumulado - outstanding_value
        < saldo_total * 0.80

),

-- 06 - Quartis gerais

quartis AS (

    SELECT

        PERCENTILE_CONT(0.25)
            WITHIN GROUP (
                ORDER BY account_value
            )::NUMERIC AS q1,

        PERCENTILE_CONT(0.75)
            WITHIN GROUP (
                ORDER BY account_value
            )::NUMERIC AS q3

    FROM base

),

-- 07 - Limites do IQR geral

limites_gerais AS (

    SELECT
        q1,
        q3,
        q3 - q1 AS iqr,

        q1 - 1.5 * (q3 - q1)
            AS limite_inferior,

        q3 + 1.5 * (q3 - q1)
            AS limite_superior

    FROM quartis

),

outliers_gerais AS (

    SELECT b.*
    FROM base AS b

    CROSS JOIN limites_gerais AS l

    WHERE b.account_value < l.limite_inferior
       OR b.account_value > l.limite_superior

),

-- 08 - Quartis por tipo de atendimento

quartis_tipo AS (

    SELECT
        attendance_type,

        PERCENTILE_CONT(0.25)
            WITHIN GROUP (
                ORDER BY account_value
            )::NUMERIC AS q1,

        PERCENTILE_CONT(0.75)
            WITHIN GROUP (
                ORDER BY account_value
            )::NUMERIC AS q3

    FROM base
    GROUP BY attendance_type

),

limites_tipo AS (

    SELECT
        attendance_type,

        q1 - 1.5 * (q3 - q1)
            AS limite_inferior,

        q3 + 1.5 * (q3 - q1)
            AS limite_superior

    FROM quartis_tipo

),

outliers_tipo AS (

    SELECT b.*
    FROM base AS b

    INNER JOIN limites_tipo AS l
        ON b.attendance_type = l.attendance_type

    WHERE b.account_value < l.limite_inferior
       OR b.account_value > l.limite_superior

),

-- 09 - Classificacao por quartis

grupos AS (

    SELECT
        account_id,
        account_value,

        NTILE(4) OVER (
            ORDER BY account_value, account_id
        ) AS grupo

    FROM base

),

resumo_grupos AS (

    SELECT
        grupo,
        COUNT(*) AS quantidade,
        SUM(account_value) AS valor_total,
        AVG(account_value) AS ticket_medio

    FROM grupos
    GROUP BY grupo

),

-- 10 - Consolidacao dos indicadores

indicadores AS (

    SELECT
        1 AS ordem,
        'Total de contas' AS indicador,
        COUNT(*)::NUMERIC AS resultado
    FROM base

    UNION ALL

    SELECT
        2,
        'Contas acima da media',
        COUNT(*)::NUMERIC
    FROM acima_media

    UNION ALL

    SELECT
        3,
        'Media geral das contas',
        ROUND(AVG(account_value), 2)
    FROM base

    UNION ALL

    SELECT
        4,
        'Contas com saldo em aberto',
        COUNT(*)::NUMERIC
    FROM ranking_geral

    UNION ALL

    SELECT
        5,
        'Maior saldo individual',
        MAX(outstanding_value)
    FROM ranking_geral

    UNION ALL

    SELECT
        6,
        'Total de contas no Top 5 por hospital',
        COUNT(*)::NUMERIC
    FROM top5_hospital

    UNION ALL

    SELECT
        7,
        'Saldo do Top 5 por hospital',
        SUM(outstanding_value)
    FROM top5_hospital

    UNION ALL

    SELECT
        8,
        'Contas necessarias para atingir 80%',
        COUNT(*)::NUMERIC
    FROM pareto_prioritario

    UNION ALL

    SELECT
        9,
        'Percentual de contas priorizadas',
        ROUND(
            COUNT(*) * 100.0 /
            NULLIF(MAX(total_contas_abertas), 0),
            2
        )
    FROM pareto_prioritario

    UNION ALL

    SELECT
        10,
        'Saldo das contas priorizadas',
        SUM(outstanding_value)
    FROM pareto_prioritario

    UNION ALL

    SELECT
        11,
        'Percentual do saldo priorizado',
        ROUND(
            SUM(outstanding_value) * 100.0 /
            NULLIF(MAX(saldo_total), 0),
            4
        )
    FROM pareto_prioritario

    UNION ALL

    SELECT
        12,
        'Primeiro quartil - Q1',
        ROUND(q1, 2)
    FROM limites_gerais

    UNION ALL

    SELECT
        13,
        'Terceiro quartil - Q3',
        ROUND(q3, 2)
    FROM limites_gerais

    UNION ALL

    SELECT
        14,
        'Intervalo interquartil - IQR',
        ROUND(iqr, 2)
    FROM limites_gerais

    UNION ALL

    SELECT
        15,
        'Limite inferior IQR',
        ROUND(limite_inferior, 2)
    FROM limites_gerais

    UNION ALL

    SELECT
        16,
        'Limite superior IQR',
        ROUND(limite_superior, 2)
    FROM limites_gerais

    UNION ALL

    SELECT
        17,
        'Outliers gerais',
        COUNT(*)::NUMERIC
    FROM outliers_gerais

    UNION ALL

    SELECT
        18,
        'Outliers por tipo de atendimento',
        COUNT(*)::NUMERIC
    FROM outliers_tipo

    UNION ALL

    SELECT
        18 + grupo,
        'NTILE - Grupo ' || grupo || ' - Contas',
        quantidade::NUMERIC
    FROM resumo_grupos

    UNION ALL

    SELECT
        22 + grupo,
        'NTILE - Grupo ' || grupo || ' - Valor',
        valor_total
    FROM resumo_grupos

    UNION ALL

    SELECT
        26 + grupo,
        'NTILE - Grupo ' || grupo || ' - Ticket',
        ROUND(ticket_medio, 2)
    FROM resumo_grupos

)

-- 11 - Resultado final

SELECT
    indicador,
    resultado
FROM indicadores
ORDER BY ordem;