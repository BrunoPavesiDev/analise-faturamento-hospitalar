
-- ==================================================
-- 02. Inserção dos dados de referência
-- Projeto: Análise de Faturamento Hospitalar
-- ==================================================


-- Cadastro dos hospitais
INSERT INTO hospitals (hospital_name, city, state)
VALUES
    ('Hospital Central', 'São Paulo', 'SP'),
    ('Hospital Norte', 'Guarulhos', 'SP'),
    ('Hospital Sul', 'São Bernardo do Campo', 'SP'),
    ('Hospital Leste', 'Santo André', 'SP'),
    ('Hospital Oeste', 'Osasco', 'SP'),
    ('Hospital das Flores', 'Campinas', 'SP'),
    ('Hospital Horizonte', 'Curitiba', 'PR'),
    ('Hospital Imperial', 'Rio de Janeiro', 'RJ'),
    ('Hospital Santa Aurora', 'Belo Horizonte', 'MG'),
    ('Hospital Vitória', 'Santos', 'SP');


-- Cadastro dos convênios
INSERT INTO insurance_plans (insurance_name)
VALUES
    ('Saúde Prime'),
    ('Vida Integral'),
    ('Bem Estar Saúde'),
    ('MedPlus'),
    ('Global Saúde'),
    ('Essencial Saúde'),
    ('Vital Care'),
    ('Premium Medical');


-- Cadastro dos setores hospitalares
INSERT INTO departments (department_name)
VALUES
    ('Recepção'),
    ('Pronto-Socorro'),
    ('Internação'),
    ('Centro Cirúrgico'),
    ('UTI'),
    ('Ambulatório');


-- Cadastro das etapas de faturamento
INSERT INTO billing_stages (stage_number, stage_name)
VALUES
    (1, 'Recepção'),
    (2, 'Conferência Documental'),
    (3, 'Auditoria Interna'),
    (4, 'Análise de Pendências'),
    (5, 'Codificação'),
    (6, 'Pré-Faturamento'),
    (7, 'Auditoria Externa'),
    (8, 'Faturamento'),
    (9, 'Envio ao Convênio'),
    (10, 'Faturamento Concluído');
