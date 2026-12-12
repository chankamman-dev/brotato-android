extends CanvasLayer

# Only observe scene roots. Connecting to every spawned node is expensive during a wave.
func _ready() -> void:
	layer = 90
	get_tree().root.connect("child_entered_tree", self, "_on_scene_entered")


func _on_scene_entered(scene: Node) -> void:
	if scene.filename.empty() or not is_instance_valid(MenuData):
		return
	var in_game = scene.filename == MenuData.game_scene
	if not in_game and scene.filename != MenuData.weapon_selection_scene and scene.filename != MenuData.difficulty_selection_scene:
		return

	# A tap can deliver hover *after* selection. The PC preview adds and removes
	# the character a second time, taking its face layers with it. Rebuild only
	# an empty appearance list, before player sprites are created. Never reapply
	# stats or replace existing item cosmetics, including on a resumed run.
	for i in RunData.get_player_count():
		var character = RunData.get_player_character(i)
		if character != null and RunData.get_player_appearances(i).empty():
			RunData.add_item_displayed(character, i)

	if in_game and not RunData.is_coop_run:
		var timer = scene.get_node_or_null("WaveTimer")
		if timer is Timer:
			var stick = preload("res://android/touch_stick.gd").new()
			stick.wave_timer = timer
			timer.connect("tree_exiting", stick, "queue_free")
			add_child(stick)
