
-- =====================================================
-- ANALISE EXPLORATORIA DE DADOS
-- Projeto: Analise de Faturamento Hospitalar
-- =====================================================


-- 01 - Granularidade das contas

SELECT
    COUNT(*) AS total_registros,
    COUNT(account_id) AS contas_preenchidas,
    COUNT(DISTINCT account_id) AS contas_distintas
FROM analytics.fact_accounts;


-- 02 - Granularidade das glosas

SELECT
    COUNT(*) AS total_registros,
    COUNT(DISTINCT denial_id) AS glosas_distintas,
    COUNT(DISTINCT account_id) AS contas_com_glosas
FROM analytics.fact_denials;


-- 03 - Cobertura das dimensoes

SELECT
    COUNT(DISTINCT hospital_id) AS hospitais,
    COUNT(DISTINCT insurance_id) AS convenios,
    COUNT(DISTINCT department_id) AS setores,
    COUNT(DISTINCT stage_id) AS etapas,
    COUNT(DISTINCT attendance_type) AS tipos_atendimento
FROM analytics.fact_accounts;


-- 04 - Periodo dos dados

SELECT
    MIN(admission_date) AS primeira_entrada,
    MAX(admission_date) AS ultima_entrada,
    MIN(discharge_date) AS primeira_alta,
    MAX(discharge_date) AS ultima_alta,
    MIN(billing_date) AS primeiro_faturamento,
    MAX(billing_date) AS ultimo_faturamento,
    MIN(payment_date) AS primeiro_pagamento,
    MAX(payment_date) AS ultimo_pagamento
FROM analytics.fact_accounts;


-- 05 - Estatisticas descritivas

SELECT
    COUNT(*) AS total_contas,
    SUM(account_value) AS valor_total,
    MIN(account_value) AS menor_conta,
    MAX(account_value) AS maior_conta,
    ROUND(AVG(account_value), 2) AS media,
    ROUND(
        STDDEV_SAMP(account_value), 2
    ) AS desvio_padrao
FROM analytics.fact_accounts;


-- 06 - Mediana e percentis

SELECT
    ROUND(
        PERCENTILE_CONT(0.25)
        WITHIN GROUP (ORDER BY account_value)::NUMERIC,
        2
    ) AS percentil_25,

    ROUND(
        PERCENTILE_CONT(0.50)
        WITHIN GROUP (ORDER BY account_value)::NUMERIC,
        2
    ) AS mediana,

    ROUND(
        PERCENTILE_CONT(0.75)
        WITHIN GROUP (ORDER BY account_value)::NUMERIC,
        2
    ) AS percentil_75,

    ROUND(
        PERCENTILE_CONT(0.90)
        WITHIN GROUP (ORDER BY account_value)::NUMERIC,
        2
    ) AS percentil_90

FROM analytics.fact_accounts;


-- 07 - Distribuicao por tipo de atendimento

SELECT
    attendance_type,

    CASE attendance_type
        WHEN 'A' THEN 'Ambulatorio'
        WHEN 'U' THEN 'Urgencia'
        WHEN 'E' THEN 'Externo'
        WHEN 'I' THEN 'Internacao'
        ELSE 'Nao identificado'
    END AS tipo_atendimento,

    COUNT(*) AS quantidade_contas,
    SUM(account_value) AS valor_total,
    ROUND(AVG(account_value), 2) AS ticket_medio,

    ROUND(
        COUNT(*) * 100.0
        / NULLIF(
            (SELECT COUNT(*)
             FROM analytics.fact_accounts),
            0
        ),
        2
    ) AS percentual_contas

FROM analytics.fact_accounts

GROUP BY attendance_type
ORDER BY valor_total DESC;


-- 08 - Distribuicao por faixa de valor

WITH classified_accounts AS (

    SELECT
        account_id,
        account_value,

        CASE
            WHEN account_value < 1000 THEN 1
            WHEN account_value < 10000 THEN 2
            WHEN account_value < 50000 THEN 3
            ELSE 4
        END AS faixa_id,

        CASE
            WHEN account_value < 1000
                THEN 'Abaixo de 1 mil'
            WHEN account_value < 10000
                THEN '1 mil a menos de 10 mil'
            WHEN account_value < 50000
                THEN '10 mil a menos de 50 mil'
            ELSE '50 mil ou mais'
        END AS faixa_valor

    FROM analytics.fact_accounts

)

SELECT
    faixa_valor,
    COUNT(*) AS quantidade_contas,
    SUM(account_value) AS valor_total,
    ROUND(AVG(account_value), 2) AS ticket_medio,

    ROUND(
        COUNT(*) * 100.0
        / NULLIF(
            (SELECT COUNT(*)
             FROM analytics.fact_accounts),
            0
        ),
        2
    ) AS percentual_contas

FROM classified_accounts

GROUP BY faixa_id, faixa_valor
ORDER BY faixa_id;


-- 09 - Investigacao de valores ausentes

SELECT
    COUNT(*) AS total_contas,

    COUNT(*) - COUNT(discharge_date)
        AS contas_sem_alta,

    COUNT(*) - COUNT(billing_date)
        AS contas_sem_faturamento,

    COUNT(*) - COUNT(payment_date)
        AS contas_sem_pagamento

FROM analytics.fact_accounts;
