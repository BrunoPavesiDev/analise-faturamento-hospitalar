
import pandas as pd

from sqlalchemy import text
from src.etl.validate import validate_analytics


def create_calendar():

    calendar = pd.DataFrame({
        "calendar_date": pd.date_range(
            start="2025-01-01",
            end="2026-12-31",
            freq="D"
        )
    })

    month_names = [
        "Janeiro", "Fevereiro", "Marco",
        "Abril", "Maio", "Junho",
        "Julho", "Agosto", "Setembro",
        "Outubro", "Novembro", "Dezembro"
    ]

    weekday_names = [
        "Segunda-feira", "Terca-feira",
        "Quarta-feira", "Quinta-feira",
        "Sexta-feira", "Sabado", "Domingo"
    ]

    dates = calendar["calendar_date"].dt

    calendar["year"] = dates.year
    calendar["month"] = dates.month

    calendar["month_name"] = dates.month.map(
        dict(enumerate(month_names, start=1))
    )

    calendar["quarter"] = dates.quarter

    calendar["semester"] = (
        (dates.month - 1) // 6 + 1
    )

    calendar["day"] = dates.day
    calendar["weekday"] = dates.weekday + 1

    calendar["weekday_name"] = dates.weekday.map(
        dict(enumerate(weekday_names))
    )

    calendar["year_month"] = dates.strftime("%Y-%m")
    calendar["calendar_date"] = dates.date

    return calendar


def prepare_dimensions(data):

    dimensions = {

        "dim_hospitals": data["hospitals"][
            ["hospital_id", "hospital_name", "city", "state"]
        ].copy(),

        "dim_insurance_plans": data["insurance_plans"][
            ["insurance_id", "insurance_name"]
        ].copy(),

        "dim_departments": data["departments"][
            ["department_id", "department_name"]
        ].copy(),

        "dim_billing_stages": data["billing_stages"][
            ["stage_id", "stage_number", "stage_name"]
        ].copy(),

        "dim_calendar": create_calendar()
    }

    return dimensions


def prepare_fact_accounts(accounts):

    columns = [
        "account_id",
        "hospital_id",
        "insurance_id",
        "department_id",
        "stage_id",
        "admission_date",
        "discharge_date",
        "billing_date",
        "payment_date",
        "attendance_type",
        "account_value",
        "billed_value",
        "paid_value",
        "unbilled_value",
        "receivable_value",
        "outstanding_value",
        "denial_count",
        "denial_value",
        "recovered_value",
        "unrecovered_value",
        "has_denial",
        "length_of_stay",
        "days_to_billing",
        "days_to_payment",
        "total_cycle_days"
    ]

    return accounts[columns].copy()


def prepare_fact_denials(accounts, data):

    denials = data["denials"].copy()

    account_columns = [
        "account_id",
        "hospital_id",
        "insurance_id",
        "department_id",
        "stage_id"
    ]

    denials = denials.merge(
        accounts[account_columns],
        on="account_id",
        how="left",
        validate="many_to_one"
    )

    required_columns = [
        "hospital_id",
        "insurance_id",
        "department_id",
        "stage_id"
    ]

    if denials[required_columns].isna().any().any():

        raise ValueError(
            "Existem glosas sem conta correspondente."
        )

    denials["unrecovered_value"] = (
        denials["denial_value"]
        - denials["recovered_value"]
    )

    columns = [
        "denial_id",
        "account_id",
        "hospital_id",
        "insurance_id",
        "department_id",
        "stage_id",
        "denial_date",
        "denial_reason",
        "denial_status",
        "denial_value",
        "recovered_value",
        "unrecovered_value"
    ]

    return denials[columns].copy()


def prepare_analytics_tables(accounts, data):

    tables = prepare_dimensions(data)

    tables["fact_accounts"] = prepare_fact_accounts(
        accounts
    )

    tables["fact_denials"] = prepare_fact_denials(
        accounts, data
    )

    return tables


def load_analytics_tables(engine, tables):

    load_order = [
        "dim_hospitals",
        "dim_insurance_plans",
        "dim_departments",
        "dim_billing_stages",
        "dim_calendar",
        "fact_accounts",
        "fact_denials"
    ]

    with engine.begin() as connection:

        print("Transacao iniciada.")

        # 01 - Limpeza das tabelas analiticas
        connection.execute(text("""
            TRUNCATE TABLE
                analytics.fact_denials,
                analytics.fact_accounts,
                analytics.dim_hospitals,
                analytics.dim_insurance_plans,
                analytics.dim_departments,
                analytics.dim_billing_stages,
                analytics.dim_calendar
        """))

        print("Tabelas analiticas limpas.")

        # 02 - Insercao dos registros
        for table_name in load_order:

            df = tables[table_name]

            df.to_sql(
                name=table_name,
                con=connection,
                schema="analytics",
                if_exists="append",
                index=False,
                chunksize=1000
            )

            print(
                f"{table_name}: "
                f"{len(df):,} registros enviados"
            )

        # 03 - Validacao das quantidades
        for table_name in load_order:

            expected_count = len(tables[table_name])

            actual_count = connection.execute(
                text(
                    f"SELECT COUNT(*) "
                    f"FROM analytics.{table_name}"
                )
            ).scalar_one()

            if actual_count != expected_count:

                raise ValueError(
                    f"Quantidade divergente em {table_name}."
                )

        # 04 - Validacao financeira
        financial_columns = {

            "fact_accounts": [
                "account_value",
                "billed_value",
                "paid_value",
                "unbilled_value",
                "receivable_value",
                "outstanding_value",
                "denial_value",
                "recovered_value",
                "unrecovered_value"
            ],

            "fact_denials": [
                "denial_value",
                "recovered_value",
                "unrecovered_value"
            ]
        }

        for table_name, columns in financial_columns.items():

            for column in columns:

                expected_value = tables[table_name][column].sum()

                actual_value = connection.execute(
                    text(
                        f"SELECT COALESCE(SUM({column}), 0) "
                        f"FROM analytics.{table_name}"
                    )
                ).scalar_one()

                if actual_value != expected_value:

                    raise ValueError(
                        f"Valor divergente: "
                        f"{table_name}.{column}"
                    )

        print("Quantidade de registros: OK")
        print("Integridade financeira: OK")

        # 05 - Validacao automatizada antes do COMMIT
        validate_analytics(connection)

    print("Transacao confirmada.")
    print("CARGA ANALITICA CONCLUIDA COM SUCESSO!")
