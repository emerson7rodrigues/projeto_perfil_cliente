WITH 
tb_transacoes AS (
    SELECT 
        IdTransacao,
        idCliente,
        QtdePontos,
        datetime(substr(DtCriacao, 1, 19)) AS dtCriacao,
        julianday('now') - julianday(substr(DtCriacao, 1, 10)) AS diffDate
    FROM transacoes
),
tb_cliente AS (
    SELECT
        IdCliente,
        datetime(substr(DtCriacao, 1, 19)) AS dtCriacao,

--> Idade na base
        julianday('now') - julianday(substr(DtCriacao, 1, 10)) AS idadeBase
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
tb_join AS(
    SELECT 
        t1.*,  
        t2.idadeBase
    FROM tb_sumario_transacoes AS t1
    LEFT JOIN tb_cliente AS t2
    ON t1.idCliente = t2.idCliente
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
)

SELECT 
    idCliente,
    DescNomeProduto,
    count(*) AS qtdVida
FROM tb_transacao_produto
GROUP BY idCliente, DescNomeProduto