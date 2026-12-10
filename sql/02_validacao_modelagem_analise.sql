USE db_festival_musica;

SHOW TABLES;

DESCRIBE fato_ingresso;
DESCRIBE dim_atracao;
DESCRIBE dim_dia_festival;

-- fk dim_atracao = atracao_id
-- fk dim_dia_festival = dia_festival_id

-- contando as linhas de todas as tabelas
SELECT 'dim_atracao' AS tabela, COUNT(*) AS linhas FROM dim_atracao
UNION ALL
SELECT 'dim_dia_festival', COUNT(*) FROM dim_dia_festival
UNION ALL
SELECT 'fato_ingresso', COUNT(*) FROM fato_ingresso;

-- conferindo se todas as chaves primárias são únicas
SELECT COUNT(*) AS linhas, COUNT(DISTINCT atracao_id) AS ids_distintos
FROM dim_atracao;
SELECT COUNT(*) AS linhas, COUNT(DISTINCT dia_festival_id) AS ids_distintos
FROM dim_dia_festival;
SELECT COUNT(*) AS linhas, COUNT(DISTINCT venda_id) AS ids_distintos
FROM fato_ingresso;

-- conferindo as chaves estrangeiras
SELECT
    SUM(CASE WHEN f.atracao_id IS NULL THEN 1 ELSE 0 END) AS fk_vazia,
    SUM(CASE WHEN f.atracao_id IS NOT NULL AND d.atracao_id IS NULL THEN 1 ELSE 0 END) AS fk_sem_cadastro
FROM fato_ingresso f
LEFT JOIN dim_atracao d ON f.atracao_id = d.atracao_id;

SELECT
    SUM(CASE WHEN f.dia_festival_id IS NULL THEN 1 ELSE 0 END) AS fk_vazia,
    SUM(CASE WHEN f.dia_festival_id IS NOT NULL AND d.dia_festival_id IS NULL THEN 1 ELSE 0 END) AS fk_sem_cadastro
FROM fato_ingresso f
LEFT JOIN dim_dia_festival d ON f.dia_festival_id = d.dia_festival_id;

-- checando se há valores ausentes
SELECT COUNT(*) AS total,
       COUNT(valor) AS preenchidos,
       COUNT(*) - COUNT(valor) AS ausentes
FROM fato_ingresso;

SELECT COUNT(*) AS total,
       COUNT(data_hora_venda) AS preenchidos,
       COUNT(*) - COUNT(data_hora_venda) AS ausentes
FROM fato_ingresso;

-- Leitura da conferência
-- - a tabela dim_atracao tem 10100 linhas, a dim_dia_festival tem 144 linhas, e a fato_ingresso tem 55000 linhas; todas as suas chaves primárias são únicas
-- - todas as chaves estrangeiras que aparecem na tabela fato existem nas tabelas dimensão
-- - a métrica a ser utilizada para análise (coluna valor) não possui valores ausentes
-- - também não há valores ausentes na coluna data_hora_venda

-- confirmando a cardinalidade
SELECT atracao_id, COUNT(*) AS registros
FROM fato_ingresso
GROUP BY atracao_id
ORDER BY registros DESC
LIMIT 5; 

SELECT dia_festival_id, COUNT(*) AS registros
FROM fato_ingresso
GROUP BY dia_festival_id
ORDER BY registros DESC
LIMIT 5;

-- checando a contagem de linhas antes e depois do inner join
SELECT
    (SELECT COUNT(*) FROM fato_ingresso) AS linhas_fato,
    (SELECT COUNT(*)
     FROM fato_ingresso f
     INNER JOIN dim_atracao d ON f.atracao_id = d.atracao_id) AS linhas_depois_do_join;
SELECT
    (SELECT COUNT(*) FROM fato_ingresso) AS linhas_fato,
    (SELECT COUNT(*)
     FROM fato_ingresso f
     INNER JOIN dim_dia_festival d ON f.dia_festival_id = d.dia_festival_id) AS linhas_depois_do_join;

-- Leitura da cardinalidade
-- - para as ligações entre a fato_ingresso e a dim_atracao e a dim_dia_festival, a quantidade de linhas antes e depois do inner join continua a mesma; isso confirma uma cardinalidade de 1:N

-- valor (fato_ingresso) por dia da semana (dim_dia_festival)
SELECT n.dia_semana AS grupo,                
       COUNT(*) AS registros,
       ROUND(AVG(f.valor), 2) AS media,         
       ROUND(STDDEV_SAMP(f.valor), 2) AS desvio_padrao,
       ROUND(SUM(f.valor), 2) AS faturamento
FROM fato_ingresso f
INNER JOIN dim_dia_festival n ON f.dia_festival_id = n.dia_festival_id     
GROUP BY n.dia_semana
ORDER BY registros DESC;

-- Insight da primeira consulta
-- - As vendas de ingresso feitas na quarta-feira tem média de valor igual a R$475,49, contra R$447,81 de sábado: uma diferença de aproximadamente 6,2%. Essa diferença sugere uma variação pequena entre os valores dos ingressos vendidos entre os diferentes dias da semana.
-- - O desvio padrão de quarta-feira é 465,63. Considerando que quarta tem o segundo menor número de registros (6937), isso sugere que uma grande dispersão entre os seus valores.
-- - Sábado registrou o maior número de vendas de ingresso (10480), contra 6030 de sexta-feira. Essa diferença mostra uma variação grande entre o volume de ingressos vendidos de acordo com o dia da semana.
-- - Sábado também registrou o maior faturamento, com R$4.8M contra R$2.8M de sexta-feira; sua quantidade alta de vendas tem uma associação com seu faturamento final.
-- - Decisão: Concentrar campanhas de marketing nos dias que registraram maior número de vendas e faturamento proporcionalmente (sábado, domingo, terça-feira), e concentrar menos investimentos nos dias que venderam menos (sexta e quarta-feira).