
import pandas as pd

from sqlalchemy import text
from src.database import get_engine
from src.etl.extract import extract_data

from src.etl.transform import (
    integrate_accounts,
    integrate_denials,
    clean_accounts,
    create_indicators,
    calculate_kpis
)

from src.etl.load import (
    prepare_analytics_tables,
    load_analytics_tables
)


def format_percentage(value):

    if pd.isna(value):
        return "N/A"

    return f"{value:.2%}"


def format_number(value):

    if pd.isna(value):
        return "N/A"

    return f"{value:,.2f}"


def main():

    engine = get_engine()

    try:

        print("INICIANDO PIPELINE ETL")

        # ETAPA 01 - EXTRACAO
        with engine.connect() as connection:

            connection = connection.execution_options(
                isolation_level="REPEATABLE READ"
            )

            with connection.begin():

                connection.execute(
                    text("SET TRANSACTION READ ONLY")
                )

                print("\nETAPA 01 - EXTRACAO")

                data = extract_data(connection)

        print("\nRESUMO DA EXTRACAO")

        total_records = 0

        for table, df in data.items():

            total_records += len(df)

            print(f"{table}: {len(df):,} registros")

        print(f"\nTotal de tabelas: {len(data)}")
        print(f"Total de registros: {total_records:,}")

        # ETAPA 02 - INTEGRACAO CADASTRAL
        print("\nETAPA 02 - INTEGRACAO CADASTRAL")

        accounts = integrate_accounts(data)

        print(f"Contas integradas: {len(accounts):,}")
        print(f"Total de colunas: {len(accounts.columns)}")

        # ETAPA 03 - INTEGRACAO DAS GLOSAS
        print("\nETAPA 03 - INTEGRACAO DAS GLOSAS")

        accounts = integrate_denials(accounts, data)

        print(f"Contas integradas: {len(accounts):,}")
        print(f"Total de colunas: {len(accounts.columns)}")

        # ETAPA 04 - LIMPEZA E TRATAMENTO
        print("\nETAPA 04 - LIMPEZA E TRATAMENTO")

        original_count = len(accounts)
        original_value = accounts["account_value"].sum()

        accounts = clean_accounts(accounts)

        if len(accounts) != original_count:
            raise ValueError("Quantidade de contas alterada.")

        if accounts["account_value"].sum() != original_value:
            raise ValueError("Valor financeiro alterado.")

        print("Campos obrigatorios: OK")
        print("Duplicidades: OK")
        print("Conversao de tipos: OK")
        print("Padronizacao de textos: OK")
        print("Tipos de atendimento: OK")
        print("Sequencia das datas: OK")
        print("Valores financeiros: OK")
        print("Quantidade de contas preservada: OK")
        print("Valor financeiro preservado: OK")

        print(f"\nContas tratadas: {len(accounts):,}")
        print(f"Total de colunas: {len(accounts.columns)}")

        # ETAPA 05 - CRIACAO DOS INDICADORES
        print("\nETAPA 05 - CRIACAO DOS INDICADORES")

        accounts = create_indicators(accounts)

        if len(accounts) != original_count:
            raise ValueError("Quantidade de contas alterada.")

        if accounts["account_value"].sum() != original_value:
            raise ValueError("Valor financeiro alterado.")

        print("Indicadores financeiros: OK")
        print("Indicadores temporais: OK")
        print("Validacao dos saldos: OK")

        print(f"Total de contas: {len(accounts):,}")
        print(f"Total de colunas: {len(accounts.columns)}")

        kpis = calculate_kpis(accounts)

        print("\n" + "=" * 55)
        print("RESUMO FINANCEIRO")
        print("=" * 55)

        print(f"Quantidade de contas: {kpis['total_accounts']:,}")
        print(f"Valor total: R$ {kpis['total_value']:,.2f}")
        print(f"Valor faturado: R$ {kpis['total_billed']:,.2f}")
        print(f"Valor pago: R$ {kpis['total_paid']:,.2f}")
        print(f"Saldo a faturar: R$ {kpis['total_unbilled']:,.2f}")
        print(f"Saldo bruto a receber: R$ {kpis['total_receivable']:,.2f}")
        print(f"Saldo total em aberto: R$ {kpis['total_outstanding']:,.2f}")

        print("\n" + "=" * 55)
        print("INDICADORES DE GLOSAS")
        print("=" * 55)

        print(f"Contas com glosas: {kpis['accounts_with_denials']:,}")

        print(
            f"Contas sem glosas: "
            f"{kpis['total_accounts'] - kpis['accounts_with_denials']:,}"
        )

        print(f"Quantidade de glosas: {accounts['denial_count'].sum():,}")
        print(f"Valor glosado: R$ {kpis['total_denied']:,.2f}")
        print(f"Valor recuperado: R$ {kpis['total_recovered']:,.2f}")
        print(f"Valor nao recuperado: R$ {kpis['total_unrecovered']:,.2f}")

        print("\n" + "=" * 55)
        print("INDICADORES DE DESEMPENHO")
        print("=" * 55)

        print(
            f"Ticket medio: "
            f"R$ {format_number(kpis['ticket_average'])}"
        )

        print(
            f"Taxa de faturamento: "
            f"{format_percentage(kpis['billing_rate'])}"
        )

        print(
            f"Taxa de recebimento: "
            f"{format_percentage(kpis['payment_rate'])}"
        )

        print(
            f"Taxa de glosas: "
            f"{format_percentage(kpis['denial_rate'])}"
        )

        print(
            f"Taxa de recuperacao: "
            f"{format_percentage(kpis['recovery_rate'])}"
        )

        print("\n" + "=" * 55)
        print("INDICADORES TEMPORAIS")
        print("=" * 55)

        print(
            f"Tempo medio de permanencia: "
            f"{format_number(kpis['average_length_of_stay'])} dias"
        )

        print(
            f"Tempo medio ate faturamento: "
            f"{format_number(kpis['average_days_to_billing'])} dias"
        )

        print(
            f"Tempo medio ate pagamento: "
            f"{format_number(kpis['average_days_to_payment'])} dias"
        )

        print(
            f"Tempo medio do ciclo completo: "
            f"{format_number(kpis['average_total_cycle_days'])} dias"
        )

        # ETAPA 06 - PREPARACAO DAS TABELAS
        print("\nETAPA 06 - PREPARACAO DAS TABELAS ANALITICAS")

        analytics_tables = prepare_analytics_tables(
            accounts, data
        )

        total_analytics_records = 0

        for table_name, df in analytics_tables.items():

            total_analytics_records += len(df)

            print(
                f"{table_name}: "
                f"{len(df):,} registros | "
                f"{len(df.columns)} colunas"
            )

        print(
            f"\nTotal de tabelas analiticas: "
            f"{len(analytics_tables)}"
        )

        print(
            f"Total de registros analiticos: "
            f"{total_analytics_records:,}"
        )

        # ETAPA 07 - CARGA NO POSTGRESQL
        print("\nETAPA 07 - CARGA NO POSTGRESQL")

        load_analytics_tables(
            engine,
            analytics_tables
        )

        print("\n" + "=" * 55)
        print("PIPELINE ETL CONCLUIDO COM SUCESSO!")
        print("=" * 55)

    finally:

        engine.dispose()


if __name__ == "__main__":
    main()
