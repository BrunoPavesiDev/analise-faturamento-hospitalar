
-- =====================================================
-- ANALISE POR SETOR E ETAPA
-- Projeto: Analise de Faturamento Hospitalar
-- =====================================================


-- 01 - Base de analise

WITH account_base AS (

    SELECT
        a.*,
        d.department_name,
        s.stage_number,
        s.stage_name

    FROM analytics.fact_accounts AS a

    JOIN analytics.dim_departments AS d
        ON a.department_id = d.department_id

    JOIN analytics.dim_billing_stages AS s
        ON a.stage_id = s.stage_id

),


-- 02 - Consolidacao por setor e etapa

grouped_summary AS (

    SELECT

        CASE
            WHEN GROUPING(department_name) = 0
                THEN 'Setor'
            ELSE 'Etapa'
        END AS analise,

        CASE
            WHEN GROUPING(department_name) = 0
                THEN department_name
            ELSE stage_name
        END AS categoria,

        stage_number,

        COUNT(*) AS total_contas,

        COUNT(*) FILTER (
            WHERE unbilled_value > 0
        ) AS contas_pendentes,

        COUNT(*) FILTER (
            WHERE receivable_value > 0
        ) AS contas_a_receber,

        SUM(account_value) AS valor_total,

        SUM(billed_value) AS valor_faturado,

        SUM(unbilled_value) AS saldo_a_faturar,

        SUM(receivable_value) AS saldo_a_receber,

        SUM(outstanding_value) AS saldo_em_aberto,

        AVG(days_to_billing) AS prazo_faturamento,

        COALESCE(
            SUM(unbilled_value) FILTER (
                WHERE unbilled_value > 0
                  AND DATE '2026-12-15'
                      - discharge_date > 30
            ),
            0
        ) AS saldo_antigo

    FROM account_base

    GROUP BY GROUPING SETS (
        (department_name),
        (stage_number, stage_name)
    )

),


-- 03 - Indicadores e rankings

grouped_kpis AS (

    SELECT
        *,

        contas_pendentes * 100.0
            / NULLIF(total_contas, 0)
            AS taxa_pendencia,

        valor_faturado * 100.0
            / NULLIF(valor_total, 0)
            AS taxa_faturamento,

        saldo_a_faturar * 100.0
            / NULLIF(
                SUM(saldo_a_faturar) OVER (
                    PARTITION BY analise
                ),
                0
            ) AS participacao,

        RANK() OVER (
            PARTITION BY analise
            ORDER BY saldo_a_faturar DESC
        ) AS ranking

    FROM grouped_summary

),


-- 04 - Cruzamento de setor e etapa

department_stage_summary AS (

    SELECT
        department_id,
        department_name,
        stage_id,
        stage_number,
        stage_name,

        COUNT(*) AS total_contas,

        COUNT(*) FILTER (
            WHERE unbilled_value > 0
        ) AS contas_pendentes,

        SUM(unbilled_value) AS saldo_a_faturar

    FROM account_base

    GROUP BY
        department_id,
        department_name,
        stage_id,
        stage_number,
        stage_name

),


-- 05 - Etapa lider dentro de cada setor

department_stage_rankings AS (

    SELECT
        *,

        ROW_NUMBER() OVER (
            PARTITION BY department_id
            ORDER BY
                saldo_a_faturar DESC,
                stage_number,
                stage_id
        ) AS posicao,

        saldo_a_faturar * 100.0
            / NULLIF(
                SUM(saldo_a_faturar) OVER (
                    PARTITION BY department_id
                ),
                0
            ) AS participacao

    FROM department_stage_summary

),


-- 06 - Consolidacao dos resultados

consolidated_results AS (

    SELECT

        CASE
            WHEN analise = 'Setor' THEN 1
            ELSE 2
        END AS ordem_bloco,

        analise,
        categoria,
        stage_number AS etapa,
        total_contas,
        contas_pendentes,
        contas_a_receber,

        ROUND(
            valor_total / 1000000.0, 2
        ) AS total_mi,

        ROUND(
            saldo_a_faturar / 1000000.0, 2
        ) AS faturar_mi,

        ROUND(
            saldo_a_receber / 1000000.0, 2
        ) AS receber_mi,

        ROUND(
            saldo_em_aberto / 1000000.0, 2
        ) AS aberto_mi,

        ROUND(taxa_pendencia, 2) AS pend_pct,

        ROUND(taxa_faturamento, 2) AS fat_pct,

        ROUND(
            prazo_faturamento, 2
        ) AS prazo_dias,

        ROUND(
            saldo_antigo / 1000000.0, 2
        ) AS antigo_mi,

        ROUND(
            participacao, 2
        ) AS part_pct,

        ranking

    FROM grouped_kpis

    UNION ALL

    SELECT
        3,

        'Lider por setor',

        department_name || ' - ' || stage_name,

        stage_number,
        total_contas,
        contas_pendentes,

        NULL::BIGINT,
        NULL::NUMERIC,

        ROUND(
            saldo_a_faturar / 1000000.0, 2
        ),

        NULL::NUMERIC,
        NULL::NUMERIC,

        ROUND(
            contas_pendentes * 100.0
            / NULLIF(total_contas, 0),
            2
        ),

        NULL::NUMERIC,
        NULL::NUMERIC,
        NULL::NUMERIC,

        ROUND(participacao, 2),

        posicao

    FROM department_stage_rankings

    WHERE posicao = 1

)


-- 07 - Apresentacao final

SELECT
    analise,
    categoria,
    etapa,
    total_contas,
    contas_pendentes,
    contas_a_receber,
    total_mi,
    faturar_mi,
    receber_mi,
    aberto_mi,
    pend_pct,
    fat_pct,
    prazo_dias,
    antigo_mi,
    part_pct,
    ranking

FROM consolidated_results

ORDER BY
    ordem_bloco,

    CASE
        WHEN ordem_bloco = 2 THEN etapa
        ELSE ranking
    END,

    categoria;
