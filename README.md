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

### Fluxo do Pipeline

```mermaid
flowchart LR
    A[(data/raw/*.csv)] --> B[(SQLite: database.db)]
    B --> C[src/etl_projeto.sql]
    D[src/extract.py<br/>Loop de Safras dtRef] -->|Injeta Parâmetro date| C
    C -->|Extrai & Transforma| E[Pandas DataFrame]
    E -->|Carga Idempotente| F[(feature_store_cliente)]