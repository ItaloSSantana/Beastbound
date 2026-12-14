# Coleções

`CollectionManager` persiste descoberta e contagem histórica em `user://collection_state.cfg` v1, enquanto calcula a posse atual a partir das fontes de verdade. As categorias iniciais são heróis, inimigos, equipamentos, materiais e vínculos. Cada entrada distingue desconhecida, descoberta, anteriormente obtida e atualmente possuída; itens antigos não precisam continuar no inventário para reter a descoberta.

## Fontes e agregação

- Heróis: catálogo de recrutamento + `HeroRoster`; bloqueados não aparecem como adquiridos.
- Inimigos: `BestiaryManager` é a única autoridade para descoberta, região e derrotas; não há segundo contador de Bestiário.
- Materiais/equipamentos fixos: `ItemCatalog` e quantidades em Inventário, Reserva e equipamento.
- Equipamentos aleatórios: agregados por família/template de base (slot/hero/template), sem criar uma linha para cada raridade/afixo. Aquisições históricas permanecem depois que a instância deixa de existir após descarte ou desmontagem; posse é a soma das instâncias da família ainda em inventário, reserva ou equipadas.
- Vínculos: `BondCatalog` e XP persistido por `BondManager`.

Aquisições aceitas recebem IDs de evento para idempotência e são gravadas com rollback em falha. O Bestiário não copia catálogo nem métricas. Saves antigos não recebem descobertas estimadas.

Interface fica no atalho `COLEÇÕES` do Perfil; não cria aba na navegação. O contador geral separa catálogo, descobertas e posse atual. Teste focado: `tests/test_collections_stage6.gd` (23 checks), incluindo equipamento aleatório agregado, desmontagem/remoção de instância e retenção de histórico.
