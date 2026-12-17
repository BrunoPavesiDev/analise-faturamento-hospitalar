import pandas as pd
from decimal import Decimal


def integrate_accounts(data):

    accounts = data["hospital_accounts"].copy()

    original_count = len(accounts)
    original_value = accounts["account_value"].sum()

    # Integra os hospitais
    accounts = accounts.merge(
        data["hospitals"][
            ["hospital_id", "hospital_name", "city", "state"]
        ],
        on="hospital_id",
        how="left",
        validate="many_to_one"
    )

    # Integra os convenios
    accounts = accounts.merge(
        data["insurance_plans"][
            ["insurance_id", "insurance_name"]
        ],
        on="insurance_id",
        how="left",
        validate="many_to_one"
    )

    # Integra os setores
    accounts = accounts.merge(
        data["departments"][
            ["department_id", "department_name"]
        ],
        on="department_id",
        how="left",
        validate="many_to_one"
    )

    # Integra as etapas
    accounts = accounts.merge(
        data["billing_stages"][
            ["stage_id", "stage_number", "stage_name"]
        ],
        on="stage_id",
        how="left",
        validate="many_to_one"
    )

    # Valida a quantidade de contas
    if len(accounts) != original_count:
        raise ValueError("Quantidade de contas alterada.")

    # Valida o valor financeiro
    if accounts["account_value"].sum() != original_value:
        raise ValueError("Valor financeiro alterado.")

    # Valida as correspondencias cadastrais
    required_columns = [
        "hospital_name",
        "insurance_name",
        "department_name",
        "stage_name"
    ]

    if accounts[required_columns].isna().any().any():
        raise ValueError("Existem contas sem correspondencia cadastral.")

    return accounts


def integrate_denials(accounts, data):

    original_count = len(accounts)
    original_value = accounts["account_value"].sum()

    denials = data["denials"].copy()

    # Agrupa as glosas por conta
    denials_summary = (
        denials.groupby("account_id", as_index=False)
        .agg(
            denial_count=("denial_id", "count"),
            denial_value=("denial_value", "sum"),
            recovered_value=("recovered_value", "sum")
        )
    )

    # Integra as glosas agrupadas
    accounts = accounts.merge(
        denials_summary,
        on="account_id",
        how="left",
        validate="one_to_one"
    )

    # Preenche valores ausentes
    accounts["denial_count"] = (
        accounts["denial_count"].fillna(0).astype(int)
    )

    accounts["denial_value"] = (
        accounts["denial_value"].fillna(Decimal("0.00"))
    )

    accounts["recovered_value"] = (
        accounts["recovered_value"].fillna(Decimal("0.00"))
    )

    # Valida a quantidade de contas
    if len(accounts) != original_count:
        raise ValueError("Quantidade de contas alterada.")

    # Valida o valor financeiro das contas
    if accounts["account_value"].sum() != original_value:
        raise ValueError("Valor das contas alterado.")

    # Valida a quantidade de glosas
    if accounts["denial_count"].sum() != len(denials):
        raise ValueError("Quantidade de glosas divergente.")

    # Valida o valor glosado
    if accounts["denial_value"].sum() != denials["denial_value"].sum():
        raise ValueError("Valor glosado divergente.")

    # Valida o valor recuperado
    if accounts["recovered_value"].sum() != denials["recovered_value"].sum():
        raise ValueError("Valor recuperado divergente.")

    return accounts


def clean_accounts(accounts):

    accounts = accounts.copy()

    # 01 - Valida campos obrigatorios
    required_columns = [
        "account_id",
        "hospital_id",
        "insurance_id",
        "department_id",
        "stage_id",
        "hospital_name",
        "insurance_name",
        "department_name",
        "stage_name",
        "attendance_type",
        "admission_date",
        "account_value",
        "billed_value",
        "paid_value",
        "denial_count",
        "denial_value",
        "recovered_value"
    ]

    if accounts[required_columns].isna().any().any():
        raise ValueError("Existem campos obrigatorios ausentes.")

    # 02 - Valida duplicidades
    if accounts.duplicated(subset=["account_id"]).any():
        raise ValueError("Existem contas duplicadas.")

    # 03 - Converte os tipos de dados
    integer_columns = [
        "account_id",
        "hospital_id",
        "insurance_id",
        "department_id",
        "stage_id",
        "stage_number",
        "denial_count"
    ]

    for column in integer_columns:
        accounts[column] = accounts[column].astype(int)

    date_columns = [
        "admission_date",
        "discharge_date",
        "billing_date",
        "payment_date"
    ]

    for column in date_columns:
        accounts[column] = pd.to_datetime(
            accounts[column],
            errors="raise"
        )

    # 04 - Padroniza os textos
    text_columns = [
        "hospital_name",
        "insurance_name",
        "department_name",
        "stage_name",
        "city",
        "state",
        "attendance_type"
    ]

    for column in text_columns:
        accounts[column] = accounts[column].str.strip()

    accounts["attendance_type"] = (
        accounts["attendance_type"].str.upper()
    )

    # 05 - Valida os tipos de atendimento
    if not accounts["attendance_type"].isin(
        ["A", "U", "E", "I"]
    ).all():
        raise ValueError("Tipos de atendimento invalidos.")

    # 06 - Valida a sequencia das datas
    invalid_dates = (
        (accounts["discharge_date"] < accounts["admission_date"])
        | (accounts["billing_date"] < accounts["discharge_date"])
        | (accounts["payment_date"] < accounts["billing_date"])
        | (
            accounts["billing_date"].notna()
            & accounts["discharge_date"].isna()
        )
        | (
            accounts["payment_date"].notna()
            & accounts["billing_date"].isna()
        )
    )

    if invalid_dates.any():
        raise ValueError("Existem datas inconsistentes.")

    # 07 - Valida os valores financeiros
    invalid_financial = (
        (accounts["account_value"] < 0)
        | (accounts["billed_value"] < 0)
        | (accounts["paid_value"] < 0)
        | (accounts["denial_value"] < 0)
        | (accounts["recovered_value"] < 0)
        | (accounts["denial_count"] < 0)
        | (accounts["billed_value"] > accounts["account_value"])
        | (accounts["paid_value"] > accounts["billed_value"])
        | (accounts["denial_value"] > accounts["billed_value"])
        | (accounts["recovered_value"] > accounts["denial_value"])
    )

    if invalid_financial.any():
        raise ValueError("Existem inconsistencias financeiras.")

    return accounts


