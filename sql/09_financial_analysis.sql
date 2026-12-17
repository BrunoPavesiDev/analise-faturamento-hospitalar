
-- =====================================================
-- ANALISE FINANCEIRA
-- Projeto: Analise de Faturamento Hospitalar
-- =====================================================


-- 01 - Resumo financeiro consolidado

SELECT
    COUNT(*) AS total_contas,

    SUM(account_value) AS valor_total,
    SUM(billed_value) AS valor_faturado,
    SUM(paid_value) AS valor_recebido,

    SUM(unbilled_value) AS saldo_a_faturar,
    SUM(receivable_value) AS saldo_a_receber,
    SUM(outstanding_value) AS saldo_em_aberto,

    ROUND(AVG(account_value), 2) AS ticket_medio

FROM analytics.fact_accounts;


-- 02 - Indicadores financeiros percentuais

SELECT
    ROUND(
        SUM(billed_value) * 100.0
        / NULLIF(SUM(account_value), 0),
        2
    ) AS taxa_faturamento,

    ROUND(
        SUM(paid_value) * 100.0
        / NULLIF(SUM(billed_value), 0),
        2
    ) AS taxa_recebimento,

    ROUND(
        SUM(paid_value) * 100.0
        / NULLIF(SUM(account_value), 0),
        2
    ) AS taxa_realizacao_financeira,

    ROUND(
        SUM(outstanding_value) * 100.0
        / NULLIF(SUM(account_value), 0),
        2
    ) AS taxa_saldo_em_aberto,

    ROUND(
        SUM(unbilled_value) * 100.0
        / NULLIF(SUM(account_value), 0),
        2
    ) AS taxa_saldo_a_faturar

FROM analytics.fact_accounts;


-- 03 - Situacao financeira das contas

WITH classified_accounts AS (

    SELECT
        account_id,
        account_value,
        billed_value,
        paid_value,
        outstanding_value,

        CASE
            WHEN outstanding_value = 0
                THEN 'Quitada'

            WHEN billed_value = 0
                THEN 'Nao faturada'

            WHEN paid_value = 0
                THEN 'Faturada sem recebimento'

            ELSE 'Parcialmente recebida'

        END AS situacao_financeira

    FROM analytics.fact_accounts

)

SELECT
    situacao_financeira,

    COUNT(*) AS quantidade_contas,

    SUM(account_value) AS valor_total,
    SUM(billed_value) AS valor_faturado,
    SUM(paid_value) AS valor_recebido,
    SUM(outstanding_value) AS saldo_em_aberto

FROM classified_accounts

GROUP BY situacao_financeira
ORDER BY saldo_em_aberto DESC;


-- 04 - Indicadores de glosas

SELECT
    COUNT(*) AS total_contas,

    COUNT(*) FILTER (
        WHERE has_denial = TRUE
    ) AS contas_com_glosas,

    SUM(denial_count) AS quantidade_glosas,

    SUM(denial_value) AS valor_glosado,
    SUM(recovered_value) AS valor_recuperado,
    SUM(unrecovered_value) AS valor_nao_recuperado,

    ROUND(
        SUM(denial_value) * 100.0
        / NULLIF(SUM(billed_value), 0),
        2
    ) AS taxa_glosa,

    ROUND(
        SUM(recovered_value) * 100.0
        / NULLIF(SUM(denial_value), 0),
        2
    ) AS taxa_recuperacao,

    ROUND(
        COUNT(*) FILTER (
            WHERE has_denial = TRUE
        ) * 100.0
        / NULLIF(COUNT(*), 0),
        2
    ) AS percentual_contas_glosadas

FROM analytics.fact_accounts;


-- 05 - Aging do saldo bruto a receber
-- Data de referencia: 15/12/2026

WITH pending_accounts AS (

    SELECT
        account_id,
        receivable_value,

        DATE '2026-12-15' - billing_date
            AS dias_desde_faturamento

    FROM analytics.fact_accounts

    WHERE receivable_value > 0
      AND billing_date IS NOT NULL

),

classified_accounts AS (

    SELECT
        account_id,
        receivable_value,
        dias_desde_faturamento,

        CASE
            WHEN dias_desde_faturamento <= 30 THEN 1
            WHEN dias_desde_faturamento <= 60 THEN 2
            WHEN dias_desde_faturamento <= 90 THEN 3
            WHEN dias_desde_faturamento <= 180 THEN 4
            ELSE 5
        END AS faixa_id,

        CASE
            WHEN dias_desde_faturamento <= 30
                THEN '0 a 30 dias'

            WHEN dias_desde_faturamento <= 60
                THEN '31 a 60 dias'

            WHEN dias_desde_faturamento <= 90
                THEN '61 a 90 dias'

            WHEN dias_desde_faturamento <= 180
                THEN '91 a 180 dias'

            ELSE 'Acima de 180 dias'

        END AS faixa_aging

    FROM pending_accounts

)

SELECT
    faixa_aging,

    COUNT(*) AS quantidade_contas,

    SUM(receivable_value) AS saldo_a_receber,

    ROUND(
        AVG(dias_desde_faturamento), 2
    ) AS media_dias,

    ROUND(
        SUM(receivable_value) * 100.0
        / NULLIF(
            (SELECT SUM(receivable_value)
             FROM pending_accounts),
            0
        ),
        2
    ) AS percentual_saldo

FROM classified_accounts

GROUP BY faixa_id, faixa_aging
ORDER BY faixa_id;


-- 06 - Contas com maiores saldos em aberto

SELECT
    a.account_id,
    h.hospital_name,
    i.insurance_name,
    s.stage_name,

    a.account_value,
    a.billed_value,
    a.paid_value,

    a.unbilled_value,
    a.receivable_value,
    a.outstanding_value

FROM analytics.fact_accounts AS a

JOIN analytics.dim_hospitals AS h
    ON a.hospital_id = h.hospital_id

JOIN analytics.dim_insurance_plans AS i
    ON a.insurance_id = i.insurance_id

JOIN analytics.dim_billing_stages AS s
    ON a.stage_id = s.stage_id

WHERE a.outstanding_value > 0

ORDER BY
    a.outstanding_value DESC,
    a.account_id

LIMIT 20;


-- 07 - Validacao dos saldos financeiros

SELECT
    SUM(unbilled_value) AS saldo_a_faturar,
    SUM(receivable_value) AS saldo_a_receber,
    SUM(outstanding_value) AS saldo_em_aberto,

    SUM(unbilled_value)
        + SUM(receivable_value)
        - SUM(outstanding_value)
        AS diferenca_financeira,

    COUNT(*) FILTER (
        WHERE unbilled_value + receivable_value
            <> outstanding_value
    ) AS contas_inconsistentes

FROM analytics.fact_accounts;
