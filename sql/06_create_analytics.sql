
CREATE SCHEMA IF NOT EXISTS analytics;

-- 01 - Dimensao de hospitais

CREATE TABLE IF NOT EXISTS analytics.dim_hospitals (
    hospital_id INTEGER PRIMARY KEY,
    hospital_name VARCHAR(100) NOT NULL,
    city VARCHAR(100) NOT NULL,
    state CHAR(2) NOT NULL
);

-- 02 - Dimensao de convenios

CREATE TABLE IF NOT EXISTS analytics.dim_insurance_plans (
    insurance_id INTEGER PRIMARY KEY,
    insurance_name VARCHAR(100) NOT NULL
);

-- 03 - Dimensao de setores

CREATE TABLE IF NOT EXISTS analytics.dim_departments (
    department_id INTEGER PRIMARY KEY,
    department_name VARCHAR(100) NOT NULL
);

-- 04 - Dimensao de etapas

CREATE TABLE IF NOT EXISTS analytics.dim_billing_stages (
    stage_id INTEGER PRIMARY KEY,
    stage_number INTEGER NOT NULL,
    stage_name VARCHAR(100) NOT NULL
);

-- 05 - Dimensao calendario

CREATE TABLE IF NOT EXISTS analytics.dim_calendar (
    calendar_date DATE PRIMARY KEY,
    year INTEGER NOT NULL,
    month INTEGER NOT NULL,
    month_name VARCHAR(20) NOT NULL,
    quarter INTEGER NOT NULL,
    semester INTEGER NOT NULL,
    day INTEGER NOT NULL,
    weekday INTEGER NOT NULL,
    weekday_name VARCHAR(20) NOT NULL,
    year_month CHAR(7) NOT NULL
);

-- 06 - Fato de contas hospitalares

CREATE TABLE IF NOT EXISTS analytics.fact_accounts (
    account_id INTEGER PRIMARY KEY,

    hospital_id INTEGER NOT NULL,
    insurance_id INTEGER NOT NULL,
    department_id INTEGER NOT NULL,
    stage_id INTEGER NOT NULL,

    admission_date DATE NOT NULL,
    discharge_date DATE,
    billing_date DATE,
    payment_date DATE,

    attendance_type CHAR(1) NOT NULL,

    account_value NUMERIC(12,2) NOT NULL,
    billed_value NUMERIC(12,2) NOT NULL,
    paid_value NUMERIC(12,2) NOT NULL,

    unbilled_value NUMERIC(12,2) NOT NULL,
    receivable_value NUMERIC(12,2) NOT NULL,
    outstanding_value NUMERIC(12,2) NOT NULL,

    denial_count INTEGER NOT NULL,
    denial_value NUMERIC(14,2) NOT NULL,
    recovered_value NUMERIC(14,2) NOT NULL,
    unrecovered_value NUMERIC(14,2) NOT NULL,
    has_denial BOOLEAN NOT NULL,

    length_of_stay INTEGER,
    days_to_billing INTEGER,
    days_to_payment INTEGER,
    total_cycle_days INTEGER,

    FOREIGN KEY (hospital_id)
        REFERENCES analytics.dim_hospitals(hospital_id),

    FOREIGN KEY (insurance_id)
        REFERENCES analytics.dim_insurance_plans(insurance_id),

    FOREIGN KEY (department_id)
        REFERENCES analytics.dim_departments(department_id),

    FOREIGN KEY (stage_id)
        REFERENCES analytics.dim_billing_stages(stage_id),

    FOREIGN KEY (admission_date)
        REFERENCES analytics.dim_calendar(calendar_date),

    FOREIGN KEY (discharge_date)
        REFERENCES analytics.dim_calendar(calendar_date),

    FOREIGN KEY (billing_date)
        REFERENCES analytics.dim_calendar(calendar_date),

    FOREIGN KEY (payment_date)
        REFERENCES analytics.dim_calendar(calendar_date)
);

-- 07 - Fato de glosas

CREATE TABLE IF NOT EXISTS analytics.fact_denials (
    denial_id INTEGER PRIMARY KEY,
    account_id INTEGER NOT NULL,

    hospital_id INTEGER NOT NULL,
    insurance_id INTEGER NOT NULL,
    department_id INTEGER NOT NULL,
    stage_id INTEGER NOT NULL,

    denial_date DATE NOT NULL,
    denial_reason VARCHAR(100) NOT NULL,
    denial_status VARCHAR(30) NOT NULL,

    denial_value NUMERIC(12,2) NOT NULL,
    recovered_value NUMERIC(12,2) NOT NULL,
    unrecovered_value NUMERIC(12,2) NOT NULL,

    FOREIGN KEY (hospital_id)
        REFERENCES analytics.dim_hospitals(hospital_id),

    FOREIGN KEY (insurance_id)
        REFERENCES analytics.dim_insurance_plans(insurance_id),

    FOREIGN KEY (department_id)
        REFERENCES analytics.dim_departments(department_id),

    FOREIGN KEY (stage_id)
        REFERENCES analytics.dim_billing_stages(stage_id),

    FOREIGN KEY (denial_date)
        REFERENCES analytics.dim_calendar(calendar_date)
);
