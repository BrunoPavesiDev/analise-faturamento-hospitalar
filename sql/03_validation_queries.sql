
-- ==================================================
-- 03. Consultas de validação
-- Projeto: Análise de Faturamento Hospitalar
-- ==================================================


-- ==================================================
-- HOSPITAIS
-- ==================================================

-- Consultar todos os hospitais
SELECT *
FROM hospitals
ORDER BY hospital_id;

-- Consultar nome e cidade
SELECT hospital_name, city
FROM hospitals;

-- Consultar hospitais de São Paulo
SELECT *
FROM hospitals
WHERE state = 'SP';

-- Quantidade total de hospitais
SELECT COUNT(*) AS total_hospitals
FROM hospitals;

-- Quantidade de hospitais por estado
SELECT state, COUNT(*) AS total_hospitals
FROM hospitals
GROUP BY state
ORDER BY total_hospitals DESC;

-- Estados com mais de três hospitais
SELECT state, COUNT(*) AS total_hospitals
FROM hospitals
GROUP BY state
HAVING COUNT(*) > 3
ORDER BY total_hospitals DESC;


-- ==================================================
-- CONVÊNIOS
-- ==================================================

-- Consultar todos os convênios
SELECT *
FROM insurance_plans
ORDER BY insurance_id;

-- Quantidade total de convênios
SELECT COUNT(*) AS total_insurance_plans
FROM insurance_plans;


-- ==================================================
-- SETORES HOSPITALARES
-- ==================================================

-- Consultar todos os setores
SELECT *
FROM departments
ORDER BY department_id;

-- Quantidade total de setores
SELECT COUNT(*) AS total_departments
FROM departments;


-- ==================================================
-- ETAPAS DE FATURAMENTO
-- ==================================================

-- Consultar todas as etapas
SELECT *
FROM billing_stages
ORDER BY stage_number;

-- Quantidade total de etapas
SELECT COUNT(*) AS total_billing_stages
FROM billing_stages;


-- ==================================================
-- CONTAS HOSPITALARES
-- ==================================================

-- Consultar contas hospitalares
SELECT *
FROM hospital_accounts
ORDER BY account_id;

-- Quantidade total de contas
SELECT COUNT(*) AS total_accounts
FROM hospital_accounts;


-- ==================================================
-- VALIDAÇÃO GERAL
-- ==================================================

SELECT
    (SELECT COUNT(*) FROM hospitals) AS hospitals,
    (SELECT COUNT(*) FROM insurance_plans) AS insurance_plans,
    (SELECT COUNT(*) FROM departments) AS departments,
    (SELECT COUNT(*) FROM billing_stages) AS billing_stages,
    (SELECT COUNT(*) FROM hospital_accounts) AS hospital_accounts,
    (SELECT COUNT(*) FROM denials) AS denials;

-- ==================================================
-- GLOSAS HOSPITALARES
-- ==================================================

-- Consultar todas as glosas
SELECT *
FROM denials
ORDER BY denial_id;

-- Quantidade total de glosas
SELECT COUNT(*) AS total_denials
FROM denials;