-- 01: banco e tabelas
USE db_festival_musica;
SHOW TABLES;

-- 02: colunas e tipos das tabelas
DESCRIBE fato_ingresso;
DESCRIBE dim_atracao;
DESCRIBE dim_dia_festival;

-- fk dim_atracao = atracao_id
-- fk dim_dia_festival = dia_festival_id

-- 3: contando as linhas de todas as tabelas
SELECT 'dim_atracao' AS tabela, COUNT(*) AS linhas FROM dim_atracao
UNION ALL
SELECT 'dim_dia_festival', COUNT(*) FROM dim_dia_festival
UNION ALL
SELECT 'fato_ingresso', COUNT(*) FROM fato_ingresso;

-- 4: conferindo se todas as chaves primárias são únicas
SELECT COUNT(*) AS linhas, COUNT(DISTINCT atracao_id) AS ids_distintos
FROM dim_atracao;
SELECT COUNT(*) AS linhas, COUNT(DISTINCT dia_festival_id) AS ids_distintos
FROM dim_dia_festival;
SELECT COUNT(*) AS linhas, COUNT(DISTINCT venda_id) AS ids_distintos
FROM fato_ingresso;

-- 5: conferindo as chaves estrangeiras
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

-- 6: checando se há valores ausentes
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

-- 7: confirmando a cardinalidade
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

-- 8: checando a contagem de linhas antes e depois do inner join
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

-- 9: valor (fato_ingresso) por dia da semana (dim_dia_festival)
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

-- 10: verificando itens da dim_dia_festival sem nenhum registro na fato
SELECT d.dia_festival_id, COUNT(f.venda_id) AS registros
FROM dim_dia_festival d
LEFT JOIN fato_ingresso f ON f.dia_festival_id = d.dia_festival_id
GROUP BY d.dia_festival_id
HAVING COUNT(f.venda_id) = 0;

-- 11: mesma checagem com right join
SELECT d.dia_festival_id, COUNT(f.venda_id) AS registros
FROM fato_ingresso f
RIGHT JOIN dim_dia_festival d ON f.dia_festival_id = d.dia_festival_id
GROUP BY d.dia_festival_id
HAVING COUNT(f.venda_id) = 0;

-- 12: junta a fato com as duas dimensões e compara valor com dia_semana e genero_musical
SELECT d.genero_musical AS genero,           
       n.dia_semana AS dia,               
       COUNT(*) AS registros,
       ROUND(SUM(f.valor), 2) AS faturamento,
       ROUND(AVG(f.valor), 2) AS media,
       ROUND(STDDEV_SAMP(f.valor), 2) AS desvio_padrao
FROM fato_ingresso f
INNER JOIN dim_atracao d ON f.atracao_id = d.atracao_id
INNER JOIN dim_dia_festival n ON f.dia_festival_id = n.dia_festival_id
GROUP BY d.genero_musical, n.dia_semana
HAVING COUNT(*) >= 10                  
ORDER BY faturamento DESC;

-- 13: checando a mediana de cada dia da semana
SELECT grupo,
       COUNT(*) AS registros,
       ROUND(AVG(x), 2) AS media,
       ROUND(AVG(CASE WHEN rn IN (FLOOR((qtd + 1) / 2), CEIL((qtd + 1) / 2)) THEN x END), 2) AS mediana
FROM (
    SELECT n.dia_semana AS grupo,
           f.valor AS x,
           ROW_NUMBER() OVER (PARTITION BY n.dia_semana ORDER BY f.valor) AS rn,
           COUNT(*) OVER (PARTITION BY n.dia_semana) AS qtd
    FROM fato_ingresso f
    INNER JOIN dim_dia_festival n ON f.dia_festival_id = n.dia_festival_id
    WHERE f.valor IS NOT NULL
) AS t
GROUP BY grupo
ORDER BY media DESC;

