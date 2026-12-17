
import pandas as pd


TABLES = [
    "hospitals",
    "insurance_plans",
    "departments",
    "billing_stages",
    "hospital_accounts",
    "denials"
]


def extract_data(connection):

    data = {}

    for table in TABLES:

        query = f"SELECT * FROM public.{table}"

        df = pd.read_sql(
            query,
            connection,
            coerce_float=False
        )

        data[table] = df

        print(f"{table}: {len(df):,} registros")

    return data
