# Help Desk SQL

Sistema de chamados em que o próprio banco direciona cada chamado a um técnico.

## Regras de distribuição
1. Gerenciamentos técnicos
2. Entre eles, quem tem a menor carga ponderada (baixa = 1, média = 2, alta = 3).
3. Empate: maior nível na categoria; depois, rodízio.
4. Sem vaga, o chamado fica na fila.
5. Ao resolver um chamado, o técnico recebe o próximo da fila (prioridade e antiguidade).

## Conceitos aplicados
Modelagem relacional, chaves estrangeiras, restrições CHECK, índices, view, triggers e relatórios de SLA.

## Como executar
    baixar a pasta e clicar em iniciar

## Limitações
não está vinculado a servidor
