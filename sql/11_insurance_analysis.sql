
-- =====================================================
-- ANALISE POR CONVENIO
-- Projeto: Analise de Faturamento Hospitalar
-- =====================================================


-- 01 - Consolidacao por convenio

WITH insurance_summary AS (

    SELECT
        i.insurance_id,
        i.insurance_name,

        COUNT(*) AS quantidade_contas,

        SUM(a.account_value) AS valor_total,
        SUM(a.billed_value) AS valor_faturado,
        SUM(a.paid_value) AS valor_recebido,

        SUM(a.unbilled_value) AS saldo_a_faturar,
        SUM(a.receivable_value) AS saldo_a_receber,
        SUM(a.outstanding_value) AS saldo_em_aberto,

        SUM(a.denial_value) AS valor_glosado,
        SUM(a.recovered_value) AS valor_recuperado,

        COUNT(a.payment_date) AS contas_com_pagamento,

        AVG(a.days_to_payment) AS prazo_medio_pagamento,

        COALESCE(
            SUM(a.receivable_value) FILTER (
                WHERE a.receivable_value > 0
                  AND DATE '2026-12-15'
                      - a.billing_date > 180
            ),
            0
        ) AS saldo_antigo

    FROM analytics.fact_accounts AS a

    JOIN analytics.dim_insurance_plans AS i
        ON a.insurance_id = i.insurance_id

    GROUP BY
        i.insurance_id,
        i.insurance_name

),


-- 02 - Indicadores percentuais

insurance_kpis AS (

    SELECT
        *,

        valor_faturado * 100.0
            / NULLIF(valor_total, 0)
            AS taxa_faturamento,

        valor_recebido * 100.0
            / NULLIF(valor_faturado, 0)
            AS taxa_recebimento,

        valor_glosado * 100.0
            / NULLIF(valor_faturado, 0)
            AS taxa_glosa,

        valor_recuperado * 100.0
            / NULLIF(valor_glosado, 0)
            AS taxa_recuperacao,

        saldo_antigo * 100.0
            / NULLIF(saldo_a_receber, 0)
            AS percentual_saldo_antigo

    FROM insurance_summary

),


-- 03 - Rankings gerais

insurance_rankings AS (

    SELECT
        *,

        RANK() OVER (
            ORDER BY saldo_a_receber DESC
        ) AS ranking_receber,

        RANK() OVER (
            ORDER BY taxa_recebimento ASC NULLS LAST
        ) AS ranking_menor_recebimento,

        RANK() OVER (
            ORDER BY taxa_glosa DESC NULLS LAST
        ) AS ranking_maior_glosa,

        RANK() OVER (
            ORDER BY
                prazo_medio_pagamento DESC NULLS LAST
        ) AS ranking_prazo,

        saldo_a_receber * 100.0
            / NULLIF(
                SUM(saldo_a_receber) OVER (),
                0
            ) AS percentual_saldo

    FROM insurance_kpis

),


-- 04 - Consolidacao por hospital e convenio

hospital_insurance_summary AS (

    SELECT
        h.hospital_id,
        h.hospital_name,

        i.insurance_id,
        i.insurance_name,

        SUM(a.receivable_value) AS saldo_a_receber

    FROM analytics.fact_accounts AS a

    JOIN analytics.dim_hospitals AS h
        ON a.hospital_id = h.hospital_id

    JOIN analytics.dim_insurance_plans AS i
        ON a.insurance_id = i.insurance_id

    GROUP BY
        h.hospital_id,
        h.hospital_name,
        i.insurance_id,
        i.insurance_name

),


-- 05 - Ranking independente por hospital

hospital_insurance_rankings AS (

    SELECT
        *,

        ROW_NUMBER() OVER (
            PARTITION BY hospital_id
            ORDER BY
                saldo_a_receber DESC,
                insurance_id
        ) AS posicao,

        saldo_a_receber * 100.0
            / NULLIF(
                SUM(saldo_a_receber) OVER (
                    PARTITION BY hospital_id
                ),
                0
            ) AS percentual_hospital

    FROM hospital_insurance_summary

),


-- 06 - Resultado consolidado para analise

consolidated_results AS (

    SELECT
        1 AS ordem_bloco,
        ranking_receber AS ordem_linha,

        'Convenio' AS analise,
        insurance_name AS convenio,
        'Rede' AS hospital,

        quantidade_contas AS contas,

        ROUND(
            valor_total / 1000000.0, 2
        ) AS total_mi,

        ROUND(
            saldo_a_receber / 1000000.0, 2
        ) AS receber_mi,

        ROUND(
            saldo_em_aberto / 1000000.0, 2
        ) AS aberto_mi,

        ROUND(taxa_faturamento, 2) AS fat_pct,
        ROUND(taxa_recebimento, 2) AS receb_pct,
        ROUND(taxa_glosa, 2) AS glosa_pct,
        ROUND(taxa_recuperacao, 2) AS recup_pct,

        ROUND(
            prazo_medio_pagamento, 2
        ) AS prazo_dias,

        ROUND(
            saldo_antigo / 1000000.0, 2
        ) AS antigo_mi,

        ROUND(
            percentual_saldo_antigo, 2
        ) AS antigo_pct,

        ROUND(
            percentual_saldo, 2
        ) AS participacao_pct

    FROM insurance_rankings

    UNION ALL

    SELECT
        2,
        hospital_id::BIGINT,

        'Lider por hospital',
        insurance_name,
        hospital_name,

        NULL::BIGINT,
        NULL::NUMERIC,

        ROUND(
            saldo_a_receber / 1000000.0, 2
        ),

        NULL::NUMERIC,
        NULL::NUMERIC,
        NULL::NUMERIC,
        NULL::NUMERIC,
        NULL::NUMERIC,
        NULL::NUMERIC,
        NULL::NUMERIC,
        NULL::NUMERIC,

        ROUND(percentual_hospital, 2)

    FROM hospital_insurance_rankings

    WHERE posicao = 1

)


-- 07 - Apresentacao final

SELECT
    analise,
    convenio,
    hospital,
    contas,
    total_mi,
    receber_mi,
    aberto_mi,
    fat_pct,
    receb_pct,
    glosa_pct,
    recup_pct,
    prazo_dias,
    antigo_mi,
    antigo_pct,
    participacao_pct

FROM consolidated_results

ORDER BY
    ordem_bloco,
    ordem_linha,
    convenio;
