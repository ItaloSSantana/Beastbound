# Exploração e movimentação visual

## Implementação

JourneyController apresenta a jornada visual que contextualiza o combate automático: deslocamento do cenário, caminhada, entrada de inimigos, ataques, pausa e saída de vitória. Ele reage ao estado da batalha; não executa uma simulação de exploração independente nem decide progressão de campanha.

A apresentação visual da jornada é reconstruída quando o presenter volta à Aventura. A reconstrução refaz a caminhada e os offsets de cenário; o estado da batalha e das unidades vem de GameManager, que persiste como Autoload entre trocas de cena.

A pausa do combate também é refletida pelo controlador visual. Os slots de habilidade podem dar feedback de pressão, mas não ativam habilidades do herói.

## Arquivos principais

- scripts/exploration/journey_controller.gd — animações e resposta aos estados.
- scripts/combat/combat_scene_presenter.gd — sincroniza simulação e apresentação.
- Gameplay_Mobile_1080x1920.tscn — composição da Aventura.

Consulte [Combate](COMBAT.md) para estados e [Microanimações](MICROANIMATIONS.md) para feedback de toque.