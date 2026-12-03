-- SGEI | PostgreSQL 14+ | executar depois de 03_modelo_fisico.sql
-- Os gatilhos trava_academica e valida_academico ja existem no modelo fisico.
BEGIN;
SET LOCAL search_path = sgei, pg_temp;

CREATE FUNCTION media_avaliacoes(p_matricula integer) RETURNS numeric
LANGUAGE sql STABLE SET search_path = sgei, pg_temp AS $$
    SELECT avg(nota) FROM avaliacao WHERE id_matricula = p_matricula;
$$;

CREATE FUNCTION percentual_frequencia(p_matricula integer) RETURNS numeric
LANGUAGE sql STABLE SET search_path = sgei, pg_temp AS $$
    SELECT 100.0 * count(*) FILTER (WHERE f.presenca) / NULLIF(count(*),0)
    FROM matricula m JOIN aula a ON a.id_turma = m.id_turma
    LEFT JOIN frequencia f ON f.id_aula = a.id_aula
        AND f.id_matricula = m.id_matricula
    WHERE m.id_matricula = p_matricula AND a.termino <= LOCALTIMESTAMP;
$$;

CREATE FUNCTION situacao_academica(p_matricula integer) RETURNS text
LANGUAGE sql STABLE SET search_path = sgei, pg_temp AS $$
    SELECT CASE
      WHEN m.situacao = 'cancelada' OR t.situacao = 'cancelada' THEN 'cancelada'
      WHEN t.situacao <> 'concluida' THEN 'em andamento'
      WHEN media_avaliacoes(m.id_matricula) IS NULL
        OR percentual_frequencia(m.id_matricula) IS NULL THEN 'sem dados'
      WHEN media_avaliacoes(m.id_matricula) >= 7
        AND percentual_frequencia(m.id_matricula) >= 75 THEN 'aprovada'
      ELSE 'reprovada' END
    FROM matricula m JOIN turma t USING (id_turma)
    WHERE m.id_matricula = p_matricula;
$$;

CREATE PROCEDURE realizar_matricula(p_aluno integer, p_turma integer)
LANGUAGE plpgsql SET search_path = sgei, pg_temp AS $$
BEGIN
    PERFORM pg_advisory_xact_lock(73102,1);
    IF NOT EXISTS (SELECT 1 FROM turma WHERE id_turma = p_turma
                   AND situacao IN ('planejada','ativa')) THEN
        RAISE EXCEPTION 'Turma inexistente ou indisponivel';
    END IF;
    INSERT INTO matricula (id_aluno,id_turma) VALUES (p_aluno,p_turma);
END;
$$;

CREATE PROCEDURE cancelar_matricula(p_matricula integer)
LANGUAGE plpgsql SET search_path = sgei, pg_temp AS $$
BEGIN
    UPDATE matricula SET situacao = 'cancelada'
    WHERE id_matricula = p_matricula AND situacao = 'ativa';
    IF NOT FOUND THEN RAISE EXCEPTION 'Matricula inexistente ou nao ativa'; END IF;
END;
$$;

CREATE PROCEDURE registrar_pagamento(p_mensalidade integer, p_data date)
LANGUAGE plpgsql SET search_path = sgei, pg_temp AS $$
BEGIN
    IF p_data IS NULL OR p_data > CURRENT_DATE THEN
        RAISE EXCEPTION 'Data de pagamento invalida';
    END IF;
    UPDATE mensalidade SET data_pagamento = p_data
    WHERE id_mensalidade = p_mensalidade AND data_pagamento IS NULL;
    IF NOT FOUND THEN RAISE EXCEPTION 'Mensalidade inexistente ou ja paga'; END IF;
END;
$$;

CREATE VIEW vw_alunos_matriculados AS
SELECT m.id_matricula, a.id_aluno, a.nome AS aluno, t.id_turma,
       t.nome AS turma, c.nome AS curso, m.data_matricula
FROM matricula m JOIN aluno a USING (id_aluno) JOIN turma t USING (id_turma)
JOIN curso c USING (id_curso)
WHERE m.situacao = 'ativa' AND t.situacao IN ('planejada','ativa');

CREATE VIEW vw_mensalidades_atrasadas AS
SELECT me.id_mensalidade, me.id_matricula, a.nome AS aluno,
       me.competencia, me.vencimento, me.valor,
       CURRENT_DATE - me.vencimento AS dias_atraso
FROM mensalidade me JOIN matricula m USING (id_matricula)
JOIN aluno a USING (id_aluno)
WHERE me.data_pagamento IS NULL AND me.vencimento < CURRENT_DATE;

CREATE VIEW vw_desempenho_academico AS
SELECT m.id_matricula, a.nome AS aluno, t.nome AS turma,
       round(media_avaliacoes(m.id_matricula),2) AS media,
       round(percentual_frequencia(m.id_matricula),2) AS frequencia_percentual,
       situacao_academica(m.id_matricula) AS resultado
FROM matricula m JOIN aluno a USING (id_aluno) JOIN turma t USING (id_turma);

CREATE VIEW vw_vagas_disponiveis AS
SELECT t.id_turma, t.nome AS turma, t.limite_vagas,
       count(m.id_matricula) AS matriculas_ativas,
       t.limite_vagas - count(m.id_matricula) AS vagas_disponiveis
FROM turma t LEFT JOIN matricula m ON m.id_turma = t.id_turma
    AND m.situacao = 'ativa'
WHERE t.situacao IN ('planejada','ativa')
GROUP BY t.id_turma,t.nome,t.limite_vagas;
COMMIT;
