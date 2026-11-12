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

# -------------------------------------------------------------------------------------------------

var guest: Npc = null

var _save_data: SaveData = null
var _player: PlayerBody = null
var _hud: WorldHud = null
var _conversation: Conversation = null
var _service: ServicePanel = null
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

# Starts a talk with the NPC the party stands by, and says whether there was one.
func interact() -> bool:
	if guest == null or not is_instance_valid(guest) or _talking:
		return false
	_talking = true
	_player.freeze(PlayerBody.Hold.NPC)
	guest.face(_player.global_position)
	_conversation.open(_save_data.leader(), guest.record, guest.record.talk())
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

# The talk is over: a recruit joins the roster (and the party when there is room), a healer,
# smith or merchant opens its service, and anyone else lets the party go. A talk the host did not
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
			var one: Character = npc.record
			if _save_data.recruit(one):
				_hud.announce(tr("%s joins you") % one.display_name)
				guest = null
				npc.get_parent().remove_child(npc)
				npc.queue_free()
				recruited.emit(one)
		Npc.Role.HEALER, Npc.Role.SMITH, Npc.Role.MERCHANT:
			_service.open(_save_data, npc)
			_hud.step_aside(true)
			return
	_release()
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
