# Checklist manual — Etapas 1 a 4

Use um perfil temporário/isolado antes de alterar identidade ou progresso. A validação headless não substitui esta verificação visual.

## Inicialização e shell

- [ ] Abrir o projeto pelo ponto de entrada Boot; conferir status dos dados e Continuar.
- [ ] Confirmar header e TabBar universais, toque no avatar e retorno do overlay de Perfil.
- [ ] Trocar Aventura, Heróis, Inventário e Missões durante combate; confirmar que o combate global continua e a TabBar não duplica.
- [ ] Abrir Mapa e voltar; verificar modais e bloqueio de rotas enquanto estiverem abertos.
- [ ] Conferir Safe Area em aparelho ou viewport com insets.

## Campanha, progressão e recompensas

- [ ] Selecionar fase/dificuldade disponível, pausar/repetir e acompanhar ondas.
- [ ] Validar derrota, vitória, primeiro desbloqueio, recrutamento e avisos pendentes sem repetir recompensa.
- [ ] Conferir recebimento de moedas/itens por catálogos e destino por Inventário/Reserva/loot automático.
- [ ] Encerrar e reabrir durante uma batalha; confirmar retorno em checkpoint seguro.
- [ ] Deixar o app suspenso e voltar; conferir cálculo, teto, moedas, materiais/equipamentos elegíveis, XP, energia e idempotência do resgate.

## Heróis, habilidades e inventário

- [ ] Montar equipe até três integrantes; conferir seleção, atributos, talentos e habilidades.
- [ ] Consultar os detalhes do herói e testar rolagem, categorias e popup demonstrativo.
- [ ] Abrir árvore de habilidades, mover/zoom, equipar/remover escolhas de sessão e voltar.
- [ ] Gerenciar Inventário, Reserva, filtros, bloqueios, descarte, loot automático e Ferreiro; confirmar dados após retornar às telas.
- [ ] Consultar detalhes de vários equipamentos/materiais; verificar cabeçalho/rodapé fixos e rolagem interna.

## Experiência do jogador

- [ ] Em perfil novo, personalizar nome/avatar no onboarding ou continuar sem personalizar; pular e retomar tutorial.
- [ ] Abrir Perfil pelo avatar; conferir campanha, heróis, tempos e estatísticas (contagem a partir desta versão).
- [ ] Ganhar XP com derrota de inimigo, chefe, fase e missão; confirmar atualização de nível/XP no cabeçalho sem bônus de combate.
- [ ] Ajustar volume Master e FPS; exportar backup, restaurar arquivo válido e confirmar rejeição de backup inválido sem sobrescrever save válido.
- [ ] Conferir ajuda contextual e versão/schema em Configurações.

## Pendências conhecidas

- Validação gráfica manual ampla e toque em Android.
- Só existe bus de áudio Master; controles específicos de música/efeitos não estão implementados.
- Estatísticas históricas anteriores à conta não são inferidas.
- Sem sincronização online ou backup fora do dispositivo, sem progressão offline no Balance Optimizer e com teto/coeficientes provisórios.
