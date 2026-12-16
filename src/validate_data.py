
import pandas as pd

from database import get_engine


def main():

    engine = get_engine()

    try:

        query = """
        SELECT
            COUNT(*) AS total_accounts,
            SUM(account_value) AS total_value,
            SUM(billed_value) AS billed_value,
            SUM(paid_value) AS paid_value,
            SUM(account_value - billed_value) AS unbilled_value,
            SUM(billed_value - paid_value) AS receivable_value
        FROM hospital_accounts;
        """

        df = pd.read_sql(query, engine)

        print("\nINDICADORES FINANCEIROS")
        print(df.to_string(index=False))

        query_hospitals = """
        SELECT
            h.hospital_name,
            COUNT(*) AS total_accounts,
            SUM(a.account_value) AS total_value
        FROM hospital_accounts a
        INNER JOIN hospitals h
            ON a.hospital_id = h.hospital_id
        GROUP BY h.hospital_name
        ORDER BY total_value DESC;
        """

        hospitals = pd.read_sql(
            query_hospitals,
            engine
        )

        print("\nRANKING POR HOSPITAL")
        print(hospitals.to_string(index=False))

        query_validation = """
        SELECT COUNT(*) AS invalid_accounts
        FROM hospital_accounts
        WHERE paid_value > billed_value
           OR billed_value > account_value
           OR paid_value < 0
           OR billed_value < 0
           OR account_value < 0;
        """

        validation = pd.read_sql(
            query_validation,
            engine
        )

        print("\nCONTAS FINANCEIRAMENTE INVÁLIDAS")
        print(validation.to_string(index=False))

    finally:

        engine.dispose()


if __name__ == "__main__":
    main()
