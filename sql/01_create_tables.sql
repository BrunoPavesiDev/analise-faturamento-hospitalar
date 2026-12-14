
-- ==================================================
-- 01. Criação das tabelas
-- Projeto: Análise de Faturamento Hospitalar
-- ==================================================


-- Tabela de hospitais
CREATE TABLE hospitals (
    hospital_id INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    hospital_name VARCHAR(100) NOT NULL UNIQUE,
    city VARCHAR(100) NOT NULL,
    state CHAR(2) NOT NULL,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP
);


-- Tabela de convênios
CREATE TABLE insurance_plans (
    insurance_id INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    insurance_name VARCHAR(100) NOT NULL UNIQUE,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP
);


-- Tabela de setores hospitalares
CREATE TABLE departments (
    department_id INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    department_name VARCHAR(100) NOT NULL UNIQUE,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP
);


-- Tabela de etapas de faturamento
CREATE TABLE billing_stages (
    stage_id INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    stage_number INTEGER NOT NULL UNIQUE,
    stage_name VARCHAR(100) NOT NULL UNIQUE,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CHECK (stage_number BETWEEN 1 AND 10)
);


-- Tabela de contas hospitalares
CREATE TABLE hospital_accounts (
    account_id INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,

    hospital_id INTEGER NOT NULL,
    insurance_id INTEGER NOT NULL,
    department_id INTEGER NOT NULL,
    stage_id INTEGER NOT NULL,

    admission_date DATE NOT NULL,
    discharge_date DATE,

    attendance_type CHAR(1) NOT NULL,

    account_value NUMERIC(12,2) NOT NULL,
    billed_value NUMERIC(12,2) NOT NULL DEFAULT 0,
    paid_value NUMERIC(12,2) NOT NULL DEFAULT 0,

    billing_date DATE,
    payment_date DATE,

    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,

    FOREIGN KEY (hospital_id) REFERENCES hospitals(hospital_id),
    FOREIGN KEY (insurance_id) REFERENCES insurance_plans(insurance_id),
    FOREIGN KEY (department_id) REFERENCES departments(department_id),
    FOREIGN KEY (stage_id) REFERENCES billing_stages(stage_id),

    CHECK (attendance_type IN ('A', 'U', 'E', 'I')),
    CHECK (account_value >= 0),
    CHECK (billed_value >= 0),
    CHECK (paid_value >= 0),
    CHECK (discharge_date >= admission_date),
    CHECK (billing_date >= discharge_date),
    CHECK (payment_date >= billing_date)
);


CREATE TABLE denials (
    denial_id INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,

    account_id INTEGER NOT NULL,

    denial_date DATE NOT NULL,
    denial_reason VARCHAR(100) NOT NULL,

    denial_value NUMERIC(12,2) NOT NULL,
    recovered_value NUMERIC(12,2) NOT NULL DEFAULT 0,

    denial_status VARCHAR(20) NOT NULL DEFAULT 'Pendente',

    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,

    FOREIGN KEY (account_id)
        REFERENCES hospital_accounts(account_id),

    CHECK (denial_value > 0),
    CHECK (recovered_value >= 0),
    CHECK (recovered_value <= denial_value),

    CHECK (denial_status IN (
        'Pendente',
        'Em Recurso',
        'Recuperada',
        'Parcialmente Recuperada',
        'Perdida'
    ))
);
