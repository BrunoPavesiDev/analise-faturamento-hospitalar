
WITH validations AS (

    -- 01 - Quantidade de registros
    SELECT
        1 AS id,
        'Quantidade de registros' AS validacao,
        (
            (SELECT COUNT(*) FROM analytics.dim_hospitals) =
            (SELECT COUNT(*) FROM public.hospitals)

            AND (SELECT COUNT(*) FROM analytics.dim_insurance_plans) =
            (SELECT COUNT(*) FROM public.insurance_plans)

            AND (SELECT COUNT(*) FROM analytics.dim_departments) =
            (SELECT COUNT(*) FROM public.departments)

            AND (SELECT COUNT(*) FROM analytics.dim_billing_stages) =
            (SELECT COUNT(*) FROM public.billing_stages)

            AND (SELECT COUNT(*) FROM analytics.dim_calendar) = 730

            AND (SELECT COUNT(*) FROM analytics.fact_accounts) =
            (SELECT COUNT(*) FROM public.hospital_accounts)

            AND (SELECT COUNT(*) FROM analytics.fact_denials) =
            (SELECT COUNT(*) FROM public.denials)
        ) AS approved

    UNION ALL

    -- 02 - Integridade financeira
    SELECT
        2,
        'Integridade financeira',
        (
            (SELECT SUM(account_value) FROM public.hospital_accounts)
            IS NOT DISTINCT FROM
            (SELECT SUM(account_value) FROM analytics.fact_accounts)

            AND
            (SELECT SUM(billed_value) FROM public.hospital_accounts)
            IS NOT DISTINCT FROM
            (SELECT SUM(billed_value) FROM analytics.fact_accounts)

            AND
            (SELECT SUM(paid_value) FROM public.hospital_accounts)
            IS NOT DISTINCT FROM
            (SELECT SUM(paid_value) FROM analytics.fact_accounts)
        )

    UNION ALL

    -- 03 - Contas duplicadas
    SELECT
        3,
        'Contas duplicadas',
        NOT EXISTS (
            SELECT account_id
            FROM analytics.fact_accounts
            GROUP BY account_id
            HAVING COUNT(*) > 1
        )

    UNION ALL

    -- 04 - Glosas duplicadas
    SELECT
        4,
        'Glosas duplicadas',
        NOT EXISTS (
            SELECT denial_id
            FROM analytics.fact_denials
            GROUP BY denial_id
            HAVING COUNT(*) > 1
        )

    UNION ALL

    -- 05 - Consistencia dos saldos
    SELECT
        5,
        'Consistencia dos saldos',
        NOT EXISTS (
            SELECT 1
            FROM analytics.fact_accounts
            WHERE unbilled_value + receivable_value
                  <> outstanding_value

               OR unbilled_value
                  <> account_value - billed_value

               OR receivable_value
                  <> billed_value - paid_value

               OR outstanding_value
                  <> account_value - paid_value

               OR unrecovered_value
                  <> denial_value - recovered_value
        )

    UNION ALL

    -- 06 - Integridade das glosas
    SELECT
        6,
        'Integridade das glosas',
        (
            (SELECT SUM(denial_value) FROM public.denials)
            IS NOT DISTINCT FROM
            (SELECT SUM(denial_value) FROM analytics.fact_denials)

            AND
            (SELECT SUM(recovered_value) FROM public.denials)
            IS NOT DISTINCT FROM
            (SELECT SUM(recovered_value) FROM analytics.fact_denials)
        )

    UNION ALL

    -- 07 - Contas sem hospital correspondente
    SELECT
        7,
        'Integridade dos hospitais',
        NOT EXISTS (
            SELECT 1
            FROM analytics.fact_accounts AS f
            LEFT JOIN analytics.dim_hospitals AS d
                ON f.hospital_id = d.hospital_id
            WHERE d.hospital_id IS NULL
        )

    UNION ALL

    -- 08 - Glosas sem conta correspondente
    SELECT
        8,
        'Integridade das contas e glosas',
        NOT EXISTS (
            SELECT 1
            FROM analytics.fact_denials AS d
            LEFT JOIN analytics.fact_accounts AS a
                ON d.account_id = a.account_id
            WHERE a.account_id IS NULL
        )
)

SELECT
    id,
    validacao,
    CASE
        WHEN approved THEN 'OK'
        ELSE 'ERRO'
    END AS resultado
FROM validations
ORDER BY id;
