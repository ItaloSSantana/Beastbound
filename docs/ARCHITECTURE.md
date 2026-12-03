# Arquitetura

## Organização por responsabilidade

O projeto separa o estado de sessão da apresentação das cenas:

- **Catálogos e modelos:** definem dados base de combatentes

## Mapa e estado da campanha

MapProgression é a fonte de verdade da progressão de capítulos e fases na sessão. MapData, ChapterData e PhaseData definem o catálogo; MapController e DifficultySelector apenas consultam/alteram esse estado por métodos validados. Ao iniciar uma fase, a chamada segue para o GameManager único, que configura o WaveManager e reconstrói a apresentação da Aventura. A troca de cena para o mapa não cria outro simulador.
