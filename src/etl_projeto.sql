/*
=============================================================================
PROJETO: Feature Store - Perfil de Cliente
OBJETIVO: Consolidar métricas comportamentais por safra (dtRef = '{date}')
REQUISITOS DE NEGÓCIO ATENDIDOS:
  - Frequência de transações (Vida, D7, D14, D28, D56)
  - Recência (dias desde a última transação) e Idade na base
  - Produto mais utilizado (Vida, D7, D14, D28, D56)
  - Saldo atual e pontos acumulados positivos/negativos (Vida, D7, D14, D28, D56)
  - Dia da semana e período do dia mais ativos (D28)
  - Engajamento relativo (D28 vs. Vida)
=============================================================================
*/

WITH 

tb_transacoes AS (
    SELECT 
        IdTransacao,
        idCliente,
        QtdePontos,
        datetime(substr(DtCriacao, 1, 19)) AS dtCriacao,
        julianday('{date}') - julianday(substr(DtCriacao, 1, 10)) AS diffDate,
        CAST(strftime('%H', substr(DtCriacao, 1, 19)) AS INTEGER) AS dtHora
    FROM transacoes
    WHERE dtCriacao < '{date}'
),

tb_cliente AS (
    SELECT
        IdCliente,
        datetime(substr(DtCriacao, 1, 19)) AS dtCriacao,

--> Idade na base
        julianday('{date}') - julianday(substr(DtCriacao, 1, 10)) AS idadeBase
    FROM clientes
),

tb_sumario_transacoes AS( 

SELECT 
    idCliente,

--> Quantidade de transações históricas (vida, D7, D14, D28, D56)
    count(IdTransacao) AS qtdTransacoesVida,
    count(CASE WHEN diffDate <= 7 THEN IdTransacao END) AS qtdTransacoesUltimos7,
    count(CASE WHEN diffDate <= 14 THEN IdTransacao END) AS qtdTransacoesUltimos14,
    count(CASE WHEN diffDate <= 28 THEN IdTransacao END) AS qtdTransacoesUltimos28,
    count(CASE WHEN diffDate <= 56 THEN IdTransacao END) AS qtdTransacoesUltimos56,

--> Dias desde a última transação
    min(diffDate) AS diasUltimaInteracao,

--> Saldo de pontos atual
    sum(qtdePontos) AS SaldoPontos,

--> Pontos acumulados positivos (vida, D7, D14, D28, D56);
    sum(CASE WHEN qtdePontos > 0 THEN qtdePontos ELSE 0 END) AS qtdPontosPositivos,

     sum(CASE WHEN qtdePontos > 0 AND diffDate <=7 THEN QtdePontos ELSE 0 END) AS qtdPontosPos7,
    sum(CASE WHEN qtdePontos > 0 AND diffDate <=14 THEN QtdePontos ELSE 0 END) AS qtdPontosPos14,
    sum(CASE WHEN qtdePontos > 0 AND diffDate <=28 THEN QtdePontos ELSE 0 END) AS qtdPontosPos28,
    sum(CASE WHEN qtdePontos > 0 AND diffDate <=56 THEN QtdePontos ELSE 0 END) AS qtdPontosPos56,

--> Pontos acumulados negativos (vida, D7, D14, D28, D56);
    sum(CASE WHEN qtdePontos < 0 AND diffDate <=7 THEN QtdePontos ELSE 0 END) AS qtdPontosNeg7,
    sum(CASE WHEN qtdePontos < 0 AND diffDate <=14 THEN QtdePontos ELSE 0 END) AS qtdPontosNeg14,
    sum(CASE WHEN qtdePontos < 0 AND diffDate <=28 THEN QtdePontos ELSE 0 END) AS qtdPontosNeg28,
    sum(CASE WHEN qtdePontos < 0 AND diffDate <=56 THEN QtdePontos ELSE 0 END) AS qtdPontosNeg56

FROM tb_transacoes
GROUP BY idCliente
),

tb_transacao_produto AS(

    SELECT 
        t1.*,
        t2.IdProduto,
        t3.DescNomeProduto,
        t3.DescCategoriaProduto
    FROM tb_transacoes AS t1
    LEFT JOIN transacao_produto AS t2
    ON t1.IdTransacao = t2.IdTransacao

    LEFT JOIN produtos AS t3
    ON t2.IdProduto = t3.IdProduto
),

