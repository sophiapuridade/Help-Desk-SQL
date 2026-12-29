-- CADASTRO DE DEPARTAMENTOS
INSERT INTO departamentos (nome, descricao) VALUES
('Tecnologia da Informação', 'Suporte e infraestrutura de TI'),
('Recursos Humanos', 'Gestão de colaboradores'),
('Financeiro', 'Gestão financeira');

-- CADASTRO DE USUÁRIOS (hashes fictícios, apenas para demonstração)
INSERT INTO usuarios (nome, email, senha_hash, departamento_id, perfil) VALUES
('Ana Silva', 'ana@empresasimulacao.com', 'hash_ficticio', 2, 'colaborador'),
('Carlos Souza', 'carlos@empresasimulacao.com', 'hash_ficticio', 3, 'colaborador'),
('Mariana Costa', 'mariana@empresasimulacao.com', 'hash_ficticio', 1, 'tecnico'),
('João Lima', 'joao@empresasimulacao.com', 'hash_ficticio', 1, 'tecnico');

-- CADASTRO DE CATEGORIAS
INSERT INTO categorias (nome, descricao) VALUES
('Hardware', 'Problemas com equipamentos'),
('Software', 'Problemas com programas'),
('Rede', 'Problemas de conexão');

-- TÉCNICOS E ESPECIALIDADES (capacidade baixa para demonstrar a fila)
INSERT INTO tecnicos (usuario_id, capacidade) VALUES (3, 2), (4, 2);

INSERT INTO especialidades (tecnico_id, categoria_id, nivel) VALUES
(3, 1, 2), (3, 2, 3), (3, 3, 1),
(4, 1, 3), (4, 3, 3);

-- CHAMADOS: não informe técnico nem status, o banco distribui sozinho
INSERT INTO chamados (titulo, descricao, prioridade, usuario_id, categoria_id) VALUES
('Computador não liga', 'O computador apresenta falha ao iniciar.', 'alta', 1, 1);

INSERT INTO chamados (titulo, descricao, prioridade, usuario_id, categoria_id) VALUES
('Erro no sistema interno', 'O sistema apresenta erro ao realizar login.', 'media', 2, 2);

INSERT INTO chamados (titulo, descricao, prioridade, usuario_id, categoria_id) VALUES
('Sem internet', 'Estação sem acesso à rede.', 'alta', 2, 3);

INSERT INTO chamados (titulo, descricao, prioridade, usuario_id, categoria_id) VALUES
('Impressora falhando', 'Impressões saem em branco.', 'baixa', 1, 1);

INSERT INTO chamados (titulo, descricao, prioridade, usuario_id, categoria_id) VALUES
('Wi-Fi instável', 'Conexão cai várias vezes ao dia.', 'media', 1, 3);

INSERT INTO chamados (titulo, descricao, prioridade, usuario_id, categoria_id) VALUES
('Planilha travando', 'O programa fecha ao abrir a planilha.', 'alta', 2, 2);
