extends RefCounted
class_name TutorialCatalog

## Tutorial copy uses semantic anchor identifiers, never absolute screen coordinates.
const ONBOARDING_ID: StringName = &"first_access"
const ONBOARDING_STEPS: Array[Dictionary] = [
	{"id": "welcome", "screen": &"adventure", "anchor": &"screen_title", "title": "Bem-vindo ao Beastbound", "body": "Maeron e Nyrelle acompanham sua primeira aventura. Escolha um nome e um avatar se quiser; você também pode pular a personalização e começar a jogar.", "completion_event": &"tutorial_continue"},
	{"id": "automatic_battle", "screen": &"adventure", "anchor": &"combat_status", "title": "Combate automático", "body": "Sua equipe luta sozinha. Acompanhe as ações e os pontos de vida durante cada encontro.", "completion_event": &"tutorial_continue"},
	{"id": "waves_and_controls", "screen": &"adventure", "anchor": &"combat_controls", "title": "Ondas e controles", "body": "Os encontros avançam por ondas. Você pode pausar, repetir ou consultar o mapa quando esses controles estiverem disponíveis.", "completion_event": &"tutorial_continue"},
	{"id": "team", "screen": &"heroes", "anchor": &"team_panel", "title": "Sua equipe", "body": "Escolha até três heróis. Níveis, atributos, equipamentos, talentos e habilidades são consultados nas telas correspondentes.", "completion_event": &"tutorial_continue"},
	{"id": "inventory", "screen": &"inventory", "anchor": &"inventory_list", "title": "Inventário", "body": "Gerencie os itens recebidos, a Reserva e as opções do Ferreiro. Confirme operações destrutivas antes de prosseguir.", "completion_event": &"tutorial_continue"},
]

const HELP_TOPICS: Dictionary = {
	&"affinity": {"title": "Afinidade", "body": "A afinidade cresce quando o par de heróis participa de fases concluídas. Os efeitos e limites dependem do vínculo registrado no jogo."},
	&"energy": {"title": "Energia", "body": "A energia é utilizada por atividades que mostram um custo antes da confirmação e se regenera pelo relógio do jogo."},
	&"rarity": {"title": "Raridade", "body": "A raridade identifica a categoria do equipamento e é exibida nos detalhes do item. Os atributos vêm da instância real do equipamento."},
	&"attributes": {"title": "Atributos", "body": "Vida, ataque, defesa e demais valores são calculados pelos sistemas do herói, talentos e equipamentos ativos."},
	&"forge_reforge": {"title": "Reforja", "body": "A Reforja utiliza os custos e regras exibidos pelo Ferreiro. Revise a prévia antes de confirmar."},
	&"forge_disassembly": {"title": "Desmontagem", "body": "A desmontagem consome os equipamentos selecionados e devolve os materiais mostrados na prévia. Itens protegidos não podem ser desmontados."},
	&"auto_loot": {"title": "Loot automático", "body": "As regras definem o destino dos itens elegíveis. A destruição automática possui proteção e exige habilitação explícita."},
	&"offline_rewards": {"title": "Progresso offline", "body": "O resumo de retorno é estimado a partir de tentativas reais recentes da equipe e só considera fases já concluídas. O relógio local pode ser alterado."},
}

static func onboarding() -> Dictionary:
	return {"id": ONBOARDING_ID, "steps": ONBOARDING_STEPS.duplicate(true), "prerequisites": []}

static func get_help(topic_id: StringName) -> Dictionary:
	return (HELP_TOPICS.get(topic_id, {}) as Dictionary).duplicate(true)

static func get_help_topics() -> Array[StringName]:
	var result: Array[StringName] = []
	for key in HELP_TOPICS:
		result.append(StringName(key))
	return result
