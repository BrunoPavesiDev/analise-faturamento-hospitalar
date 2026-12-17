
-- =====================================================
-- ANALISE TEMPORAL
-- Projeto: Analise de Faturamento Hospitalar
-- =====================================================


-- 01 - Calendario mensal

WITH monthly_calendar AS (

    SELECT DISTINCT
        DATE_TRUNC(
            'month', calendar_date
        )::DATE AS mes,

        year AS ano

    FROM analytics.dim_calendar

    WHERE calendar_date <= DATE '2026-12-15'

),


-- 02 - Contas por mes de entrada

admission_summary AS (

    SELECT
        DATE_TRUNC(
            'month', admission_date
        )::DATE AS mes,

        COUNT(*) AS total_contas,

        SUM(account_value) AS valor_total,

        SUM(unbilled_value) AS saldo_a_faturar,

        SUM(receivable_value) AS saldo_a_receber,

        SUM(outstanding_value) AS saldo_em_aberto

    FROM analytics.fact_accounts

    GROUP BY mes

),


-- 03 - Faturamento por mes do evento

billing_summary AS (

    SELECT
        DATE_TRUNC(
            'month', billing_date
        )::DATE AS mes,

        COUNT(*) AS contas_faturadas,

        SUM(billed_value) AS valor_faturado

    FROM analytics.fact_accounts

    WHERE billing_date IS NOT NULL

    GROUP BY mes

),


-- 04 - Recebimentos por mes do evento

payment_summary AS (

    SELECT
        DATE_TRUNC(
            'month', payment_date
        )::DATE AS mes,

        COUNT(*) AS contas_recebidas,

        SUM(paid_value) AS valor_recebido

    FROM analytics.fact_accounts

    WHERE payment_date IS NOT NULL

    GROUP BY mes

),


-- 05 - Glosas por mes do evento

denial_summary AS (

    SELECT
        DATE_TRUNC(
            'month', denial_date
        )::DATE AS mes,

        COUNT(*) AS quantidade_glosas,

        SUM(denial_value) AS valor_glosado,

        SUM(recovered_value) AS valor_recuperado

    FROM analytics.fact_denials

    GROUP BY mes

),


-- 06 - Integracao dos indicadores

monthly_summary AS (

    SELECT
        c.mes,
        c.ano,

        CASE
            WHEN c.mes + INTERVAL '1 month'
                - INTERVAL '1 day'
                > DATE '2026-12-15'
            THEN 'Parcial'
            ELSE 'Completo'
        END AS status_mes,

        COALESCE(
            a.total_contas, 0
        ) AS total_contas,

        COALESCE(
            a.valor_total, 0
        ) AS valor_total,

        COALESCE(
            a.saldo_a_faturar, 0
        ) AS saldo_a_faturar,

        COALESCE(
            a.saldo_a_receber, 0
        ) AS saldo_a_receber,

        COALESCE(
            a.saldo_em_aberto, 0
        ) AS saldo_em_aberto,

        COALESCE(
            b.contas_faturadas, 0
        ) AS contas_faturadas,

        COALESCE(
            b.valor_faturado, 0
        ) AS valor_faturado,

        COALESCE(
            p.contas_recebidas, 0
        ) AS contas_recebidas,

        COALESCE(
            p.valor_recebido, 0
        ) AS valor_recebido,

        COALESCE(
            d.quantidade_glosas, 0
        ) AS quantidade_glosas,

        COALESCE(
            d.valor_glosado, 0
        ) AS valor_glosado,

        COALESCE(
            d.valor_recuperado, 0
        ) AS valor_recuperado

    FROM monthly_calendar AS c

    LEFT JOIN admission_summary AS a
        ON c.mes = a.mes

    LEFT JOIN billing_summary AS b
        ON c.mes = b.mes

    LEFT JOIN payment_summary AS p
        ON c.mes = p.mes

    LEFT JOIN denial_summary AS d
        ON c.mes = d.mes

),


-- 07 - Funcoes de janela

temporal_indicators AS (

    SELECT
        *,

        LAG(valor_faturado) OVER (
            ORDER BY mes
        ) AS faturamento_anterior,

        LAG(valor_faturado, 12) OVER (
            ORDER BY mes
        ) AS faturamento_ano_anterior,

        LAG(valor_recebido) OVER (
            ORDER BY mes
        ) AS recebimento_anterior,

        AVG(valor_faturado) OVER (
            ORDER BY mes
            ROWS BETWEEN 2 PRECEDING
                AND CURRENT ROW
        ) AS media_movel_3m,

        SUM(valor_faturado) OVER (
            PARTITION BY ano
            ORDER BY mes
            ROWS BETWEEN UNBOUNDED PRECEDING
                AND CURRENT ROW
        ) AS faturamento_ytd,

        SUM(valor_recebido) OVER (
            PARTITION BY ano
            ORDER BY mes
            ROWS BETWEEN UNBOUNDED PRECEDING
                AND CURRENT ROW
        ) AS recebimento_ytd

    FROM monthly_summary

)


-- 08 - Apresentacao final

SELECT
    TO_CHAR(mes, 'YYYY-MM') AS mes,

    status_mes,

    total_contas AS contas,

    ROUND(
        valor_total / 1000000.0, 2
    ) AS total_mi,

    ROUND(
        valor_faturado / 1000000.0, 2
    ) AS fat_mi,

    ROUND(
        valor_recebido / 1000000.0, 2
    ) AS receb_mi,

    ROUND(
        saldo_a_faturar / 1000000.0, 2
    ) AS a_faturar_mi,

    ROUND(
        saldo_a_receber / 1000000.0, 2
    ) AS a_receber_mi,

    ROUND(
        saldo_em_aberto / 1000000.0, 2
    ) AS aberto_mi,

    ROUND(
        valor_glosado / 1000000.0, 2
    ) AS glosa_mi,

    CASE
        WHEN status_mes = 'Completo'
        THEN ROUND(
            (valor_faturado - faturamento_anterior)
            * 100.0
            / NULLIF(faturamento_anterior, 0),
            2
        )
    END AS fat_mom_pct,

    CASE
        WHEN status_mes = 'Completo'
        THEN ROUND(
            (valor_faturado - faturamento_ano_anterior)
            * 100.0
            / NULLIF(faturamento_ano_anterior, 0),
            2
        )
    END AS fat_yoy_pct,

    CASE
        WHEN status_mes = 'Completo'
        THEN ROUND(
            (valor_recebido - recebimento_anterior)
            * 100.0
            / NULLIF(recebimento_anterior, 0),
            2
        )
    END AS receb_mom_pct,

    CASE
        WHEN status_mes = 'Completo'
        THEN ROUND(
            media_movel_3m / 1000000.0, 2
        )
    END AS media_3m_mi,

    ROUND(
        faturamento_ytd / 1000000.0, 2
    ) AS fat_ytd_mi,

    ROUND(
        recebimento_ytd / 1000000.0, 2
    ) AS receb_ytd_mi

FROM temporal_indicators

ORDER BY mes;
