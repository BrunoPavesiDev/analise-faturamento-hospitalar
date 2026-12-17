
-- =====================================================
-- ANALISE POR HOSPITAL
-- Projeto: Analise de Faturamento Hospitalar
-- =====================================================


-- 01 - Consolidacao dos indicadores por hospital

WITH hospital_summary AS (

    SELECT
        h.hospital_id,
        h.hospital_name,

        COUNT(*) AS quantidade_contas,

        SUM(a.account_value) AS valor_total,
        SUM(a.billed_value) AS valor_faturado,
        SUM(a.paid_value) AS valor_recebido,

        SUM(a.unbilled_value) AS saldo_a_faturar,
        SUM(a.receivable_value) AS saldo_a_receber,
        SUM(a.outstanding_value) AS saldo_em_aberto,

        SUM(a.denial_value) AS valor_glosado,
        SUM(a.recovered_value) AS valor_recuperado,

        SUM(a.receivable_value) FILTER (
            WHERE a.receivable_value > 0
              AND DATE '2026-12-15'
                  - a.billing_date > 180
        ) AS saldo_antigo

    FROM analytics.fact_accounts AS a

    JOIN analytics.dim_hospitals AS h
        ON a.hospital_id = h.hospital_id

    GROUP BY
        h.hospital_id,
        h.hospital_name

),


-- 02 - Calculo dos indicadores percentuais

hospital_kpis AS (

    SELECT
        *,

        ROUND(
            valor_total
            / NULLIF(quantidade_contas, 0),
            2
        ) AS ticket_medio,

        ROUND(
            valor_faturado * 100.0
            / NULLIF(valor_total, 0),
            2
        ) AS taxa_faturamento,

        ROUND(
            valor_recebido * 100.0
            / NULLIF(valor_faturado, 0),
            2
        ) AS taxa_recebimento,

        ROUND(
            valor_glosado * 100.0
            / NULLIF(valor_faturado, 0),
            2
        ) AS taxa_glosa,

        ROUND(
            valor_recuperado * 100.0
            / NULLIF(valor_glosado, 0),
            2
        ) AS taxa_recuperacao,

        ROUND(
            COALESCE(saldo_antigo, 0) * 100.0
            / NULLIF(saldo_a_receber, 0),
            2
        ) AS percentual_saldo_antigo

    FROM hospital_summary

),


-- 03 - Rankings e concentracao financeira

hospital_rankings AS (

    SELECT
        *,

        RANK() OVER (
            ORDER BY saldo_em_aberto DESC
        ) AS ranking_saldo,

        RANK() OVER (
            ORDER BY
                taxa_faturamento ASC NULLS LAST
        ) AS ranking_menor_faturamento,

        RANK() OVER (
            ORDER BY
                taxa_glosa DESC NULLS LAST
        ) AS ranking_maior_glosa,

        ROUND(
            saldo_em_aberto * 100.0
            / NULLIF(
                SUM(saldo_em_aberto) OVER (),
                0
            ),
            2
        ) AS percentual_saldo,

        ROUND(
            SUM(saldo_em_aberto) OVER (
                ORDER BY
                    saldo_em_aberto DESC,
                    hospital_id

                ROWS BETWEEN UNBOUNDED PRECEDING
                AND CURRENT ROW
            ) * 100.0
            / NULLIF(
                SUM(saldo_em_aberto) OVER (),
                0
            ),
            2
        ) AS percentual_acumulado

    FROM hospital_kpis

)


-- 04 - Resultado consolidado
-- Valores financeiros apresentados em milhoes

SELECT
    ranking_saldo AS posicao,
    hospital_name AS hospital,
    quantidade_contas AS contas,

    ROUND(
        valor_total / 1000000.0, 2
    ) AS total_mi,

    ROUND(
        saldo_a_faturar / 1000000.0, 2
    ) AS a_faturar_mi,

    ROUND(
        saldo_a_receber / 1000000.0, 2
    ) AS a_receber_mi,

    ROUND(
        saldo_em_aberto / 1000000.0, 2
    ) AS em_aberto_mi,

    taxa_faturamento AS fat_pct,
    taxa_recebimento AS receb_pct,
    taxa_glosa AS glosa_pct,
    taxa_recuperacao AS recup_pct,

    ROUND(
        COALESCE(saldo_antigo, 0)
        / 1000000.0, 2
    ) AS antigo_mi,

    percentual_saldo_antigo AS antigo_pct,

    percentual_saldo AS saldo_pct,
    percentual_acumulado AS acum_pct,

    ranking_menor_faturamento AS rank_menor_fat,
    ranking_maior_glosa AS rank_maior_glosa

FROM hospital_rankings

ORDER BY
    ranking_saldo,
    hospital_id;
