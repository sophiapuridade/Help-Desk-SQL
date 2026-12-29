# Help Desk SQL

Sistema de chamados em que o próprio banco direciona cada chamado a um técnico.

## Regras de distribuição
1. Somente técnicos com especialidade na categoria, disponíveis e com vaga.
2. Entre eles, quem tem a menor carga ponderada (baixa = 1, média = 2, alta = 3).
3. Empate: maior nível na categoria; depois, rodízio.
4. Sem vaga, o chamado fica na fila.
5. Ao resolver um chamado, o técnico recebe o próximo da fila (prioridade e antiguidade).

## Conceitos aplicados
Modelagem relacional, chaves estrangeiras, restrições CHECK, índices, view, triggers e relatórios de SLA.

## Como executar
    python app/server.py

Depois abra http://localhost:8000. A demonstração no terminal continua em `python app/app.py`.
Para recomeçar os dados, apague `database/helpdesk.db`.

As consultas de relatório estão em `database/consultas.sql`.

## Limitações
A distribuição acontece na abertura e na resolução de chamados. Mudar a disponibilidade de um técnico não redistribui a fila.
