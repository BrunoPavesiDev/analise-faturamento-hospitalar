
from pandas.errors import DatabaseError
from sqlalchemy import text
from sqlalchemy.exc import IntegrityError

from src.database import get_engine
from src.etl.extract import extract_data

from src.etl.transform import (
    integrate_accounts,
    integrate_denials,
    clean_accounts,
    create_indicators
)

from src.etl.load import (
    prepare_analytics_tables,
    load_analytics_tables
)


def get_snapshot(engine):

    query = text("""
        SELECT
            (SELECT COUNT(*)
             FROM analytics.fact_accounts) AS total_accounts,

            (SELECT COUNT(*)
             FROM analytics.fact_denials) AS total_denials,

            (SELECT COUNT(*)
             FROM analytics.dim_hospitals) AS total_hospitals,

            (SELECT SUM(account_value)
             FROM analytics.fact_accounts) AS total_value,

            (SELECT SUM(outstanding_value)
             FROM analytics.fact_accounts) AS outstanding_value,

            (SELECT SUM(denial_value)
             FROM analytics.fact_denials) AS denial_value
    """)

    with engine.connect() as connection:

        result = connection.execute(query).mappings().one()

        return dict(result)


def get_sqlstate(error):

    current_error = error

    while current_error is not None:

        original_error = getattr(
            current_error, "orig", current_error
        )

        code = getattr(original_error, "pgcode", None)

        if code is not None:
            return code

        current_error = current_error.__cause__

    return None


def main():

    engine = get_engine()

    try:

        print("INICIANDO TESTE DE ROLLBACK")

        # 01 - Registra o estado inicial
        before = get_snapshot(engine)

        print("\nESTADO ANTES DO TESTE")

        for key, value in before.items():
            print(f"{key}: {value}")

        if before["total_accounts"] == 0:
            raise RuntimeError("Base analitica vazia.")

        # 02 - Prepara os dados
        with engine.connect() as connection:

            connection = connection.execution_options(
                isolation_level="REPEATABLE READ"
            )

            with connection.begin():

                connection.execute(
                    text("SET TRANSACTION READ ONLY")
                )

                data = extract_data(connection)

        accounts = integrate_accounts(data)
        accounts = integrate_denials(accounts, data)
        accounts = clean_accounts(accounts)
        accounts = create_indicators(accounts)

        tables = prepare_analytics_tables(accounts, data)

        # 03 - Provoca uma chave primaria duplicada
        hospitals = tables["dim_hospitals"].copy()

        hospitals.loc[
            hospitals.index[1], "hospital_id"
        ] = hospitals.iloc[0]["hospital_id"]

        tables["dim_hospitals"] = hospitals

        print("\nSIMULANDO FALHA CONTROLADA")

        expected_error = False

        try:

            load_analytics_tables(engine, tables)

        except (IntegrityError, DatabaseError) as error:

            sqlstate = get_sqlstate(error)

            if sqlstate != "23505":
                raise

            expected_error = True

            print(f"SQLSTATE: {sqlstate}")
            print("Erro de chave duplicada detectado.")
            print("Transacao interrompida.")

        if not expected_error:
            raise RuntimeError("A falha esperada nao ocorreu.")

        # 04 - Verifica o estado final
        after = get_snapshot(engine)

        print("\nESTADO DEPOIS DO TESTE")

        for key, value in after.items():
            print(f"{key}: {value}")

        # 05 - Compara antes e depois
        if before != after:
            raise RuntimeError(
                "Falha: dados alterados apos o rollback."
            )

        print("\nQuantidade de registros: OK")
        print("Valores financeiros verificados: OK")
        print("Estado anterior preservado: OK")

        print("\nTESTE DE ROLLBACK APROVADO!")

    finally:

        engine.dispose()


if __name__ == "__main__":
    main()
