from pathlib import Path
import time
import warnings

import pandas as pd
import urllib3
from pyathena import connect
from pyathena.pandas.cursor import PandasCursor

urllib3.disable_warnings(urllib3.exceptions.InsecureRequestWarning)
warnings.filterwarnings("ignore", category=urllib3.exceptions.InsecureRequestWarning)

# ==============================================================================
# CONFIGURAÇÕES DO AWS ATHENA
# ==============================================================================

ATHENA_DATABASE_SELIC = (
    "db_corp_custodiademercadodecapitais_"
    "gestaoliqtitulopublico_sor_01"
)
ATHENA_DATABASE_RV = (
    "db_corp_custodiademercadodecapitais_"
    "gestaoliquidacaorvder_sor_01"
)
ATHENA_OUTPUT_LOCATION = "s3://itau-self-wkp-sa-east-1-577693871898/~/Rede Risco/"
AWS_REGION = "sa-east-1"
ATHENA_WORKGROUP = "analytics-workgroup-v3"

# ==============================================================================
# CAMINHOS DE ENTRADA E SAÍDA
# ==============================================================================

PASTA_QUERIES_SELIC = Path("consultas")
ARQUIVO_SAIDA_SELIC = Path("selic.csv")

ARQUIVO_QUERY_RV = Path("consulta_rv.sql")
ARQUIVO_SAIDA_RV = Path("rv.csv")

# ==============================================================================
# PERÍODO DA CONSULTA
# ==============================================================================

# Exemplo para todo dezembro/2026: "2026-12-01" até "2027-01-01"
DATA_INICIO = "2026-12-21"
DATA_FIM_EXCLUSIVA = "2026-12-22"

# ==============================================================================
# FUNÇÕES
# ==============================================================================


def preparar_query(query_path: Path) -> str:
    """Lê o SQL e substitui os marcadores de data."""

    query_sql = query_path.read_text(encoding="utf-8")

    marcadores = [
        "{{DATA_INICIO}}",
        "{{DATA_FIM_EXCLUSIVA}}",
    ]

    marcadores_ausentes = [
        marcador
        for marcador in marcadores
        if marcador not in query_sql
    ]

    if marcadores_ausentes:
        raise ValueError(
            f"A query {query_path.name} não possui os marcadores: "
            f"{', '.join(marcadores_ausentes)}"
        )

    return (
        query_sql
        .replace("{{DATA_INICIO}}", DATA_INICIO)
        .replace("{{DATA_FIM_EXCLUSIVA}}", DATA_FIM_EXCLUSIVA)
    )


def criar_cursor_athena(database: str) -> PandasCursor:
    """Cria e retorna um cursor conectado ao Athena no database informado."""

    conexao = connect(
        s3_staging_dir=ATHENA_OUTPUT_LOCATION,
        region_name=AWS_REGION,
        schema_name=database,
        work_group=ATHENA_WORKGROUP,
        verify=False,
    )

    return conexao.cursor(PandasCursor)


def executar_queries(
    queries: list[Path],
    database: str,
    nome_extracao: str,
    origem_descricao: str,
    incluir_arquivo_query: bool = True,
) -> pd.DataFrame:
    """Executa uma lista de queries no Athena e concatena os resultados."""

    if not queries:
        raise FileNotFoundError(
            f"Nenhuma query encontrada para {nome_extracao} em: {origem_descricao}"
        )

    cursor = criar_cursor_athena(database)
    resultados = []

    print("\n" + "=" * 70)
    print(f"CONSULTA AO AWS ATHENA - {nome_extracao}")
    print("=" * 70)
    print(f"Database: {database}")
    print(f"Origem: {origem_descricao}")
    print(f"Quantidade de queries: {len(queries)}")
    print(f"Período: [{DATA_INICIO} até {DATA_FIM_EXCLUSIVA})")
    print("=" * 70)

    try:
        for numero, query_path in enumerate(queries, start=1):
            print(
                f"\n[{numero}/{len(queries)}] "
                f"Executando {query_path.name}..."
            )

            try:
                query_sql = preparar_query(query_path)

                inicio = time.time()
                df = cursor.execute(query_sql).as_pandas()
                tempo = time.time() - inicio

                print(
                    f"    {len(df):,} registros retornados "
                    f"em {tempo:.1f} segundos."
                )

                if df.empty:
                    continue

                if incluir_arquivo_query:
                    # Permite identificar qual SQL gerou cada registro.
                    df["arquivo_query"] = query_path.name

                resultados.append(df)

            except Exception as erro:
                print(f"    ERRO: {erro}")

    finally:
        try:
            cursor.close()
        except Exception:
            pass

    if not resultados:
        raise RuntimeError(
            f"[{nome_extracao}] Nenhuma query retornou registros. "
            "O arquivo CSV não foi criado."
        )

    return pd.concat(
        resultados,
        ignore_index=True,
        sort=False,
    )


def salvar_resultado(
    df: pd.DataFrame,
    caminho_saida: Path,
    nome_extracao: str,
) -> None:
    """Salva o resultado consolidado em CSV."""

    df.to_csv(caminho_saida, index=False)

    print("\n" + "=" * 70)
    print(f"PROCESSAMENTO CONCLUÍDO - {nome_extracao}")
    print("=" * 70)
    print(f"Arquivo salvo: {caminho_saida}")
    print(f"Registros salvos: {len(df):,}")
    print(f"Quantidade de colunas: {len(df.columns)}")
    print("=" * 70)


def executar_extracao(
    queries: list[Path],
    database: str,
    caminho_saida: Path,
    nome_extracao: str,
    origem_descricao: str,
    incluir_arquivo_query: bool = True,
) -> None:
    """Orquestra execução e exportação de uma extração de forma isolada."""

    try:
        df_final = executar_queries(
            queries=queries,
            database=database,
            nome_extracao=nome_extracao,
            origem_descricao=origem_descricao,
            incluir_arquivo_query=incluir_arquivo_query,
        )
        salvar_resultado(df_final, caminho_saida, nome_extracao)
    except Exception as erro:
        print(f"\nErro na extração {nome_extracao}: {erro}")


def main() -> None:
    inicio = time.time()

    # 1) Extração SELIC -> selic.csv
    queries_selic = sorted(PASTA_QUERIES_SELIC.glob("*.sql"))
    executar_extracao(
        queries=queries_selic,
        database=ATHENA_DATABASE_SELIC,
        caminho_saida=ARQUIVO_SAIDA_SELIC,
        nome_extracao="SELIC",
        origem_descricao=str(PASTA_QUERIES_SELIC),
        incluir_arquivo_query=True,
    )

    # 2) Extração Renda Variável -> rv.csv
    queries_rv = [ARQUIVO_QUERY_RV] if ARQUIVO_QUERY_RV.exists() else []
    executar_extracao(
        queries=queries_rv,
        database=ATHENA_DATABASE_RV,
        caminho_saida=ARQUIVO_SAIDA_RV,
        nome_extracao="RENDA VARIÁVEL",
        origem_descricao=str(ARQUIVO_QUERY_RV),
        incluir_arquivo_query=False,
    )

    tempo_total = time.time() - inicio
    print(f"\nTempo total: {tempo_total:.1f} segundos.")


if __name__ == "__main__":
    try:
        main()
    except KeyboardInterrupt:
        print("\nExecução cancelada pelo usuário.")
    except Exception as erro:
        print(f"\nErro durante a execução: {erro}")
        raise