def safe_divide(numerator, denominator):

    if denominator == 0:
        return None

    return numerator / denominator


def create_indicators(accounts):

    accounts = accounts.copy()

    # 01 - Saldo a faturar
    accounts["unbilled_value"] = (
        accounts["account_value"] - accounts["billed_value"]
    )

    # 02 - Saldo bruto a receber
    accounts["receivable_value"] = (
        accounts["billed_value"] - accounts["paid_value"]
    )

    # 03 - Saldo total em aberto
    accounts["outstanding_value"] = (
        accounts["account_value"] - accounts["paid_value"]
    )

    # 04 - Saldo de glosas nao recuperadas
    accounts["unrecovered_value"] = (
        accounts["denial_value"] - accounts["recovered_value"]
    )

    # 05 - Identifica contas com glosas
    accounts["has_denial"] = (
        accounts["denial_count"] > 0
    )

    # 06 - Tempo de permanencia
    accounts["length_of_stay"] = (
        accounts["discharge_date"] - accounts["admission_date"]
    ).dt.days.astype("Int64")

    # 07 - Tempo ate faturamento
    accounts["days_to_billing"] = (
        accounts["billing_date"] - accounts["discharge_date"]
    ).dt.days.astype("Int64")

    # 08 - Tempo ate pagamento
    accounts["days_to_payment"] = (
        accounts["payment_date"] - accounts["billing_date"]
    ).dt.days.astype("Int64")

    # 09 - Tempo total do ciclo
    accounts["total_cycle_days"] = (
        accounts["payment_date"] - accounts["admission_date"]
    ).dt.days.astype("Int64")

    # 10 - Valida os saldos financeiros
    invalid_balance = (
        accounts["unbilled_value"]
        + accounts["receivable_value"]
        != accounts["outstanding_value"]
    )

    if invalid_balance.any():
        raise ValueError("Saldos financeiros divergentes.")

    return accounts


def calculate_kpis(accounts):

    total_accounts = len(accounts)

    total_value = accounts["account_value"].sum()
    total_billed = accounts["billed_value"].sum()
    total_paid = accounts["paid_value"].sum()
    total_denied = accounts["denial_value"].sum()
    total_recovered = accounts["recovered_value"].sum()

    return {
        "total_accounts": total_accounts,

        "total_value": total_value,

        "total_billed": total_billed,

        "total_paid": total_paid,

        "total_denied": total_denied,

        "total_recovered": total_recovered,

        "total_unbilled": accounts["unbilled_value"].sum(),

        "total_receivable": accounts["receivable_value"].sum(),

        "total_outstanding": accounts["outstanding_value"].sum(),

        "total_unrecovered": accounts["unrecovered_value"].sum(),

        "accounts_with_denials": accounts["has_denial"].sum(),

        "ticket_average": safe_divide(
            total_value, total_accounts
        ),

        "billing_rate": safe_divide(
            total_billed, total_value
        ),

        "payment_rate": safe_divide(
            total_paid, total_billed
        ),

        "denial_rate": safe_divide(
            total_denied, total_billed
        ),

        "recovery_rate": safe_divide(
            total_recovered, total_denied
        ),

        "average_length_of_stay": (
            accounts["length_of_stay"].mean()
        ),

        "average_days_to_billing": (
            accounts["days_to_billing"].mean()
        ),

        "average_days_to_payment": (
            accounts["days_to_payment"].mean()
        ),

        "average_total_cycle_days": (
            accounts["total_cycle_days"].mean()
        )
    }
