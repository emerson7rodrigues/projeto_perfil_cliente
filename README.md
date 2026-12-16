# 📊 Customer Profile & Feature Store Pipeline

![Python](https://img.shields.io/badge/Python-3.11+-3776AB?style=for-the-badge&logo=python&logoColor=white)
![SQL](https://img.shields.io/badge/SQL-SQLite-003B57?style=for-the-badge&logo=sqlite&logoColor=white)
![Pandas](https://img.shields.io/badge/Pandas-Data_Processing-150458?style=for-the-badge&logo=pandas&logoColor=white)
![SQLAlchemy](https://img.shields.io/badge/SQLAlchemy-ORM_%26_Engine-D71F00?style=for-the-badge)

Pipeline de Engenharia de Dados desenvolvido para consolidar dados transacionais, cadastrais e de produtos em uma **Feature Store temporal (`feature_store_cliente`)**, estruturada por safras mensais (`dtRef`) para alimentar modelos analíticos e de Machine Learning voltados ao perfil e comportamento de clientes.

---

## 🎯 Problema de Negócio & Arquitetura

Em projetos de Ciência de Dados e Analytics, construir variáveis comportamentais diretamente sobre bases transacionais brutas gera retrabalho e risco de **vazamento de dados (*data leakage*)**. 

Este projeto resolve esse desafio por meio de uma arquitetura em camadas inspirada no modelo *Medallion*:
1. **Raw (`data/raw/`):** Ingestão dos dados brutos de clientes, transações, produtos e itens transacionados.
2. **Staging (`data/staging/`):** Persistência relacional em banco SQLite (`database.db`) e processamento via queries SQL parametrizadas por safra histórica.
3. **Feature Store (`feature_store_cliente`):** Tabela analítica consolidada com janelas temporais dinâmicas (recência, frequência, engajamento, idade na base e perfil horário), pronta para consumo em modelos preditivos ou dashboards executivos.

## 🗂️ Estrutura do Repositório

projeto_perfil_cliente/
├── config/                 # Parâmetros e configurações do ambiente
├── data/
│   ├── raw/                # Bases brutas originais (clientes, produtos, transacoes)
│   ├── staging/            # Banco SQLite intermediário (database.db)
│   └── output/             # Exportações finais e resultados analíticos
├── src/
│   ├── etl_projeto.sql     # Query SQL com CTEs modulares e janelas temporais
│   └── extract.py          # Orquestrador Python para processamento histórico em lote
├── tests/
│   └── teste.sql           # Validações de integridade e consistência das queries
├── .gitignore              # Exclusão de ambiente virtual (.venv) e arquivos temporários
├── README.md               # Documentação técnica do projeto
└── requirements.txt        # Dependências exatas do projeto

## ⚙️ Engenharia de Features (etl_projeto.sql)

A transformação SQL foi desenhada com Common Table Expressions (CTEs) modulares para facilitar manutenção e auditoria das regras de negócio:

Controle Temporal ({date}): Todas as métricas são calculadas retroativamente em relação a uma data de referência (dtRef), garantindo que informações futuras não contaminem o histórico do cliente.

Comportamento Transacional (tb_transacoes): Cálculo de recência (diffDate), volume de pontos movimentados (QtdePontos) e distribuição horária das transações (dtHora).

Ciclo de Vida do Cliente (tb_cliente): Cálculo dinâmico do tempo de relacionamento do cliente com a base (idadeBase) na data de corte.

Backfill Histórico (extract.py): Automação em Python que itera sobre múltiplas safras mensais (2025-01-01 a 2025-07-01), injeta os parâmetros dinamicamente na query e persiste os resultados de forma estruturada via SQLAlchemy.

## 🚀 Como Executar o Projeto Localmente

1. Clonar o repositório

git clone [https://github.com/emerson7rodrigues/projeto_perfil_cliente.git](https://github.com/emerson7rodrigues/projeto_perfil_cliente.git)
cd projeto_perfil_cliente

2. Criar e ativar o ambiente virtual

# Windows (PowerShell)
python -m venv .venv
.venv\Scripts\Activate.ps1

# Linux / macOS
python3 -m venv .venv
source .venv/bin/activate

### Fluxo do Pipeline

3. Instalar as dependências

pip install -r requirements.txt

4. Executar o pipeline de extração e carga

python src/extract.py

## 🔮 Próximos Passos (Roadmap)
[ ] Implementar carga idempotente (remoção da safra específica antes do append para evitar duplicidade em reprocessamentos).

[ ] Adicionar etapa de Data Quality automatizada na pasta tests/ (verificação de nulos, duplicidade de chaves IdCliente + dtRef e volumetria por safra).

[ ] Desenvolver pipeline de modelagem (clusterização / propensão) consumindo diretamente a feature_store_cliente.

[ ] Adicionar logging estruturado (logging) e parametrização de datas via linha de comando (argparse ou arquivo YAML em config/).

```mermaid
flowchart LR
    A[(data/raw/*.csv)] --> B[(SQLite: database.db)]
    B --> C[src/etl_projeto.sql]
    D[src/extract.py<br/>Loop de Safras dtRef] -->|Injeta Parâmetro date| C
    C -->|Extrai & Transforma| E[Pandas DataFrame]
    E -->|Carga Idempotente| F[(feature_store_cliente)]