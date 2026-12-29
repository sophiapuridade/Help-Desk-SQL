-- 1. Chamados e responsáveis
SELECT c.id, c.titulo, c.prioridade, c.status, COALESCE(u.nome, '(na fila)') AS tecnico
FROM chamados c LEFT JOIN usuarios u ON u.id = c.tecnico_id
ORDER BY c.id;

-- 2. Carga por técnico
SELECT nome, chamados_ativos, capacidade, carga_ponderada FROM vw_carga_tecnicos;

-- 3. Chamados fora do prazo (SLA)
SELECT c.id, c.titulo, c.prioridade, c.criado_em, p.sla_horas
FROM chamados c JOIN prioridades p ON p.nome = c.prioridade
WHERE (julianday(COALESCE(c.resolvido_em, 'now')) - julianday(c.criado_em)) * 24 > p.sla_horas;

-- 4. Volume e tempo médio de resolução por categoria
SELECT cat.nome, COUNT(c.id) AS total,
       ROUND(AVG((julianday(c.resolvido_em) - julianday(c.criado_em)) * 24), 1) AS horas_medias
FROM categorias cat LEFT JOIN chamados c ON c.categoria_id = cat.id
GROUP BY cat.id
ORDER BY total DESC;
