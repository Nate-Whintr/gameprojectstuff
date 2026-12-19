extends Node2D

const TILE = 32
const PICKUP_TEXTURES = {"K": "res://Sprites/knife.png", "S": "res://Sprites/file.png", "C": "res://Sprites/file.png"}
const PICKUP_ABILITIES = {"K": "knife", "S": "sprint", "C": "cloak"}
const PICKUP_MESSAGES = {
	"knife": "You found the knife!\nPress Space next to a guard to stab them.",
	"sprint": "Sprint unlocked!\nHold Shift to run.",
	"cloak": "Cloak unlocked!\nPress C to turn invisible for 3 seconds.",
}
const SOLIDS = {"#": "res://Sprites/Wall.png", "B": "res://Sprites/Crate.png", "b": "res://Sprites/box.png", "T": "res://Sprites/Trash can.png"}

var player_scene = preload("res://Scenes/player.tscn")
var enemy_script = preload("res://Scripts/enemy.gd")
var player
var exit_sprite
var exit_position
var exit_open = false
var pickups = []
var finished = false
var hud_label
var message_label
var message_time = 0.0
var bob = 0.0


func _ready():
	RenderingServer.set_default_clear_color(Color(0.08, 0.08, 0.1))
	Game.begin_level()
	build_hud()
	if Game.level >= Game.LEVELS.size():
		finished = true
		show_message("Mission complete!\nEvery target eliminated.\nPress R to play again.")
		return
	var data = Game.LEVELS[Game.level]
	build_level(data["map"])
	show_message(data["name"] + "\n" + data["hint"], 3.5)


func build_level(map):
	var enemies = []
	for y in map.size():
		var row = map[y]
		for x in row.length():
			var c = row[x]
			var pos = Vector2(x * TILE + TILE * 0.5, y * TILE + TILE * 0.5)
			if c == " ":
				continue
			if c != "#":
				add_sprite("res://Sprites/Floor.png", pos, -10)
			if SOLIDS.has(c):
				add_solid(SOLIDS[c], pos)
			elif c == "P":
				var instance = player_scene.instantiate()
				instance.position = pos
				add_child(instance)
				player = instance.get_node("CharacterBody2D")
			elif c == "X":
				exit_position = pos
				exit_sprite = add_sprite("res://Sprites/Exit (Locked).png", pos, -5)
			elif PICKUP_ABILITIES.has(c):
				var item = add_sprite(PICKUP_TEXTURES[c], pos, -4)
				item.set_meta("ability", PICKUP_ABILITIES[c])
				item.set_meta("base", pos)
				pickups.append(item)
			elif c in ["H", "V", "G"]:
				enemies.append([c, pos])
	for entry in enemies:
		var enemy = enemy_script.new()
		enemy.position = entry[1]
		enemy.setup(entry[0], player)
		add_child(enemy)
		enemy.spotted.connect(on_spotted)
	var cam = player.camera
	cam.limit_left = 0
	cam.limit_top = 0
	cam.limit_right = map[0].length() * TILE
	cam.limit_bottom = map.size() * TILE
	cam.reset_smoothing()


func add_sprite(path, pos, layer):
	var sprite = Sprite2D.new()
	sprite.texture = load(path)
	sprite.position = pos
	sprite.z_index = layer
	add_child(sprite)
	return sprite


func add_solid(path, pos):
	var body = StaticBody2D.new()
	body.position = pos
	body.collision_layer = 1
	body.collision_mask = 0
	var shape = CollisionShape2D.new()
	var rect = RectangleShape2D.new()
	rect.size = Vector2(TILE, TILE)
	shape.shape = rect
	body.add_child(shape)
	var sprite = Sprite2D.new()
	sprite.texture = load(path)
	body.add_child(sprite)
	add_child(body)


func build_hud():
	var layer = CanvasLayer.new()
	add_child(layer)
	hud_label = Label.new()
	hud_label.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	hud_label.grow_vertical = Control.GROW_DIRECTION_BEGIN
	hud_label.offset_left = 12
	hud_label.offset_top = -8
	hud_label.offset_bottom = -8
	style_label(hud_label, 16)
	layer.add_child(hud_label)
	message_label = Label.new()
	message_label.set_anchors_preset(Control.PRESET_FULL_RECT)
	message_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	message_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	style_label(message_label, 30)
	layer.add_child(message_label)


func style_label(label, size):
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_constant_override("outline_size", 8)
	label.add_theme_color_override("font_outline_color", Color.BLACK)


func show_message(text, duration = 0.0):
	message_label.text = text
	message_label.visible = true
	message_time = duration


func _process(delta):
	if Input.is_action_just_pressed("restart"):
		if Game.level >= Game.LEVELS.size():
			Game.new_game()
		else:
			Game.restart_level()
		return
	if message_time > 0.0:
		message_time -= delta
		if message_time <= 0.0:
			message_label.visible = false
	if player == null:
		hud_label.text = ""
		return
	bob += delta
	update_pickups()
	update_exit()
	update_hud()


func update_pickups():
	for item in pickups.duplicate():
		item.position = item.get_meta("base") + Vector2(0, sin(bob * 4.0) * 3.0)
		if player.global_position.distance_to(item.get_meta("base")) < 22.0:
			var ability = item.get_meta("ability")
			Game.unlock(ability)
			show_message(PICKUP_MESSAGES[ability], 3.0)
			pickups.erase(item)
			item.queue_free()


func update_exit():
	if finished:
		return
	var remaining = get_tree().get_nodes_in_group("enemies").size()
	if not exit_open and remaining == 0:
		exit_open = true
		exit_sprite.texture = load("res://Sprites/Exit.png")
		show_message("All targets down!\nGet to the exit.", 2.5)
	if exit_open and player.global_position.distance_to(exit_position) < 22.0:
		finished = true
		player.frozen = true
		Game.next_level()


func update_hud():
	var remaining = get_tree().get_nodes_in_group("enemies").size()
	var lines = []
	lines.append("Level %d/%d    Targets left: %d" % [Game.level + 1, Game.LEVELS.size(), remaining])
	lines.append("Knife [Space]: %s" % ("ready" if Game.has("knife") else "locked"))
	lines.append("Sprint [Shift]: %s" % ("ready" if Game.has("sprint") else "locked"))
	lines.append("Cloak [C]: %s" % player.cloak_status())
	lines.append("Restart [R]")
	hud_label.text = "\n".join(lines)


func on_spotted():
	if finished:
		return
	finished = true
	player.frozen = true
	for enemy in get_tree().get_nodes_in_group("enemies"):
		enemy.freeze()
	show_message("You were spotted!")
	await get_tree().create_timer(1.5).timeout
	Game.restart_level()
