# Ferreiro

O Ferreiro permanece acessível pelo botão Forja do Inventário, no modal compartilhado de `scripts/ui/reforge_view.gd`. As quatro áreas são Aprimorar, Reforjar, Fabricar e Desmontar; aprimoramento/reforja existentes foram preservados.

## Fabricação

`scripts/ui/forge_catalog.gd` contém receitas iniciais marcadas como provisórias. A UI apresenta requisitos, recursos, custo, resultado e atributos possíveis. `RewardManager.get_crafting_recipes` fornece o catálogo ao jogador; `preview_craft` valida desbloqueio, materiais (incluindo Reserva), moedas, nível/avanço e espaço sem mutação. `craft_item` valida novamente, gera por `ItemCatalog.generate_reforged`, consome recursos uma vez e reverte todo o estado se não conseguir salvar. O equipamento produzido é uma instância única, com atributos registrados no save.

## Desmontagem

Permite selecionar equipamentos individualmente ou em lote e filtrar raridade. Itens bloqueados ou equipados são inelegíveis. A prévia centralizada pelo `ForgeCatalog` valida armazenamento para todos os materiais retornados antes de consumir itens; os retornos podem ser distribuídos entre Inventário e Reserva. `disassemble_items` aplica a operação atomicamente e reverte se o save falhar. A regra não permite desmontar novamente o mesmo item; operações repetidas não duplicam materiais.

## Transferência entre heróis

O modal `EquipmentTransferModal` permite escolher somente heróis recrutados, consulta `preview_equipment_transfer` para apresentar mudanças de atributos efetivos e exige confirmação. `transfer_equipment` preserva a instância e aprimoramentos, valida slot, compatibilidade e arma de duas mãos, remove a origem, substitui o equipamento do destino e mantém o item substituído na posse do jogador. Alterações são revertidas se falhar a persistência.

## Persistência e limites

Receitas desbloqueadas e contadores de fabricação/desmontagem/transferência ficam em `user://economy.cfg` schema v3 junto à economia e aos equipamentos. Custos e retornos seguem provisórios; não há Loja, receita dependente de compra ou economia definitiva. Não foram criadas mecânicas de combate, bônus novos, nem integração do Balance Optimizer. Aprimorar e Reforjar continuam obedecendo seus fluxos preexistentes.

`tests/test_forge_modes.gd`, `test_inventory_forge_transactions.gd` e `test_equipment_transfer_modal.gd` verificam abas, seleção, prévia, transações, proteção, consistência de posse e feedback de transferência.
