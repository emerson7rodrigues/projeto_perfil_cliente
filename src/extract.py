# %%
from pathlib import Path
import pandas as pd
import sqlalchemy

# Captura a pasta atual onde o arquivo está salvo
BASE_DIR = Path(__file__).resolve().parent
sql_path = BASE_DIR / "etl_projeto.sql"
db_path = BASE_DIR.parent / "data" / "database.db"

# Conexao com o banco SQLite
engine = sqlalchemy.create_engine(f"sqlite:///{db_path}")

# Lendo a query do arquivo de texto
with open (sql_path, mode="r", encoding="utf-8") as open_file:
    query = open_file.read()

# %%

# Definir as datas historicas
dates = [
    '2025-01-01',
    '2025-02-01',
    '2025-03-01',
    '2025-04-01',
    '2025-05-01',
    '2025-06-01',
    '2025-07-01',
]

for i in dates:

    # Executa a query e traz os dados para o Python
    df = pd.read_sql(query.format(date=i), engine)

    # Pega os dados do Python e manda para o banco na tabela feature_store_cliente
    df.to_sql("feature_store_cliente", engine, index=False, if_exists="append")

# query = query.format(date='2025-02-01')
# print(query)