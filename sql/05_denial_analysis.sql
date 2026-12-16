
-- 01. Quantidade de glosas

SELECT COUNT(*) AS total_glosas
FROM denials;


-- 02. Amostra dos registros

SELECT *
FROM denials
ORDER BY denial_id
LIMIT 100;


-- 03. Indicadores financeiros

SELECT
    COUNT(*) AS quantidade_glosas,
    SUM(denial_value) AS valor_glosado,
    SUM(recovered_value) AS valor_recuperado,
    SUM(denial_value - recovered_value)
        AS saldo_glosado,
    ROUND(
        SUM(recovered_value) * 100.0
        / NULLIF(SUM(denial_value), 0),
        2
    ) AS percentual_recuperacao
FROM denials;


-- 04. Ranking por motivo de glosa

SELECT
    denial_reason,
    COUNT(*) AS quantidade,
    SUM(denial_value) AS valor_glosado,
    SUM(recovered_value) AS valor_recuperado
FROM denials
GROUP BY denial_reason
ORDER BY valor_glosado DESC;


-- 05. Ranking por hospital

SELECT
    h.hospital_name,
    COUNT(d.denial_id) AS quantidade_glosas,
    SUM(d.denial_value) AS valor_glosado,
    SUM(d.recovered_value) AS valor_recuperado,
    SUM(d.denial_value - d.recovered_value)
        AS saldo_glosado
FROM denials d
INNER JOIN hospital_accounts a
    ON d.account_id = a.account_id
INNER JOIN hospitals h
    ON a.hospital_id = h.hospital_id
GROUP BY h.hospital_name
ORDER BY valor_glosado DESC;
