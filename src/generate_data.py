
import random
from datetime import date, timedelta

import pandas as pd
from faker import Faker
from sqlalchemy import text

from database import get_engine

# Configurações da geração
TOTAL_ACCOUNTS = 100_000
START_DATE = date(2025, 1, 1)
REFERENCE_DATE = date(2026, 12, 15)

random.seed(42)
Faker.seed(42)

fake = Faker("pt_BR")

VALUE_RANGES = {
    "A": (100, 5000),
    "U": (300, 15000),
    "I": (3000, 150000),
    "E": (100, 3000)
}


def generate_account(
    hospitals,
    insurances,
    departments,
    stages
):

    # Tipo de atendimento
    attendance_type = random.choices(
        ["A", "U", "I", "E"],
        weights=[40, 30, 20, 10],
        k=1
    )[0]

    # Valor da conta
    minimum, maximum = VALUE_RANGES[attendance_type]

    account_value = round(
        random.uniform(minimum, maximum), 2
    )

    # Etapa de faturamento
    stage_number = random.choices(
        list(range(1, 11)),
        weights=[5, 4, 4, 5, 3, 4, 5, 5, 5, 60],
        k=1
    )[0]

    # Datas
    admission_date = fake.date_between(
        start_date=START_DATE,
        end_date=REFERENCE_DATE
    )

    if attendance_type == "I":
        stay_days = random.randint(1, 20)
    else:
        stay_days = 0

    discharge_date = admission_date + timedelta(
        days=stay_days
    )

    billing_date = None
    payment_date = None

    billed_value = 0.0
    paid_value = 0.0

    # Paciente ainda internado
    if discharge_date > REFERENCE_DATE:
        discharge_date = None
        stage_number = 1

    # Contas nas etapas de faturamento
    if discharge_date is not None and stage_number >= 8:

        candidate_date = discharge_date + timedelta(
            days=random.randint(1, 30)
        )

        if candidate_date <= REFERENCE_DATE:

            billing_date = candidate_date
            billed_value = account_value

        else:
            stage_number = 7

    # Pagamentos de contas concluídas
    if stage_number == 10 and billing_date is not None:

        candidate_date = billing_date + timedelta(
            days=random.randint(15, 60)
        )

        if candidate_date <= REFERENCE_DATE:

            payment_type = random.choices(
                ["total", "partial", "pending"],
                weights=[75, 15, 10],
                k=1
            )[0]

            if payment_type == "total":
                paid_value = billed_value
                payment_date = candidate_date

            elif payment_type == "partial":
                paid_value = round(
                    billed_value * random.uniform(0.3, 0.9),
                    2
                )
                payment_date = candidate_date

    return {
        "hospital_id": random.choice(hospitals),
        "insurance_id": random.choice(insurances),
        "department_id": random.choice(departments),
        "stage_id": stages[stage_number],
        "admission_date": admission_date,
        "discharge_date": discharge_date,
        "attendance_type": attendance_type,
        "account_value": account_value,
        "billed_value": billed_value,
        "paid_value": paid_value,
        "billing_date": billing_date,
        "payment_date": payment_date
    }


def validate_accounts(df):

    if len(df) != TOTAL_ACCOUNTS:
        raise ValueError("Quantidade incorreta de contas.")

    if (df["account_value"] < 0).any():
        raise ValueError("Existem contas negativas.")

    if (df["billed_value"] < 0).any():
        raise ValueError("Existem faturamentos negativos.")

    if (df["paid_value"] < 0).any():
        raise ValueError("Existem pagamentos negativos.")

    if (df["billed_value"] > df["account_value"]).any():
        raise ValueError("Faturamento superior à conta.")

    if (df["paid_value"] > df["billed_value"]).any():
        raise ValueError("Pagamento superior ao faturamento.")

    date_columns = [
        "admission_date",
        "discharge_date",
        "billing_date",
        "payment_date"
    ]

    dates = df[date_columns].apply(pd.to_datetime)

    for column in date_columns:

        if (dates[column] > pd.Timestamp(REFERENCE_DATE)).any():
            raise ValueError(f"Data futura encontrada: {column}")

    for previous, current in zip(
        date_columns, date_columns[1:]
    ):

        invalid = dates[current].notna() & (
            dates[previous].isna()
            | (dates[current] < dates[previous])
        )

        if invalid.any():
            raise ValueError("Sequência de datas inválida.")

    print("Validação concluída com sucesso!")


def main():

    engine = get_engine()

    try:

        with engine.begin() as connection:

            # Impede duas cargas simultâneas
            connection.execute(text(
                "LOCK TABLE hospital_accounts "
                "IN SHARE ROW EXCLUSIVE MODE"
            ))

            # Evita inserir contas duplicadas em nova execução
            existing = connection.execute(
                text("SELECT COUNT(*) FROM hospital_accounts")
            ).scalar()

            if existing > 0:
                print(f"Já existem {existing} contas no banco.")
                print("Carga cancelada para evitar duplicidade.")
                return

            # Consultando as chaves estrangeiras reais
            hospitals = pd.read_sql(
                "SELECT hospital_id FROM hospitals ORDER BY hospital_id",
                connection
            )["hospital_id"].tolist()

            insurances = pd.read_sql(
                "SELECT insurance_id FROM insurance_plans ORDER BY insurance_id",
                connection
            )["insurance_id"].tolist()

            departments = pd.read_sql(
                "SELECT department_id FROM departments ORDER BY department_id",
                connection
            )["department_id"].tolist()

            stages_df = pd.read_sql(
                "SELECT stage_number, stage_id FROM billing_stages",
                connection
            )

            stages = dict(zip(
                stages_df["stage_number"],
                stages_df["stage_id"]
            ))

            if not hospitals or not insurances or not departments:
                raise ValueError("Tabelas de referência vazias.")

            if set(stages) != set(range(1, 11)):
                raise ValueError("Etapas de faturamento incompletas.")

            accounts = []

            print("Iniciando geração das contas...")

            for number in range(TOTAL_ACCOUNTS):

                account = generate_account(
                    hospitals,
                    insurances,
                    departments,
                    stages
                )

                accounts.append(account)

                if (number + 1) % 10_000 == 0:
                    print(f"{number + 1:,} contas geradas")

            # Transformando a lista em DataFrame
            df = pd.DataFrame(accounts)

            print("\nAMOSTRA DOS DADOS")
            print(df.head().to_string(index=False))

            # Validando os registros
            validate_accounts(df)

            print("\nInserindo contas no PostgreSQL...")

            df.to_sql(
                name="hospital_accounts",
                con=connection,
                if_exists="append",
                index=False,
                chunksize=5000
            )

            total = connection.execute(
                text("SELECT COUNT(*) FROM hospital_accounts")
            ).scalar()

            if total != TOTAL_ACCOUNTS:
                raise ValueError("Quantidade inserida incorreta.")

        # A transação foi confirmada
        print("\nCarga realizada com sucesso!")
        print(f"Total de contas no banco: {total:,}")

    finally:

        engine.dispose()


if __name__ == "__main__":
    main()
