class_name NpcHost
extends Node

# The talk with an NPC, wherever NPCs stand (the world, the Tower's floors): what the prompt
# offers when the party walks up (`cue()`, which the area shows), the conversation, and then
# what the NPC does — a recruit joins, a healer, a smith or a merchant opens its service —
# before the party is let go again.

# =================================================================================================
# ELEMENTS
# =================================================================================================

signal recruited(one: Character)
signal sent_home(one: Character)

# -------------------------------------------------------------------------------------------------

var guest: Npc = null

var _save_data: SaveData = null
var _player: PlayerBody = null
var _hud: WorldHud = null
var _conversation: Conversation = null
var _service: ServicePanel = null
var _offer: RecruitPanel = null
var _quests: QuestWatch = null
var _talking: bool = false

# =================================================================================================
# METHODS
# =================================================================================================

# Binds the host to the run, the party's body, the HUD, the conversation and the service panel.
func setup(save_data: SaveData, body: PlayerBody, hud: WorldHud, talk: Conversation,
		panel: ServicePanel) -> void:
	_save_data = save_data
	_player = body
	_hud = hud
	_conversation = talk
	_service = panel
	_conversation.closed.connect(_on_talked)
	_service.closed.connect(_on_served)
	pass

# Gives the host the page that asks whose place a recruit takes when the party is full;
# without one, a recruit who finds it full goes to the Tower.
func set_offer(panel: RecruitPanel) -> void:
	_offer = panel
	_offer.decided.connect(_on_decided)
	pass

# Gives the host the watch that moves the quests on, which a quest's giver talks through.
func set_quests(watch: QuestWatch) -> void:
	_quests = watch
	pass

# Wires one NPC, or frees it at once when it is a recruit the run already has; says whether it
# stays.
func adopt(npc: Npc) -> bool:
	if npc.role == Npc.Role.RECRUIT and npc.record != null \
			and _save_data.member(npc.record.id) != null:
		npc.get_parent().remove_child(npc)
		npc.queue_free()
		return false
	npc.approached.connect(_on_approached)
	npc.departed.connect(_on_departed)
	return true

# Starts a talk with the NPC the party stands by, and says whether there was one: the words of
# their quest's stage for one who gives a quest, else their own.
func interact() -> bool:
	if guest == null or not is_instance_valid(guest) or _talking:
		return false
	_talking = true
	_player.freeze(PlayerBody.Hold.NPC)
	guest.face(_player.global_position)
	var words: Dialogue = guest.record.talk()
	if guest.role == Npc.Role.QUEST and guest.quest != null and _quests != null:
		var told: Dialogue = _quests.words_for(guest.quest)
		words = told if told != null else words
	_conversation.open(_save_data.leader(), guest.record, words)
	return true

# Whether a talk or a service is open.
func busy() -> bool:
	return _talking

# What the prompt offers for the NPC the party stands by, or empty for none or while talking.
func cue() -> String:
	if _talking or guest == null or not is_instance_valid(guest):
		return ""
	return guest.cue()

# =================================================================================================
# OPERATIONS
# =================================================================================================

# Remembers the NPC the party walked up to.
func _on_approached(npc: Npc) -> void:
	guest = npc
	pass

# Forgets the NPC the party walked away from.
func _on_departed(npc: Npc) -> void:
	if guest != npc:
		return
	guest = null
	pass

# The talk is over: a recruit joins the roster (the party when there is room; when there is
# not, the page asks whose place they take, or the Tower has them), a healer,
# smith or merchant opens its service, one who gives a quest moves it on, and anyone else lets
# the party go. A talk the host did not
# start (a resident's in the tower hall) is not its own.
func _on_talked() -> void:
	if not _talking:
		return
	var npc: Npc = guest
	if npc == null or not is_instance_valid(npc):
		_release()
		return
	match npc.role:
		Npc.Role.RECRUIT:
			if _offer != null and _save_data.party().size() >= SaveData.PARTY_SIZE \
					and _save_data.member(npc.record.id) == null:
				_offer.open(_save_data, npc.record)
				_hud.step_aside(true)
				return
			_take_in(npc, null)
		Npc.Role.HEALER, Npc.Role.SMITH, Npc.Role.MERCHANT:
			_service.open(_save_data, npc)
			_hud.step_aside(true)
			return
		Npc.Role.QUEST:
			if _quests != null and npc.quest != null:
				_quests.told(npc.quest)
	_release()
	pass

# The page that asks whose place a recruit takes has its answer: a companion's, or nobody's.
func _on_decided(replaced: Character) -> void:
	if not _talking or not _offer.visible:
		return
	_offer.hide()
	_hud.step_aside(false)
	if guest != null and is_instance_valid(guest):
		_take_in(guest, replaced)
	_release()
	pass

# Takes a recruit into the run: into the party where there is room (a companion who gives
# up their place goes to the Tower, which is said first so that they can leave in mist), or
# on to the Tower, where they go in mist themselves.
func _take_in(npc: Npc, replaced: Character) -> void:
	var one: Character = npc.record
	if replaced != null:
		sent_home.emit(replaced)
	if not _save_data.recruit(one, replaced):
		return
	guest = null
	if _save_data.member(one.id).in_party:
		_hud.announce(tr("%s joins you") % one.display_name)
		npc.get_parent().remove_child(npc)
		npc.queue_free()
	else:
		_hud.announce(tr("%s goes to the Tower") % one.display_name)
		npc.leave_in_mist()
	recruited.emit(one)
	pass

# The service panel closed: the party walks on.
func _on_served() -> void:
	_service.hide()
	_hud.step_aside(false)
	_release()
	pass

# Lets the party walk again.
func _release() -> void:
	_talking = false
	_player.thaw(PlayerBody.Hold.NPC)
	pass
