-- HELP DESK SQL | estrutura, regras de distribuição e relatórios (SQLite 3.25+)
PRAGMA foreign_keys = ON;

CREATE TABLE departamentos (
    id        INTEGER PRIMARY KEY,
    nome      TEXT NOT NULL UNIQUE,
    descricao TEXT
);

CREATE TABLE usuarios (
    id              INTEGER PRIMARY KEY,
    nome            TEXT NOT NULL,
    email           TEXT NOT NULL UNIQUE,
    senha_hash      TEXT NOT NULL,  -- nunca guardar senha em texto puro
    departamento_id INTEGER NOT NULL REFERENCES departamentos(id),
    perfil          TEXT NOT NULL CHECK (perfil IN ('colaborador','tecnico'))
);

CREATE TABLE categorias (
    id        INTEGER PRIMARY KEY,
    nome      TEXT NOT NULL UNIQUE,
    descricao TEXT
);

-- Só quem está nesta tabela pode receber chamados
CREATE TABLE tecnicos (
    usuario_id         INTEGER PRIMARY KEY REFERENCES usuarios(id),
    capacidade         INTEGER NOT NULL DEFAULT 5 CHECK (capacidade > 0),
    disponivel         INTEGER NOT NULL DEFAULT 1 CHECK (disponivel IN (0,1)),
    ordem_distribuicao INTEGER NOT NULL DEFAULT 0  -- usado no rodízio
);

CREATE TABLE especialidades (
    tecnico_id   INTEGER NOT NULL REFERENCES tecnicos(usuario_id),
    categoria_id INTEGER NOT NULL REFERENCES categorias(id),
    nivel        INTEGER NOT NULL CHECK (nivel BETWEEN 1 AND 3),
    PRIMARY KEY (tecnico_id, categoria_id)
);

CREATE TABLE prioridades (
    nome      TEXT PRIMARY KEY,
    peso      INTEGER NOT NULL,
    sla_horas INTEGER NOT NULL
);
INSERT INTO prioridades VALUES ('baixa',1,72), ('media',2,24), ('alta',3,4);

CREATE TABLE chamados (
    id           INTEGER PRIMARY KEY,
    titulo       TEXT NOT NULL,
    descricao    TEXT NOT NULL,
    prioridade   TEXT NOT NULL REFERENCES prioridades(nome),
    status       TEXT NOT NULL DEFAULT 'aberto'
                 CHECK (status IN ('aberto','atribuido','em_andamento','resolvido')),
    usuario_id   INTEGER NOT NULL REFERENCES usuarios(id),
    tecnico_id   INTEGER REFERENCES tecnicos(usuario_id),
    categoria_id INTEGER NOT NULL REFERENCES categorias(id),
    criado_em    TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,
    resolvido_em TEXT,
    -- 'aberto' significa na fila, ainda sem técnico
    CHECK ((status = 'aberto') = (tecnico_id IS NULL))
);
CREATE INDEX idx_chamados_tecnico ON chamados(tecnico_id, status);
CREATE INDEX idx_chamados_fila    ON chamados(status, categoria_id);

-- Carga atual de cada técnico
CREATE VIEW vw_carga_tecnicos AS
SELECT t.usuario_id AS tecnico_id, u.nome, t.capacidade, t.disponivel,
       t.ordem_distribuicao,
       COUNT(c.id)              AS chamados_ativos,
       COALESCE(SUM(p.peso), 0) AS carga_ponderada
FROM tecnicos t
JOIN usuarios u ON u.id = t.usuario_id
LEFT JOIN chamados c ON c.tecnico_id = t.usuario_id AND c.status <> 'resolvido'
LEFT JOIN prioridades p ON p.nome = c.prioridade
GROUP BY t.usuario_id;

-- DISTRIBUIÇÃO AUTOMÁTICA de um chamado novo.
-- Critérios: especialidade, disponibilidade, vaga, menor carga, maior nível, rodízio.
-- Sem candidato, o chamado continua 'aberto' na fila.
CREATE TRIGGER trg_distribuir_chamado
AFTER INSERT ON chamados
WHEN NEW.status = 'aberto'
BEGIN
    UPDATE chamados
    SET (tecnico_id, status) = (
        SELECT v.tecnico_id, 'atribuido'
        FROM vw_carga_tecnicos v
        JOIN especialidades e ON e.tecnico_id = v.tecnico_id
        WHERE e.categoria_id = NEW.categoria_id
          AND v.disponivel = 1
          AND v.chamados_ativos < v.capacidade
        ORDER BY v.carga_ponderada, e.nivel DESC, v.ordem_distribuicao, v.tecnico_id
        LIMIT 1
    )
    WHERE id = NEW.id
      AND EXISTS (
        SELECT 1
        FROM vw_carga_tecnicos v
        JOIN especialidades e ON e.tecnico_id = v.tecnico_id
        WHERE e.categoria_id = NEW.categoria_id
          AND v.disponivel = 1
          AND v.chamados_ativos < v.capacidade
    );
END;

-- Atualiza o rodízio sempre que alguém recebe um chamado
CREATE TRIGGER trg_rodizio
AFTER UPDATE OF tecnico_id ON chamados
WHEN NEW.tecnico_id IS NOT NULL
BEGIN
    UPDATE tecnicos
    SET ordem_distribuicao = (SELECT MAX(ordem_distribuicao) + 1 FROM tecnicos)
    WHERE usuario_id = NEW.tecnico_id;
END;

-- Ao resolver, o técnico puxa o próximo da fila: maior prioridade, depois o mais antigo
CREATE TRIGGER trg_puxar_fila
AFTER UPDATE OF status ON chamados
WHEN NEW.status = 'resolvido' AND OLD.status <> 'resolvido'
BEGIN
    UPDATE chamados SET resolvido_em = CURRENT_TIMESTAMP WHERE id = NEW.id;

    UPDATE chamados
    SET tecnico_id = NEW.tecnico_id, status = 'atribuido'
    WHERE id = (
        SELECT c.id
        FROM chamados c
        JOIN prioridades p    ON p.nome = c.prioridade
        JOIN especialidades e ON e.categoria_id = c.categoria_id
                             AND e.tecnico_id = NEW.tecnico_id
        JOIN vw_carga_tecnicos v ON v.tecnico_id = e.tecnico_id
        WHERE c.status = 'aberto'
          AND v.disponivel = 1
          AND v.chamados_ativos < v.capacidade
        ORDER BY p.peso DESC, c.criado_em, c.id
        LIMIT 1
    );
END;