-- 14: 10 registros com o valor acima da média geral
SELECT f.venda_id, f.valor, d.dia_semana
FROM fato_ingresso f
INNER JOIN dim_dia_festival d ON f.dia_festival_id = d.dia_festival_id
WHERE f.valor > (SELECT AVG(valor) FROM fato_ingresso)
ORDER BY f.valor DESC
LIMIT 10;

-- 15: apenas dias da semana com média acima da média geral
SELECT g.grupo, g.registros, g.media
FROM (
    SELECT n.dia_semana AS grupo,
           COUNT(*) AS registros,
           ROUND(AVG(f.valor), 2) AS media
    FROM fato_ingresso f
    INNER JOIN dim_dia_festival n ON f.dia_festival_id = n.dia_festival_id
    GROUP BY n.dia_semana
) AS g
WHERE g.media > (SELECT AVG(valor) FROM fato_ingresso)
ORDER BY g.media DESC;

-- Leitura das consultas ampliadas
-- - Não há itens da tabela dim_dia_festival sem registro na fato_ingresso; isso mostra que aconteceram vendas de ingressos para festivais em todos os dias da semana.
-- - O dia da semana com o maior ticket médio foi quarta-feira, com R$475,49; sua mediana de R$293,86 não confirma o valor.
-- - O gênero reggae vendido na quarta-feira foi o grupo com o maior desvio padrão, com 166 registros.
-- - Todos os dias da semana com ticket médio acima da média aparecem nos 10 registros com os maiores valores.

-- 16: junta a fato com as duas dimensões sem perder nenhum registro
SELECT f.venda_id,
       f.valor,
       f.tipo_ingresso,
       d.genero_musical,
       n.dia_semana
FROM fato_ingresso f
LEFT JOIN dim_atracao d ON f.atracao_id = d.atracao_id
LEFT JOIN dim_dia_festival n ON f.dia_festival_id = n.dia_festival_id;

-- 17a) A consulta de análise tem as mesmas linhas da fato?
SELECT (SELECT COUNT(*) FROM fato_ingresso) AS linhas_fato,
       (SELECT COUNT(*)
        FROM fato_ingresso f
        LEFT JOIN dim_atracao d ON f.atracao_id = d.atracao_id
        LEFT JOIN dim_dia_festival n ON f.dia_festival_id = n.dia_festival_id) AS linhas_analise;

-- 17b) A consulta de análise, agregada, devolve o mesmo que a Consulta 09?
SELECT a.dia_semana AS grupo,
       COUNT(*) AS registros,
       ROUND(AVG(a.valor), 2) AS media
FROM (
    SELECT f.venda_id,
       f.valor,
       f.tipo_ingresso,
       d.genero_musical,
       n.dia_semana
	FROM fato_ingresso f
	LEFT JOIN dim_atracao d ON f.atracao_id = d.atracao_id
	LEFT JOIN dim_dia_festival n ON f.dia_festival_id = n.dia_festival_id
) AS a
GROUP BY a.dia_semana
ORDER BY media DESC;

-- 19a) Contagem, média e desvio padrão amostral
SELECT COUNT(valor) AS preenchidos,
       ROUND(AVG(valor), 2) AS media,
       ROUND(STDDEV_SAMP(valor), 2) AS desvio_padrao
FROM fato_ingresso;

-- 19b) Mediana
SELECT ROUND(AVG(x), 2) AS mediana
FROM (
    SELECT valor AS x,
           ROW_NUMBER() OVER (ORDER BY valor) AS rn,
           COUNT(*) OVER () AS qtd
    FROM fato_ingresso
    WHERE valor IS NOT NULL
) AS t
WHERE rn IN (FLOOR((qtd + 1) / 2), CEIL((qtd + 1) / 2));

-- Reconciliação com o Notebook do Desafio 02
-- - Medida comparada: média e mediana
-- - Notebook (Desafio 02): 469,54, 455,12 e 290,00
-- - SQL (Consulta 19): 469,54, 455,12 e 290,01
-- - Bate? Sim, apenas a mediana não bate. Provável causa: mudança dos dados entre o desafio 02 e este.
