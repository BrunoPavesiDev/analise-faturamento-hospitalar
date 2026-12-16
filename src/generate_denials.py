
import random
from datetime import date, timedelta
from decimal import Decimal

import pandas as pd
from sqlalchemy import text

from database import get_engine


# CONFIGURAÇÕES

random.seed(42)

REFERENCE_DATE = date(2026, 12, 15)
DENIAL_PROBABILITY = 0.15


# MOTIVOS DE GLOSA

DENIAL_REASONS = [
    "Divergência de cobrança",
    "Ausência de autorização",
    "Documentação incompleta",
    "Procedimento sem cobertura",
    "Material não autorizado",
    "Glosa de auditoria",
    "Prazo de apresentação excedido"
]

REASON_WEIGHTS = [25, 20, 15, 15, 10, 10, 5]


# STATUS DE GLOSA

DENIAL_STATUSES = [
    "Pendente",
    "Em Recurso",
    "Recuperada",
    "Parcialmente Recuperada",
    "Perdida"
]

STATUS_WEIGHTS = [25, 25, 20, 15, 15]


# CONVERSÃO MONETÁRIA

def to_cents(value):

    return int(
        Decimal(str(value)) * 100
    )



# GERAÇÃO DE UMA GLOSA

def generate_denial(account):

    billed = to_cents(account["billed_value"])
    paid = to_cents(account["paid_value"])

    receivable = billed - paid

    billing_date = account["billing_date"]

    # Data da glosa

    denial_date = billing_date + timedelta(
        days=random.randint(5, 45)
    )

    if denial_date > REFERENCE_DATE:
        return None

    # Motivo da glosa

    reason = random.choices(
        DENIAL_REASONS,
        weights=REASON_WEIGHTS,
        k=1
    )[0]

    # Status da glosa

    status = random.choices(
        DENIAL_STATUSES,
        weights=STATUS_WEIGHTS,
        k=1
    )[0]

    # Valor máximo: 30% do faturamento

    maximum = billed * 30 // 100

    # Valor mínimo: 2% do faturamento

    minimum = max(1, billed * 2 // 100)

    # Limites conforme o status financeiro

    if status == "Recuperada":

        if pd.isna(account["payment_date"]):
            return None

        if account["payment_date"] < denial_date:
            return None

        maximum = min(maximum, paid)

    elif status == "Parcialmente Recuperada":

        if pd.isna(account["payment_date"]):
            return None

        if account["payment_date"] < denial_date:
            return None

        if receivable <= 0 or paid <= 0:
            return None

        maximum = min(
            maximum,
            receivable + paid
        )

    else:

        maximum = min(maximum, receivable)

    if maximum < minimum:
        return None

    # Sorteia o valor glosado

    denial_value = random.randint(
        minimum,
        maximum
    )

    recovered_value = 0

    # Recuperação integral

    if status == "Recuperada":

        recovered_value = denial_value

    # Recuperação parcial

    elif status == "Parcialmente Recuperada":

        recovery_min = max(
            1,
            denial_value - receivable,
            denial_value * 10 // 100
        )

        recovery_max = min(
            denial_value - 1,
            paid,
            denial_value * 90 // 100
        )

        if recovery_max < recovery_min:
            return None

        recovered_value = random.randint(
            recovery_min,
            recovery_max
        )

    return {
        "account_id": int(account["account_id"]),
        "denial_date": denial_date,
        "denial_reason": reason,
        "denial_value": Decimal(denial_value) / 100,
        "recovered_value": Decimal(recovered_value) / 100,
        "denial_status": status
    }


# VALIDAÇÃO DAS GLOSAS

def validate_denials(df):

    if df.empty:
        raise ValueError("Nenhuma glosa foi gerada.")

    if df["account_id"].duplicated().any():
        raise ValueError("Contas com glosas duplicadas.")

    if (df["denial_value"] <= 0).any():
        raise ValueError("Valor de glosa inválido.")

    if (df["recovered_value"] < 0).any():
        raise ValueError("Recuperação negativa.")

    if (
        df["recovered_value"] > df["denial_value"]
    ).any():

        raise ValueError(
            "Recuperação superior ao valor glosado."
        )

    recovered = df[
        df["denial_status"] == "Recuperada"
    ]

    if (
        recovered["recovered_value"]
        != recovered["denial_value"]
    ).any():

        raise ValueError(
            "Recuperação integral inconsistente."
        )

    partial = df[
        df["denial_status"] == "Parcialmente Recuperada"
    ]

    if (
        (partial["recovered_value"] <= 0)
        | (
            partial["recovered_value"]
            >= partial["denial_value"]
        )
    ).any():

        raise ValueError(
            "Recuperação parcial inconsistente."
        )

    other = df[
        df["denial_status"].isin(
            ["Pendente", "Em Recurso", "Perdida"]
        )
    ]

    if (other["recovered_value"] != 0).any():

        raise ValueError(
            "Status sem recuperação inconsistente."
        )

    print("Validação das glosas concluída!")



# PROGRAMA PRINCIPAL

def main():

    engine = get_engine()

    try:

        with engine.begin() as connection:

            connection.execute(
                text(
                    "LOCK TABLE denials "
                    "IN SHARE ROW EXCLUSIVE MODE"
                )
            )

            existing = connection.execute(
                text("SELECT COUNT(*) FROM denials")
            ).scalar()

            if existing > 0:

                print(f"Já existem {existing} glosas.")

                print(
                    "Carga cancelada para evitar duplicidade."
                )

                return

            query = """
                SELECT
                    a.account_id,
                    a.billed_value,
                    a.paid_value,
                    a.billing_date,
                    a.payment_date

                FROM hospital_accounts a

                INNER JOIN billing_stages s
                    ON a.stage_id = s.stage_id

                WHERE a.billed_value > 0
                    AND a.billing_date IS NOT NULL
                    AND s.stage_number IN (9, 10)

                ORDER BY a.account_id;
            """

            accounts = pd.read_sql(
                query,
                connection,
                coerce_float=False
            )

            print(
                f"Contas elegíveis: {len(accounts):,}"
            )

            denials = []

            selected = 0

            print("Iniciando geração das glosas...")

            for account in accounts.to_dict(orient="records"):

                if random.random() < DENIAL_PROBABILITY:

                    selected += 1

                    denial = generate_denial(account)

                    if denial is not None:

                        denials.append(denial)

            print(f"Contas selecionadas: {selected:,}")

            print(f"Glosas geradas: {len(denials):,}")

            if not denials:

                raise ValueError("Nenhuma glosa elegível.")

            df = pd.DataFrame(denials)

            validate_denials(df)

            print("\nAMOSTRA DAS GLOSAS")

            print(df.head().to_string(index=False))

            print("\nInserindo glosas no PostgreSQL...")

            df.to_sql(
                name="denials",
                con=connection,
                if_exists="append",
                index=False,
                chunksize=5000
            )

            validation_query = """
                SELECT COUNT(*)

                FROM denials d

                INNER JOIN hospital_accounts a
                    ON d.account_id = a.account_id

                WHERE d.denial_value > a.billed_value

                    OR d.recovered_value > a.paid_value

                    OR d.denial_value - d.recovered_value
                        > a.billed_value - a.paid_value

                    OR d.denial_date < a.billing_date

                    OR d.denial_date > :reference_date

                    OR (
                        d.recovered_value > 0
                        AND (
                            a.payment_date IS NULL
                            OR a.payment_date < d.denial_date
                        )
                    );
            """

            invalid = connection.execute(
                text(validation_query),
                {"reference_date": REFERENCE_DATE}
            ).scalar()

            if invalid > 0:

                raise ValueError(
                    f"{invalid} glosas inconsistentes."
                )

            total = connection.execute(
                text("SELECT COUNT(*) FROM denials")
            ).scalar()

            if total != len(df):

                raise ValueError(
                    "Quantidade inserida incorreta."
                )

        print("\nCarga realizada com sucesso!")

        print(f"Total de glosas no banco: {total:,}")

        print(f"Glosas inconsistentes: {invalid}")

    finally:

        engine.dispose()


if __name__ == "__main__":

    main()

