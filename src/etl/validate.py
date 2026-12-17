
from pathlib import Path

from sqlalchemy import text

from src.database import get_engine


ROOT_DIR = Path(__file__).resolve().parents[2]

SQL_FILE = ROOT_DIR / "sql" / "07_validate_analytics.sql"


def validate_analytics(connection):

    # 01 - Leitura do arquivo SQL
    query = SQL_FILE.read_text(encoding="utf-8")

    # 02 - Executa as validacoes
    results = connection.execute(
        text(query)
    ).mappings().all()

    if len(results) != 8:
        raise RuntimeError(
            "Quantidade inesperada de validacoes."
        )

    # 03 - Interpreta os resultados
    approved = 0
    failed = 0

    print("\nVALIDACAO DA BASE ANALITICA")
    print("=" * 55)

    for row in results:

        validation = row["validacao"]
        status = row["resultado"]

        print(f"{validation}: {status}")

        if status == "OK":
            approved += 1
        else:
            failed += 1

    # 04 - Calcula o aproveitamento
    total = len(results)

    approval_rate = approved / total

    print("\n" + "=" * 55)
    print("RESUMO DAS VALIDACOES")
    print("=" * 55)

    print(f"Total de validacoes: {total}")
    print(f"Aprovadas: {approved}")
    print(f"Reprovadas: {failed}")
    print(f"Aproveitamento: {approval_rate:.2%}")

    # 05 - Interrompe em caso de falha
    if failed > 0:

        raise ValueError(
            f"Foram encontradas {failed} inconsistencias."
        )

    print("\nBASE ANALITICA VALIDADA COM SUCESSO!")


def main():

    engine = get_engine()

    try:

        with engine.connect() as connection:

            with connection.begin():

                connection.execute(
                    text("SET TRANSACTION READ ONLY")
                )

                validate_analytics(connection)

    finally:

        engine.dispose()


if __name__ == "__main__":
    main()