tb_cliente_produto AS(

    SELECT 
        idCliente,
        DescNomeProduto,
        count(*) AS qtdVida,
        count(CASE WHEN diffDate <= 7 THEN IdTransacao END) AS qtd7,
        count(CASE WHEN diffDate <= 14 THEN IdTransacao END) AS qtd14,
        count(CASE WHEN diffDate <= 28 THEN IdTransacao END) AS qtd28,
        count(CASE WHEN diffDate <= 56 THEN IdTransacao END) AS qtd56

    FROM tb_transacao_produto
    GROUP BY idCliente, DescNomeProduto
),

tb_cliente_produto_rn AS(

    SELECT *,
        row_number() OVER (PARTITION BY IdCliente ORDER BY qtdVida DESC) AS rnVida,
        row_number() OVER (PARTITION BY IdCliente ORDER BY qtd7 DESC) AS rn7,
        row_number() OVER (PARTITION BY IdCliente ORDER BY qtd14 DESC) AS rn14,
        row_number() OVER (PARTITION BY IdCliente ORDER BY qtd28 DESC) AS rn28,
        row_number() OVER (PARTITION BY IdCliente ORDER BY qtd56 DESC) AS rn56
    FROM tb_cliente_produto

),

tb_cliente_dia AS(

    SELECT 
        idCliente,
        strftime('%w', DtCriacao) AS dtDia,
        count(*) AS qtdTransacao
    FROM tb_transacoes
    WHERE diffDate <= 28
    GROUP BY idCliente, dtDia
),

tb_cliente_dia_rn AS(

    SELECT *,
        row_number() OVER (PARTITION BY idCliente ORDER BY qtdTransacao DESC) AS rnDia
    FROM tb_cliente_dia
),
--> Período do dia mais ativo (D28)
tb_cliente_periodo AS(

    SELECT 
        IdTransacao,
        IdCliente,
        CASE 
            WHEN dtHora BETWEEN 7 AND 12 THEN 'Manha'
            WHEN dtHora BETWEEN 13 AND 18 THEN 'Tarde'
            WHEN dtHora BETWEEN 19 AND 23 THEN 'Noite'
            WHEN dtHora BETWEEN 24 AND 6 THEN 'Madrugada'
            ELSE 'N/I'
        END AS periodo,
        count(*) AS qtdTransacao

    FROM tb_transacoes
    WHERE diffDate <= 28

    GROUP BY 1, 2
),

tb_cliente_periodo_rn AS(
    SELECT 
        *, 
        row_number() OVER (PARTITION BY idCliente ORDER BY qtdTransacao DESC) AS rnPeriodo
    FROM tb_cliente_periodo
),

tb_join AS(

--> Produto mais usado (vida, D7, D14, D28, D56)
--> Dias da semana mais ativos (D28)

    SELECT 
        t1.*,  
        t2.idadeBase,
        t3.DescNomeProduto AS produtoVida,
        t4.DescNomeProduto AS produto7,
        t5.DescNomeProduto AS produto14,
        t6.DescNomeProduto AS produto28,
        t7.DescNomeProduto AS produto56,
        coalesce(t8.dtDia, -1) AS dtDia,
        coalesce(t9.periodo, 'N/I') AS periodo28

    FROM tb_sumario_transacoes AS t1

    LEFT JOIN tb_cliente AS t2
    ON t1.idCliente = t2.idCliente

    LEFT JOIN tb_cliente_produto_rn AS t3
    ON t1.idCliente = t3.idCliente
    AND t3.rnVida = 1

    LEFT JOIN tb_cliente_produto_rn AS t4
    ON t1.idCliente = t4.idCliente
    AND t4.rn7 = 1

    LEFT JOIN tb_cliente_produto_rn AS t5
    ON t1.idCliente = t5.idCliente
    AND t5.rn14 = 1

    LEFT JOIN tb_cliente_produto_rn AS t6
    ON t1.idCliente = t6.idCliente
    AND t6.rn28 = 1

    LEFT JOIN tb_cliente_produto_rn AS t7
    ON t1.idCliente = t7.idCliente
    AND t7.rn56 = 1

    LEFT JOIN tb_cliente_dia_rn AS t8
    ON t1.idCliente = t8.idCliente
    AND t8.rnDia = 1

    LEFT JOIN tb_cliente_periodo_rn AS t9
    ON t1.idCliente = t9.idCliente
    AND t9.rnPeriodo = 1
)
    SELECT 
        '{date}' AS dfRef,
        *, 
        1. * qtdTransacoesUltimos28 / qtdTransacoesVida as engajametno
    FROM tb_join