# Cenas e nós

| Cena | Papel | Controladores/scripts principais | Relações |
| --- | --- | --- | --- |
| `Gameplay_Mobile_1080x1920.tscn` | Cena inicial; Aventura e combate | `ui_safe_area.gd`

## Cena scenes/map/Map.tscn

Derivada de Map_Mobile_1080x1920_Difficulty_Open.tscn. Mantém cabeçalho, capítulos, trilha, dez nós de fase, painel inferior, opções de dificuldade e navegação como nós separados. O nó raiz usa ui_safe_area.gd; filhos MapController, Navegacao_Telas e PressFeedback conectam estado e interação. O painel de dificuldade usa difficulty_selector.gd.
