# Telemetria, relatório e histórico de combate

## Coleta e semântica

`GameManager` publica observações nos pontos em que o motor já resolveu ações, dano, cura, escudos, efeitos, mortes, ondas e recompensas. A telemetria não chama `RandomNumberGenerator`, não executa fórmula alternativa e não altera dano, alvos, temporizadores ou condição de vitória. `BattleHistoryManager` agrega os valores incrementalmente por ator e combate; eventos individuais não são persistidos.

O relatório distingue dano bruto (`raw_damage`), pós-mitigação/calculado, dano aplicado ao HP, mitigação, bloqueio, absorção por escudo, imunidade e excesso sobre o HP restante. Dano direto e periódico são categorias separadas; o mesmo ponto de dano aplicado não é somado duas vezes ao total. Cura tentada, efetiva e desperdiçada também são separadas. Bloqueio/esquiva usam como denominador ataques recebidos que permitiram defesa; crítico usa tentativas de acerto direto, sem efeitos periódicos. Efeitos só recebem autoria quando o motor emite aplicação confirmada com origem.

## Indicadores

- DPS de combate = dano ao HP aplicado / tempo efetivo do combate.
- DPS vivo = dano aplicado / segundos em que aquele personagem esteve vivo.
- DPS coletivo usa dano aplicado dos heróis e o tempo efetivo.
- Participação no dano/cura = contribuição efetiva / total da equipe.
- Eficiência de cura = cura efetiva / cura tentada; desperdício é tentativa acima do HP faltante.
- Taxas de crítico, bloqueio e esquiva exibem seus denominadores no relatório.
- Sobrevivência distingue segundos vivos, mortes e momento da primeira morte.

Tempo de combate é avançado pelo relógio lógico do combate; duração real usa relógio monotônico. O modo de estatísticas ao vivo apresenta apenas DPS, dano, cura efetiva e onda, com atualização a cada 0,5 s, configurável e desligado por padrão.

## Histórico e acesso

`user://battle_history.cfg` v2 armazena até 50 relatórios, configuráveis pelo Inspector entre 1 e 200, mais agregados vitalícios. Registro contém resultado (`victory`, `defeat`, `abandoned`), timestamp, fase/dificuldade, ondas, composição, snapshots compactos de atributos/equipamento/talentos/habilidades, métricas por ator e recompensas aceitas. O resumo é salvo ao terminar; falha na escrita agenda retry, em vez de gravar a cada ataque. Baús aceitos podem complementar o relatório recente da vitória. Estimativas offline não são apresentadas como telemetria ativa.

O Perfil dá acesso ao histórico; Aventura tem um atalho para abrir a mesma tela. Filtros cobrem dificuldade, fase, resultado e herói; é possível selecionar dois registros para comparar. Comparação é recusada quando fase, dificuldade, equipe ou inimigos diferem, ou quando duração efetiva difere acima de 15%. O resumo detalhado apresenta visão geral, dano, defesa, cura, habilidades, efeitos e recompensas.

## Limitações

Não há log de cada tick, sincronização online nem reconstrução de histórico anterior à instalação. Algumas aplicações originadas em efeitos cuja origem não chega identificada ao `GameManager` não são atribuídas a um herói. O armazenamento é local e sujeito a remoção junto com dados do app. O painel ao vivo é compacto, não substitui o relatório final.

Teste focado: `tests/test_stage6_battle_history.gd` e verificação de interface em `tests/test_stage6_ui_loading.gd`.
