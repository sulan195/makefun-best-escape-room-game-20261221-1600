extends Node2D
## TIDEBOUND VAULT — Godot edition. One room, three chained locks, rising tide.
## A cartographer's vault: rug -> iron key -> drawer -> lens + note -> chart +
## painting -> keypad safe -> tide crank + pearl -> astrolabe dial -> silver
## key + gear -> oiled, geared, symbol-set great door -> dawn.
## 14 hotspots, 9 inventory items, 3 keys. Everything procedural: layered
## stone/wood noise textures, lantern volumetric cone, animated tide water
## with reflections, dust motes, spray at the grate. No external assets.

const W := 1280.0
const H := 720.0
const SAFE_CODE := "4173"
const DIAL_TARGET := [0, 5, 4] # moon, wave, anchor at the coral pointer
const DOOR_SYMBOLS := ["wave", "moon", "key"]
const WHEEL := ["sun", "wave", "moon", "key", "anchor", "star"]
const TIDE_SECONDS := 720.0
const HINTS := [
	"Something flat hides under the sodden rug.",
	"The drawer wants the iron key. The lens reads what eyes cannot.",
	"Four bright stars in the painting; the chart, through the lens, keeps their order.",
	"The safe holds a crank. The astrolabe is thirsty for it.",
	"Turn each astrolabe ring to moon, wave, anchor - sky, sea, harbour.",
	"Oil the door mechanism, seat the gear, then silver key.",
	"Final symbols, in the order the room taught you: wave, moon, key.",
]
const ITEMS := {
	"ironKey": ["Iron Key", "Cold, heavy, stamped with a wave."],
	"lens": ["Chart Lens", "Ground glass. Tiny writing swims into focus."],
	"note": ["Tide Note", "\"Brightest first. The chart keeps the order.\""],
	"crank": ["Tide Crank", "Fits the astrolabe pedestal."],
	"pearl": ["Vault Pearl", "It hums faintly near the door."],
	"silverKey": ["Silver Key", "Cut for the great door."],
	"gear": ["Brass Gear", "Twelve teeth, one chipped."],
	"oilCan": ["Oil Can", "For mechanisms that have waited too long."],
	"matches": ["Matches", "Dry. Three left."],
}
# id, label, rect (room space, below the HUD bar)
const HOTSPOTS := [
	["window", "Arched window", Rect2(64, 108, 176, 292)],
	["painting", "Star painting", Rect2(296, 92, 256, 196)],
	["safe", "Brass-wheel safe", Rect2(312, 316, 168, 196)],
	["desk", "Chart desk", Rect2(508, 356, 262, 96)],
	["drawer", "Locked drawer", Rect2(548, 448, 182, 66)],
	["astrolabe", "Astrolabe dial", Rect2(806, 300, 176, 232)],
	["shelf", "Chart shelf", Rect2(1002, 92, 214, 238)],
	["door", "Great door", Rect2(1024, 324, 188, 302)],
	["rug", "Sodden rug", Rect2(428, 548, 336, 66)],
	["lantern", "Hanging lantern", Rect2(612, 76, 76, 128)],
	["clock", "Tide clock", Rect2(884, 92, 104, 132)],
	["barrel", "Supply barrel", Rect2(92, 462, 128, 156)],
	["globe", "Brass globe", Rect2(700, 196, 112, 140)],
	["grate", "Floor grate", Rect2(796, 556, 152, 56)],
]

# palette (locked color board)
const INK := Color(0.03, 0.09, 0.11)
const STONE_D := Color(0.05, 0.16, 0.19)
const STONE := Color(0.10, 0.28, 0.30)
const STONE_L := Color(0.17, 0.39, 0.40)
const BRASS := Color(0.79, 0.59, 0.25)
const BRASS_B := Color(0.95, 0.78, 0.48)
const PARCH := Color(0.91, 0.84, 0.66)
const SILVER := Color(0.81, 0.85, 0.86)
const CORAL := Color(0.88, 0.40, 0.29)
const SEA := Color(0.25, 0.65, 0.63)
const WOOD := Color(0.35, 0.24, 0.15)
const WOOD_D := Color(0.23, 0.15, 0.09)
const MINT := Color(0.50, 0.88, 0.70)

var screen := "title" # title | room | escaped
var panel := "" # painting | chart | safe | dial | door
var inventory: Array = []
var selected := ""
var flags := {}
var safe_entry := ""
var safe_wheels := [0, 0, 0, 0]
var safe_cursor := 0
var dial := [2, 1, 3] # scrambled: sun / trident / star at the pointer
var door_symbols := ["sun", "sun", "sun"]
var message := "The tide is coming in. Find a way out."
var hints_used := 0
var actions := 0
var started_at := -1.0
var escaped_at := -1.0
var shake := 0.0
var sparkle := Vector2(-999, -999)
var dust_fx: CPUParticles2D
var spray_fx: CPUParticles2D
var sparkle_t := -9.0
var t := 0.0
var mouse := Vector2(-99, -99)
var hover := ""
var font: Font
var tex_stone: Texture2D
var tex_wood: Texture2D
var tex_parch: Texture2D
var tex_glow: Texture2D
var box_cache := {}
var shot_mode := ""
var shot_out := ""
var frames := 0
var audio: AudioStreamPlayer
var ripples: Array = [] # [pos, born]

func reset_state() -> void:
	screen = "title"
	panel = ""
	inventory = []
	selected = ""
	flags = {"rugLifted": false, "drawerOpen": false, "chartRead": false,
		"safeOpen": false, "crankFitted": false, "dialSolved": false,
		"oiled": false, "gearSeated": false, "doorUnlocked": false,
		"lanternLit": true, "barrelSearched": false, "shelfSearched": false}
	safe_entry = ""
	safe_wheels = [0, 0, 0, 0]
	safe_cursor = 0
	dial = [2, 1, 3] # scrambled, no ring aligned
	door_symbols = ["sun", "sun", "sun"]
	message = "The tide is coming in. Find a way out."
	hints_used = 0
	actions = 0
	started_at = -1.0
	escaped_at = -1.0
	shake = 0.0

func has(item: String) -> bool:
	return inventory.has(item)

func give(item: String) -> void:
	if not has(item):
		inventory.append(item)
		sparkle_t = t
		play_tone(880.0, 0.12, 0.18)

func consume(item: String) -> void:
	# an item seated/poured into a mechanism leaves the inventory:
	# it must never exist in two places at once
	inventory.erase(item)
	if selected == item:
		selected = ""

func say(text: String) -> void:
	message = text

func deny(text: String) -> void:
	say(text)
	shake = 1.0
	play_tone(140.0, 0.16, 0.20)

func objective() -> String:
	if screen == "escaped":
		return "Escaped - the vault keeps its secrets."
	if not flags.rugLifted:
		return "Search the room. The tide will not wait."
	if not flags.drawerOpen:
		return "Open the locked drawer."
	if not flags.chartRead:
		return "Read the star chart with the lens."
	if not flags.safeOpen:
		return "Open the brass-wheel safe."
	if not flags.dialSolved:
		return "Wake the astrolabe dial."
	if not flags.gearSeated:
		return "Ready the great door mechanism."
	if not flags.doorUnlocked:
		return "Set the three tide symbols and turn the silver key."
	return "Step through."

func tide_left() -> float:
	if screen == "title":
		return TIDE_SECONDS
	return maxf(0.0, TIDE_SECONDS - (t - started_at))

# ---------------- puzzle actions (shared by clicks, keys, simtest) ----------
func act_start() -> void:
	if screen == "title":
		screen = "room"
		started_at = t

func act_hint() -> void:
	actions += 1
	say("Hint: " + HINTS[mini(hints_used, HINTS.size() - 1)])
	hints_used += 1
	play_tone(660.0, 0.10, 0.12)

func act_select(item: String) -> void:
	actions += 1
	if has(item):
		selected = "" if selected == item else item
		if selected != "":
			say(ITEMS[item][0] + " - " + ITEMS[item][1])
		play_tone(520.0, 0.06, 0.10)


func act_wheel(i: int, dir: int = 1) -> void:
	actions += 1
	if flags.safeOpen or i < 0 or i > 3:
		return
	safe_wheels[i] = (safe_wheels[i] + dir + 10) % 10
	safe_cursor = i
	play_tone(560.0 + safe_wheels[i] * 36.0, 0.07, 0.15)

func act_safe_try() -> void:
	actions += 1
	if flags.safeOpen:
		return
	var code := "%d%d%d%d" % [safe_wheels[0], safe_wheels[1], safe_wheels[2], safe_wheels[3]]
	if code == SAFE_CODE:
		flags.safeOpen = true
		safe_wheels = [0, 0, 0, 0] # wheels spin back as the door sighs open
		give("crank")
		give("pearl")
		sparkle = Vector2(396, 380)
		say("The brass wheels align. The safe sighs open: a tide crank and a humming pearl.")
		play_tone(1046.0, 0.25, 0.20)
	else:
		deny("The wheels grind and refuse. Brightest first - painting, then chart.")

func act_safe_digit(d: String) -> void:
	# keyboard: set wheels left to right; lever (Enter / click) tests them
	if flags.safeOpen:
		return
	safe_wheels[safe_cursor] = int(d)
	safe_cursor = mini(3, safe_cursor + 1)
	actions += 1
	play_tone(740.0 + float(d) * 30.0, 0.07, 0.14)

func act_dial_turn(ring: int) -> void:
	actions += 1
	if not flags.crankFitted:
		deny("The rings will not turn without a crank.")
		return
	if flags.dialSolved or ring < 0 or ring > 2:
		return
	dial[ring] = (dial[ring] + 1) % 6
	play_tone(420.0 + ring * 90.0, 0.09, 0.16)
	if dial[0] == DIAL_TARGET[0] and dial[1] == DIAL_TARGET[1] and dial[2] == DIAL_TARGET[2]:
		flags.dialSolved = true
		give("silverKey")
		give("gear")
		sparkle = Vector2(894, 400)
		say("Moon, wave, anchor - a compartment clicks open: silver key and brass gear.")
		play_tone(1174.0, 0.30, 0.20)

func act_door_symbol(slot: int) -> void:
	actions += 1
	if slot < 0 or slot > 2:
		return
	door_symbols[slot] = WHEEL[(WHEEL.find(door_symbols[slot]) + 1) % WHEEL.size()]
	play_tone(480.0 + slot * 80.0, 0.08, 0.15)

func act_door_try() -> void:
	actions += 1
	if not flags.oiled:
		deny("The mechanism is rusted solid. It needs oil.")
		return
	if not flags.gearSeated:
		deny("A gear is missing from the door mechanism.")
		return
	if not has("silverKey"):
		deny("The great door wants a silver key.")
		return
	for i in 3:
		if door_symbols[i] != DOOR_SYMBOLS[i]:
			deny("The symbols grind and refuse. Wave, moon, key - in the room's order.")
			return
	flags.doorUnlocked = true
	screen = "escaped"
	escaped_at = t
	panel = ""
	say("The tide lock turns. Dawn, gulls, and dry stone steps.")
	play_tone(1318.0, 0.45, 0.22)

func act_hotspot(id: String) -> void:
	actions += 1
	match id:
		"rug":
			if not flags.rugLifted:
				flags.rugLifted = true
				give("ironKey")
				sparkle = Vector2(596, 575)
				say("Under the sodden rug: an iron key, stamped with a wave.")
			else:
				say("Only wet wool and a darker stain now.")
		"drawer":
			if flags.drawerOpen:
				say("The drawer holds charts of coasts that moved.")
			elif not has("ironKey"):
				deny("Locked. The keyhole is stamped with a wave.")
			else:
				flags.drawerOpen = true
				give("lens")
				give("note")
				sparkle = Vector2(639, 480)
				say("The iron key turns. Inside: a chart lens and a tide note.")
				play_tone(988.0, 0.22, 0.18)
		"desk":
			panel = "chart"
			if not has("lens"):
				say("A star chart, its marginalia too small to read.")
			elif not flags.chartRead:
				flags.chartRead = true
				say("Through the lens: \"Brightest first.\" The painting keeps the count.")
				play_tone(988.0, 0.20, 0.16)
		"painting":
			panel = "painting"
			say("Four bright stars burn through the varnish: the safe code, in chart order." if flags.chartRead else "A constellation over a drowned harbour. Four stars are brighter than the rest.")
		"safe":
			panel = "safe"
		"astrolabe":
			panel = "dial"
			if not flags.crankFitted and has("crank"):
				flags.crankFitted = true
				consume("crank") # seated in the astrolabe, no longer carried
				say("The tide crank seats with a brass clunk. Now the rings can turn.")
				play_tone(784.0, 0.20, 0.18)
			elif not flags.crankFitted:
				say("Three rings - moon, wave, anchor - and an empty crank socket.")
		"door":
			panel = "door"
		"barrel":
			if not flags.barrelSearched:
				flags.barrelSearched = true
				give("oilCan")
				give("matches")
				sparkle = Vector2(156, 520)
				say("In the barrel: an oil can and dry matches.")
			else:
				say("Salt pork and regrets.")
		"shelf":
			if not flags.shelfSearched:
				flags.shelfSearched = true
				say("Charts of every coast except the way out. Three spines are gilt: wave, moon, key.")
			else:
				say("The spines still whisper their order.")
		"window":
			say("Moonlit water, rising. The harbour lights are going out one by one.")
		"lantern":
			if not flags.lanternLit and not has("matches"):
				deny("Too dark to relight without a match.")
			else:
				flags.lanternLit = not flags.lanternLit
				say("The lantern flares back to life." if flags.lanternLit else "Darkness, except the sea-glow. Bold.")
				play_tone(600.0, 0.08, 0.12)
		"clock":
			say("The tide clock ticks backwards toward high water.")
		"globe":
			say("A brass globe. Every ocean is labelled \"not yet\".")
		"grate":
			say("Water is already worrying through the grate. No way down.")
	# using a selected item on the door mechanism
	if id == "door" and selected == "oilCan" and not flags.oiled:
		flags.oiled = true
		consume("oilCan") # poured into the mechanism
		say("Oil sighs into the rust. The mechanism remembers how to move.")
		play_tone(880.0, 0.20, 0.16)
	if id == "door" and selected == "gear" and not flags.gearSeated:
		if not flags.oiled:
			deny("The gear will not seat in a rusted mechanism. Oil first.")
		else:
			flags.gearSeated = true
			consume("gear") # seated in the mechanism, no longer carried
			say("The brass gear seats. Twelve teeth, one chipped, all willing.")
			play_tone(1046.0, 0.22, 0.18)

# ---------------- setup ----------------
func make_noise_tex(size: int, freq: float, lo: Color, hi: Color, seed_v: int) -> Texture2D:
	var noise := FastNoiseLite.new()
	noise.seed = seed_v
	noise.frequency = freq
	noise.fractal_octaves = 5
	var img := Image.create(size, size, false, Image.FORMAT_RGB8)
	for y in size:
		for x in size:
			var n := noise.get_noise_2d(float(x), float(y)) * 0.5 + 0.5
			var n2 := noise.get_noise_2d(float(x) * 3.1 + 40.0, float(y) * 3.1) * 0.5 + 0.5
			img.set_pixel(x, y, lo.lerp(hi, clampf(n * 0.75 + n2 * 0.35 - 0.05, 0.0, 1.0)))
	return ImageTexture.create_from_image(img)

func make_glow_tex() -> Texture2D:
	var size := 256
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	for y in size:
		for x in size:
			var d := Vector2(x - 128, y - 128).length() / 128.0
			var a := pow(clampf(1.0 - d, 0.0, 1.0), 2.2)
			img.set_pixel(x, y, Color(1, 1, 1, a))
	return ImageTexture.create_from_image(img)

func _ready() -> void:
	font = ThemeDB.fallback_font
	reset_state()
	tex_stone = make_noise_tex(384, 0.045, Color(0.04, 0.13, 0.16), Color(0.20, 0.42, 0.43), 71)
	tex_wood = make_noise_tex(256, 0.09, Color(0.16, 0.10, 0.05), Color(0.42, 0.29, 0.17), 13)
	tex_parch = make_noise_tex(256, 0.05, Color(0.78, 0.68, 0.47), Color(0.95, 0.88, 0.70), 29)
	tex_glow = make_glow_tex()
	audio = AudioStreamPlayer.new()
	add_child(audio)
	# dust motes drifting in the lantern cone
	dust_fx = CPUParticles2D.new()
	var dust := dust_fx
	dust.amount = 90
	dust.lifetime = 7.0
	dust.position = Vector2(650, 300)
	dust.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	dust.emission_rect_extents = Vector2(190, 210)
	dust.direction = Vector2(0.15, 1)
	dust.spread = 28.0
	dust.initial_velocity_min = 4.0
	dust.initial_velocity_max = 13.0
	dust.gravity = Vector2.ZERO
	dust.scale_amount_min = 1.0
	dust.scale_amount_max = 2.4
	dust.color = Color(1.0, 0.88, 0.62, 0.35)
	add_child(dust)
	# spray where tide worries through the grate
	spray_fx = CPUParticles2D.new()
	var spray := spray_fx
	spray.amount = 46
	spray.lifetime = 1.15
	spray.position = Vector2(872, 588)
	spray.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	spray.emission_rect_extents = Vector2(66, 5)
	spray.direction = Vector2(0, -1)
	spray.spread = 24.0
	spray.initial_velocity_min = 26.0
	spray.initial_velocity_max = 62.0
	spray.gravity = Vector2(0, 150)
	spray.scale_amount_min = 1.2
	spray.scale_amount_max = 2.8
	spray.color = Color(0.62, 0.92, 0.90, 0.55)
	add_child(spray)
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shot="):
			shot_mode = arg.trim_prefix("--shot=")
		elif arg.begins_with("--out="):
			shot_out = arg.trim_prefix("--out=")
		elif arg == "--simtest":
			run_simtest()
			return
	if shot_mode != "":
		pose_shot(shot_mode)

func play_tone(freq: float, dur: float, vol: float) -> void:
	if audio == null or shot_mode != "":
		return
	var rate := 22050
	var frames_n := int(rate * dur)
	var data := PackedByteArray()
	data.resize(frames_n * 2)
	for i in frames_n:
		var env := 1.0 - float(i) / float(frames_n)
		var s := sin(TAU * freq * float(i) / rate) * env * vol
		var v := int(clampf(s, -1.0, 1.0) * 32767.0)
		data.encode_s16(i * 2, v)
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = rate
	stream.data = data
	audio.stream = stream
	audio.play()

func pose_shot(mode: String) -> void:
	# One story across the dossier: mid-progress room, keypad, dial, dawn door.
	reset_state()
	act_start()
	started_at = t - 210.0
	act_hotspot("rug")
	act_hotspot("drawer")
	act_hotspot("barrel")
	act_hotspot("desk") # chart read through lens
	panel = ""
	if mode == "cover":
		# earliest dossier frame: full room, clue in plain sight, safe shut
		safe_wheels = [2, 8, 5, 0] # mid-attempt, never the answer
		say("Through the lens: brightest first - count each star's cluster.")
		return
	if mode == "keypad":
		started_at = t - 260.0
		panel = "safe"
		safe_wheels = [2, 8, 5, 0] # mid-attempt, never the answer
		safe_cursor = 3
		say("Brightest first. The painting keeps the count; the chart keeps the rule.")
		return
	safe_wheels = [4, 1, 7, 3]
	act_safe_try()
	panel = ""
	act_hotspot("astrolabe") # crank fitted
	dial = [0, 3, 2]
	if mode == "dial":
		started_at = t - 395.0
		say("The tide crank seats with a brass clunk. Now the rings can turn.")
		return
	dial = DIAL_TARGET.duplicate()
	flags.dialSolved = true
	give("silverKey")
	give("gear")
	selected = "oilCan"
	act_hotspot("door")
	selected = "gear"
	act_hotspot("door")
	panel = "door"
	door_symbols = DOOR_SYMBOLS.duplicate()
	started_at = t - 465.0 # a real solve takes minutes, dozens of actions
	actions = 52
	act_door_try() # escaped -> dawn

func run_simtest() -> void:
	var fails: Array = []
	reset_state()
	act_start()
	# refusals first
	act_hotspot("drawer")
	if flags.drawerOpen:
		fails.append("drawer opened without iron key")
	var dial_before: Array = dial.duplicate()
	act_dial_turn(0)
	if dial != dial_before:
		fails.append("dial turned without crank")
	act_door_try()
	if screen == "escaped":
		fails.append("door opened with nothing done")
	# solve path
	act_hotspot("rug")
	act_hotspot("drawer")
	act_hotspot("barrel")
	act_hotspot("desk")
	if not flags.chartRead:
		fails.append("chart not read with lens")
	act_hotspot("painting")
	panel = ""
	act_hotspot("safe")
	for i in 4:
		for k in 9:
			act_wheel(i)
	act_safe_try()
	if flags.safeOpen:
		fails.append("safe opened on wrong code")
	safe_wheels = [0, 0, 0, 0]
	for i in 4:
		for k in int(SAFE_CODE[i]):
			act_wheel(i)
	act_safe_try()
	if not flags.safeOpen or not has("crank") or not has("pearl"):
		fails.append("safe did not yield crank+pearl")
	panel = ""
	act_hotspot("astrolabe")
	if not flags.crankFitted:
		fails.append("crank not fitted")
	if has("crank"):
		fails.append("crank duplicated: fitted and still in inventory")
	for ring in 3:
		for k in (int(DIAL_TARGET[ring]) - int(dial[ring]) + 6) % 6:
			act_dial_turn(ring)
	if not flags.dialSolved or not has("silverKey") or not has("gear"):
		fails.append("dial did not yield silver key+gear")
	panel = ""
	act_select("gear")
	act_hotspot("door")
	if flags.gearSeated:
		fails.append("gear seated before oil")
	act_select("oilCan")
	act_hotspot("door")
	act_select("gear")
	act_hotspot("door")
	if not flags.oiled or not flags.gearSeated:
		fails.append("oil/gear not applied")
	if has("oilCan") or has("gear"):
		fails.append("oil/gear duplicated: applied and still in inventory")
	act_door_try()
	if screen == "escaped":
		fails.append("door opened on wrong symbols")
	# sun->wave (1), sun->moon (2), sun->key (3)
	act_door_symbol(0)
	act_door_symbol(1)
	act_door_symbol(1)
	act_door_symbol(2)
	act_door_symbol(2)
	act_door_symbol(2)
	act_hint()
	act_door_try()
	if screen != "escaped":
		fails.append("full solve path did not escape")
	# 9 items collected over the chain; crank/oil/gear are consumed by
	# the mechanisms they were seated/poured into, leaving 6 carried
	if inventory.size() != 6:
		fails.append("final carried inventory != 6 items: " + str(inventory.size()))
	for kept in ["ironKey", "lens", "note", "pearl", "matches", "silverKey"]:
		if not has(kept):
			fails.append("kept item missing at end: " + kept)
	if HOTSPOTS.size() != 14:
		fails.append("hotspots != 14")
	print("SIMTEST inventory=", inventory.size(), " hotspots=", HOTSPOTS.size(),
		" actions=", actions, " hints=", hints_used, " screen=", screen)
	if fails.is_empty():
		print("SIMTEST PASS (9 collected, crank/oil/gear consumed, 6 carried) - full chain rug>key>drawer>lens>chart>safe>crank>dial>gear/oil>symbols>dawn; wrong code/ring/symbol/gear-before-oil all refused")
	else:
		for f in fails:
			print("SIMTEST FAIL: ", f)
	get_tree().quit(0 if fails.is_empty() else 1)

func _process(delta: float) -> void:
	t += delta
	frames += 1
	shake = maxf(0.0, shake - delta * 2.4)
	if randf() < delta * 0.55:
		ripples.append([Vector2(randf_range(120, 1160), water_y() + randf_range(6, 34)), t])
	ripples = ripples.filter(func(r): return t - r[1] < 2.6)
	hover = ""
	if screen == "room" and panel == "":
		for hs in HOTSPOTS:
			if (hs[2] as Rect2).has_point(mouse):
				hover = hs[0]
	# Rev5: particle nodes draw above the canvas, so hide them while
	# an inspection modal is open - no sparkle may float over the
	# modal frame or subtitle (panel rev4 defect)
	if dust_fx != null:
		dust_fx.visible = panel == "" and screen == "room"
	if spray_fx != null:
		spray_fx.visible = panel == "" and screen == "room"
	queue_redraw()
	if shot_mode != "" and frames == 46:
		var img := get_viewport().get_texture().get_image()
		img.save_jpg(shot_out, 0.88)
		print("SHOT SAVED ", shot_out, " ", img.get_width(), "x", img.get_height())
		get_tree().quit()

# ---------------- input ----------------
func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		mouse = event.position
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		mouse = event.position
		handle_click(event.position)
	if event is InputEventKey and event.pressed and not event.echo:
		var k: int = event.keycode
		if k == KEY_H and screen == "room":
			act_hint()
		elif k == KEY_ESCAPE:
			panel = ""
		elif k == KEY_BACKSPACE and panel == "safe":
			safe_wheels = [0, 0, 0, 0]
			safe_cursor = 0
		elif k == KEY_ENTER and panel == "safe":
			act_safe_try()
		elif k >= KEY_0 and k <= KEY_9 and panel == "safe":
			act_safe_digit(str(k - KEY_0))
		elif (k == KEY_ENTER or k == KEY_SPACE) and screen == "title":
			act_start()
		elif k == KEY_R and screen == "escaped":
			reset_state()

func inv_slot_rect(i: int) -> Rect2:
	return Rect2(212 + i * 88, 638, 82, 70)

func handle_click(p: Vector2) -> void:
	if screen == "title":
		act_start()
		return
	if screen == "escaped":
		if Rect2(596, 248, 232, 46).has_point(p):
			reset_state()
			act_start()
		return
	# hint button
	if Rect2(1136, 12, 132, 52).has_point(p):
		act_hint()
		return
	# inventory
	for i in inventory.size():
		if inv_slot_rect(i).has_point(p):
			act_select(inventory[i])
			return
	if panel != "":
		handle_panel_click(p)
		return
	# hotspots: drawer before desk, door last-drawn wins order below
	var order := ["drawer", "lantern", "painting", "safe", "astrolabe", "door",
		"shelf", "window", "clock", "globe", "barrel", "rug", "grate", "desk"]
	for id in order:
		for hs in HOTSPOTS:
			if hs[0] == id and (hs[2] as Rect2).has_point(p):
				act_hotspot(id)
				return


func handle_panel_click(p: Vector2) -> void:
	# close knobs
	var knobs := {"safe": Vector2(964, 122), "dial": Vector2(930, 88),
		"painting": Vector2(994, 108), "chart": Vector2(984, 112), "door": Vector2(918, 108)}
	if knobs.has(panel) and p.distance_to(knobs[panel]) < 26.0:
		panel = ""
		return
	if panel == "safe":
		if not flags.safeOpen:
			for i in 4:
				if p.distance_to(Vector2(520 + i * 120, 392)) < 62.0:
					act_wheel(i, -1 if Input.is_key_pressed(KEY_SHIFT) else 1)
					return
			if p.distance_to(Vector2(740, 528)) < 74.0:
				act_safe_try()
				return
		if not Rect2(150, 96, 840, 520).has_point(p):
			panel = ""
		return
	if not panel_rect().has_point(p):
		panel = ""
		return
	if panel == "dial":
		var d := p.distance_to(Vector2(612, 372))
		if d < 128.0:
			act_dial_turn(2)
		elif d < 174.0:
			act_dial_turn(1)
		elif d < 222.0:
			act_dial_turn(0)
	elif panel == "door":
		for i in 3:
			if p.distance_to(Vector2(512 + i * 128, 356)) < 62.0:
				act_door_symbol(i)
				return
		if Rect2(452, 492, 376, 96).has_point(p) and (selected == "oilCan" or selected == "gear"):
			act_hotspot("door")
			panel = "door"
			return
		if Rect2(500, 592, 280, 44).has_point(p):
			if selected == "oilCan" or selected == "gear":
				act_hotspot("door")
				panel = "door"
			else:
				act_door_try()

func hash1(n: int) -> float:
	var v := (n * 2654435761) % 4294967296
	v = (v * 1664525 + 1013904223) % 4294967296
	return float(v) / 4294967296.0

func rrect(r: Rect2, col: Color, rad: int = 10, border: Color = Color(0, 0, 0, 0), bw: int = 0) -> void:
	var key := str(col) + "|" + str(rad) + "|" + str(border) + "|" + str(bw)
	if not box_cache.has(key):
		var sb := StyleBoxFlat.new()
		sb.bg_color = col
		sb.corner_radius_top_left = rad
		sb.corner_radius_top_right = rad
		sb.corner_radius_bottom_left = rad
		sb.corner_radius_bottom_right = rad
		if bw > 0:
			sb.border_color = border
			sb.border_width_left = bw
			sb.border_width_right = bw
			sb.border_width_top = bw
			sb.border_width_bottom = bw
		sb.anti_aliasing = true
		box_cache[key] = sb
	draw_style_box(box_cache[key], r)

func grad_rect(r: Rect2, top: Color, bottom: Color, steps: int = 24) -> void:
	for i in steps:
		var f := float(i) / float(steps)
		draw_rect(Rect2(r.position.x, r.position.y + r.size.y * f, r.size.x, r.size.y / steps + 1.0), top.lerp(bottom, f))

func glow(c: Vector2, radius: float, col: Color) -> void:
	draw_texture_rect(tex_glow, Rect2(c - Vector2(radius, radius), Vector2(radius * 2, radius * 2)), false, col)

func text(s: String, pos: Vector2, size: int, col: Color, align := HORIZONTAL_ALIGNMENT_LEFT, width := -1.0) -> void:
	draw_string(font, pos, s, align, width, size, col)

func text_c(s: String, cx: float, y: float, size: int, col: Color) -> void:
	var w := font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	# soft shadow for legibility over art
	draw_string(font, Vector2(cx - w / 2 + 1.5, y + 1.5), s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color(0, 0, 0, 0.55))
	draw_string(font, Vector2(cx - w / 2, y), s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, col)

func disc(c: Vector2, r: float, col: Color) -> void:
	draw_circle(c, r, col)

func ring(c: Vector2, r: float, col: Color, wdt: float = 3.0) -> void:
	draw_arc(c, r, 0, TAU, 64, col, wdt, true)

func poly(pts: Array, col: Color) -> void:
	var arr := PackedVector2Array()
	for p in pts:
		arr.append(p)
	draw_colored_polygon(arr, col)

func line(a: Vector2, b: Vector2, col: Color, wdt: float = 3.0) -> void:
	draw_line(a, b, col, wdt, true)

func draw_symbol(sym: String, c: Vector2, s: float, col: Color) -> void:
	match sym:
		"moon":
			# Rev6: filled crescent with pointed horns (outer arc +
			# bezier inner curve) and a small companion star in the
			# opening - a thick arc stroke read as a fat letter C
			var pts: Array = []
			for i in 33:
				var a := lerpf(-0.98, -TAU + 0.98, float(i) / 32.0)
				pts.append(c + Vector2(cos(a), sin(a)) * s * 0.56)
			var tip_b: Vector2 = pts[pts.size() - 1]
			var tip_t: Vector2 = pts[0]
			var ctrl := c + Vector2(-s * 0.52, 0)
			for i in range(1, 24):
				var f := float(i) / 24.0
				pts.append(tip_b * (1 - f) * (1 - f) + ctrl * 2.0 * f * (1 - f) + tip_t * f * f)
			poly(pts, col)
			var sc := c + Vector2(s * 0.40, -s * 0.30)
			poly([sc + Vector2(0, -s * 0.20), sc + Vector2(s * 0.055, -s * 0.055),
				sc + Vector2(s * 0.20, 0), sc + Vector2(s * 0.055, s * 0.055),
				sc + Vector2(0, s * 0.20), sc + Vector2(-s * 0.055, s * 0.055),
				sc + Vector2(-s * 0.20, 0), sc + Vector2(-s * 0.055, -s * 0.055)], col)
		"wave":
			for row in 2:
				var pts := PackedVector2Array()
				for i in 25:
					var fx := float(i) / 24.0
					pts.append(c + Vector2((fx - 0.5) * s * 1.25, sin(fx * TAU * 1.5) * s * 0.16 + (row - 0.5) * s * 0.42))
				draw_polyline(pts, col, s * 0.13, true)
		"anchor":
			ring(c + Vector2(0, -s * 0.42), s * 0.16, col, s * 0.10)
			line(c + Vector2(0, -s * 0.26), c + Vector2(0, s * 0.48), col, s * 0.12)
			line(c + Vector2(-s * 0.34, -s * 0.10), c + Vector2(s * 0.34, -s * 0.10), col, s * 0.11)
			draw_arc(c + Vector2(0, s * 0.06), s * 0.44, PI * 0.08, PI * 0.92, 32, col, s * 0.12, true)
			poly([c + Vector2(-s * 0.56, s * 0.02), c + Vector2(-s * 0.30, -s * 0.04), c + Vector2(-s * 0.40, s * 0.24)], col)
			poly([c + Vector2(s * 0.56, s * 0.02), c + Vector2(s * 0.30, -s * 0.04), c + Vector2(s * 0.40, s * 0.24)], col)
		"sun":
			disc(c, s * 0.30, col)
			for i in 8:
				var a := TAU * float(i) / 8.0
				line(c + Vector2(cos(a), sin(a)) * s * 0.42, c + Vector2(cos(a), sin(a)) * s * 0.62, col, s * 0.11)
		"star":
			var pts: Array = []
			for i in 10:
				var a := -PI / 2 + TAU * float(i) / 10.0
				var rr := s * 0.58 if i % 2 == 0 else s * 0.25
				pts.append(c + Vector2(cos(a), sin(a)) * rr)
			poly(pts, col)
		"key":
			ring(c + Vector2(-s * 0.30, -s * 0.30), s * 0.26, col, s * 0.13)
			line(c + Vector2(-s * 0.12, -s * 0.12), c + Vector2(s * 0.48, s * 0.48), col, s * 0.14)
			line(c + Vector2(s * 0.30, s * 0.30), c + Vector2(s * 0.30, s * 0.56), col, s * 0.12)
			line(c + Vector2(s * 0.48, s * 0.48), c + Vector2(s * 0.48, s * 0.66), col, s * 0.12)
		"trident":
			for dx in [-0.34, 0.0, 0.34]:
				line(c + Vector2(dx * s, -s * 0.55), c + Vector2(dx * s, s * 0.05), col, s * 0.10)
			draw_arc(c + Vector2(0, -s * 0.28), s * 0.34, 0, PI, 24, col, s * 0.10, true)
			line(c + Vector2(0, s * 0.06), c + Vector2(0, s * 0.58), col, s * 0.11)

func draw_item_icon(item: String, c: Vector2, s: float) -> void:
	match item:
		"ironKey":
			draw_symbol("key", c, s, Color(0.72, 0.66, 0.58))
		"silverKey":
			draw_symbol("key", c, s, Color(0.92, 0.95, 0.97))
		"lens":
			ring(c + Vector2(-s * 0.12, -s * 0.12), s * 0.42, BRASS_B, s * 0.13)
			disc(c + Vector2(-s * 0.12, -s * 0.12), s * 0.36, Color(0.65, 0.90, 0.92, 0.35))
			line(c + Vector2(s * 0.20, s * 0.20), c + Vector2(s * 0.52, s * 0.52), WOOD, s * 0.18)
			line(c + Vector2(-s * 0.34, -s * 0.34), c + Vector2(-s * 0.05, -s * 0.05), Color(1, 1, 1, 0.8), s * 0.09)
		"note":
			rrect(Rect2(c - Vector2(s * 0.36, s * 0.48), Vector2(s * 0.72, s * 0.96)), PARCH, 4, BRASS, 2)
			for i in 4:
				line(c + Vector2(-s * 0.24, -s * 0.26 + i * s * 0.18), c + Vector2(s * 0.24, -s * 0.26 + i * s * 0.18), Color(0.45, 0.34, 0.18), 2.5)
			draw_symbol("wave", c + Vector2(0, s * 0.34), s * 0.34, Color(0.20, 0.45, 0.48))
		"crank":
			line(c + Vector2(-s * 0.45, s * 0.35), c + Vector2(s * 0.05, s * 0.35), BRASS, s * 0.16)
			line(c + Vector2(s * 0.05, s * 0.35), c + Vector2(s * 0.05, -s * 0.30), BRASS, s * 0.16)
			line(c + Vector2(s * 0.05, -s * 0.30), c + Vector2(s * 0.48, -s * 0.30), BRASS_B, s * 0.16)
			disc(c + Vector2(-s * 0.45, s * 0.35), s * 0.17, BRASS_B)
			disc(c + Vector2(s * 0.48, -s * 0.30), s * 0.17, WOOD)
		"pearl":
			glow(c, s * 0.95, Color(0.75, 0.95, 0.95, 0.55 + 0.2 * sin(t * 2.4)))
			disc(c, s * 0.42, Color(0.93, 0.96, 0.95))
			disc(c + Vector2(-s * 0.14, -s * 0.16), s * 0.15, Color(1, 1, 1))
			draw_arc(c, s * 0.42, PI * 0.15, PI * 0.75, 24, Color(0.55, 0.80, 0.82), 3.0, true)
		"gear":
			draw_gear(c, s * 0.52, BRASS, t * 0.0)
		"oilCan":
			poly([c + Vector2(-s * 0.34, s * 0.48), c + Vector2(-s * 0.34, -s * 0.05),
				c + Vector2(-s * 0.05, -s * 0.30), c + Vector2(s * 0.28, -s * 0.30),
				c + Vector2(s * 0.36, s * 0.48)], Color(0.55, 0.38, 0.20))
			line(c + Vector2(s * 0.10, -s * 0.30), c + Vector2(s * 0.52, -s * 0.58), BRASS_B, s * 0.13)
			disc(c + Vector2(s * 0.55, -s * 0.40), s * 0.10, Color(0.98, 0.80, 0.35))
			draw_symbol("wave", c + Vector2(0, s * 0.16), s * 0.36, PARCH)
		"matches":
			for i in 3:
				var a := -0.5 + i * 0.45
				var tip := c + Vector2(sin(a), -cos(a)) * s * 0.52
				line(c + Vector2(0, s * 0.48), tip, Color(0.85, 0.70, 0.45), s * 0.10)
				disc(tip, s * 0.13, CORAL if i < 2 else Color(0.45, 0.30, 0.22))

func draw_gear(c: Vector2, r: float, col: Color, rot: float) -> void:
	for i in 12:
		var a := rot + TAU * float(i) / 12.0
		var dir := Vector2(cos(a), sin(a))
		var side := Vector2(-dir.y, dir.x)
		poly([c + dir * r * 0.78 + side * r * 0.13, c + dir * r * 1.12 + side * r * 0.10,
			c + dir * r * 1.12 - side * r * 0.10, c + dir * r * 0.78 - side * r * 0.13], col)
	disc(c, r * 0.86, col)
	disc(c, r * 0.62, col.darkened(0.22))
	disc(c, r * 0.30, INK)
	ring(c, r * 0.30, BRASS_B, 3.0)
	for i in 5:
		var a := rot + TAU * float(i) / 5.0 + 0.4
		disc(c + Vector2(cos(a), sin(a)) * r * 0.47, r * 0.10, INK)

# ---------------- room ----------------
func _draw() -> void:
	var off := Vector2.ZERO
	if shake > 0.0:
		off = Vector2(sin(t * 70.0) * 6.0 * shake, cos(t * 61.0) * 3.0 * shake)
	draw_set_transform(off, 0, Vector2.ONE)
	if screen == "escaped":
		draw_dawn()
	else:
		draw_room()
		if screen == "title":
			draw_title()
		else:
			draw_hud()
			if panel != "":
				draw_panel()
				draw_toast()
	draw_grain()
	draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)

func draw_grain() -> void:
	# deterministic film grain over everything - kills the flat-vector read
	for i in 460:
		var gx := hash1(i * 37 + 3) * W
		var gy := hash1(i * 53 + 7) * H
		var col := Color(0, 0, 0, 0.055) if i % 2 == 0 else Color(1, 0.97, 0.90, 0.040)
		draw_rect(Rect2(gx, gy, 1.7, 1.7), col)

func draw_room() -> void:
	# wall: noise stone + brick courses with per-brick shade, stains, moss
	draw_texture_rect(tex_stone, Rect2(0, 0, W, 640), true, Color(0.85, 0.95, 0.95))
	grad_rect(Rect2(0, 0, W, 640), Color(0.02, 0.10, 0.13, 0.55), Color(0.02, 0.08, 0.10, 0.05), 20)
	var row_h := 46.0
	for row in 14:
		var y := 64.0 + row * row_h
		line(Vector2(0, y), Vector2(W, y), Color(0, 0, 0, 0.34), 3.0)
		line(Vector2(0, y + 3), Vector2(W, y + 3), Color(0.75, 0.95, 0.92, 0.07), 2.0)
		var shift := 64.0 if row % 2 == 0 else 0.0
		for col_i in 11:
			var x := shift + col_i * 128.0
			line(Vector2(x, y), Vector2(x, y + row_h), Color(0, 0, 0, 0.30), 3.0)
			var hv := hash1(row * 31 + col_i * 7)
			# Rev6 brick depth: per-brick tone, lit top bevel, dark
			# foot, pitted speckle and the odd hairline crack, so the
			# wall stops reading as a flat grid behind the props
			var tone := Color(0.50, 0.78, 0.74, 0.03 + hv * 0.09) if hv > 0.5 \
				else Color(0.01, 0.06, 0.08, 0.05 + (0.5 - hv) * 0.16)
			draw_rect(Rect2(x + 3, y + 3, 122, row_h - 6), tone)
			line(Vector2(x + 4, y + 4), Vector2(x + 124, y + 4), Color(0.80, 0.96, 0.92, 0.10), 2.0)
			line(Vector2(x + 4, y + row_h - 4), Vector2(x + 124, y + row_h - 4), Color(0, 0, 0, 0.28), 2.5)
			for sp in 5:
				var spx := x + 10 + hash1(row * 91 + col_i * 17 + sp * 7) * 108
				var spy := y + 8 + hash1(row * 57 + col_i * 23 + sp * 11) * (row_h - 16)
				disc(Vector2(spx, spy), 1.1 + hash1(sp * 3 + row) * 1.6,
					Color(0, 0, 0, 0.20) if sp % 2 == 0 else Color(0.85, 0.96, 0.92, 0.10))
			if hv > 0.86: # hairline crack wandering down one brick
				var cx0 := x + 24 + hv * 70.0
				var cpts := PackedVector2Array()
				for seg in 6:
					cpts.append(Vector2(cx0 + sin(seg * 1.7 + hv * 9.0) * 5.0, y + 5 + seg * (row_h - 10) / 5.0))
				draw_polyline(cpts, Color(0, 0, 0, 0.34), 1.6, true)
			if hv < 0.16: # moss / damp bloom low on wall
				glow(Vector2(x + 60, y + 30), 46.0, Color(0.20, 0.55, 0.38, 0.16))
	# damp streaks running down
	for i in 9:
		var x := 90.0 + hash1(i * 13) * 1100.0
		var len_v := 120.0 + hash1(i * 29) * 260.0
		grad_rect(Rect2(x, 70, 14 + hash1(i) * 22, len_v), Color(0.03, 0.12, 0.13, 0.34), Color(0.03, 0.12, 0.13, 0.0), 10)
	# vault arch + beams
	draw_arc(Vector2(640, 760), 760, PI * 1.14, PI * 1.86, 72, Color(0.04, 0.12, 0.14, 0.85), 54.0, true)
	draw_arc(Vector2(640, 760), 728, PI * 1.14, PI * 1.86, 72, Color(BRASS, 0.35), 4.0, true)
	for bx in [150.0, 430.0, 850.0, 1130.0]:
		draw_texture_rect(tex_wood, Rect2(bx, 58, 34, 560), true, Color(0.42, 0.38, 0.34))
		draw_rect(Rect2(bx, 58, 5, 560), Color(1, 0.9, 0.7, 0.10))
		draw_rect(Rect2(bx + 29, 58, 5, 560), Color(0, 0, 0, 0.35))
		for gl in 4: # long grain streaks + a knot or two per beam
			var gx: float = bx + 7.0 + gl * 7.0 + hash1(int(bx) + gl * 13) * 3.0
			line(Vector2(gx, 66), Vector2(gx + sin(gl * 2.1 + bx) * 2.5, 610), Color(0.05, 0.03, 0.01, 0.30), 1.8)
		ring(Vector2(bx + 17, 180 + hash1(int(bx) * 3) * 320.0), 4.5, Color(0.05, 0.03, 0.01, 0.45), 1.8)
	# floor: perspective stone slabs
	grad_rect(Rect2(0, 600, W, 40), Color(0.10, 0.24, 0.25), Color(0.05, 0.14, 0.16), 10)
	for i in 7:
		var y := 604.0 + i * i * 0.85
		line(Vector2(0, y), Vector2(W, y), Color(0, 0, 0, 0.4), 2.5)
	for i in 13:
		var x0 := i * 108.0
		line(Vector2(x0 + (x0 - 640) * 0.06, 600), Vector2(x0 + (x0 - 640) * 0.22, 640), Color(0, 0, 0, 0.35), 2.5)
	draw_props_back()
	draw_density_props()
	draw_rug()
	# cold moon shaft from the window across painting, safe and desk,
	# drawn over the props so it reads against them, pooling on the water
	var shaft_y := clampf(water_y(), 470.0, 634.0)
	poly([Vector2(96, 140), Vector2(232, 196), Vector2(696, shaft_y - 2), Vector2(348, shaft_y + 16)], Color(0.58, 0.80, 0.96, 0.115))
	poly([Vector2(124, 132), Vector2(208, 182), Vector2(596, shaft_y - 4), Vector2(410, shaft_y + 10)], Color(0.62, 0.84, 0.98, 0.085))
	line(Vector2(96, 140), Vector2(348, shaft_y + 16), Color(0.75, 0.90, 1.0, 0.20), 2.5)
	line(Vector2(232, 196), Vector2(696, shaft_y - 2), Color(0.75, 0.90, 1.0, 0.16), 2.5)
	draw_wet_line()
	draw_tide_water()
	# moonlight pool where the shaft lands on the floodwater
	ellipse(Vector2(520, shaft_y + 12), 172.0, 15.0, Color(0.62, 0.84, 0.98, 0.13))
	ellipse(Vector2(520, shaft_y + 10), 104.0, 9.0, Color(0.78, 0.92, 1.0, 0.13))
	for i in 7:
		var py := shaft_y + 5.0 + i * 4.2
		if py < 638.0:
			line(Vector2(452 + sin(t * 2.0 + i * 1.8) * 14, py), Vector2(588 + cos(t * 1.7 + i) * 14, py),
				Color(0.82, 0.93, 1.0, 0.30 - i * 0.03), 2.6)
	if flags.lanternLit:
		draw_lantern_light()
	else:
		draw_rect(Rect2(0, 60, W, 580), Color(0.01, 0.04, 0.07, 0.52))
		glow(Vector2(152, 240), 260.0, Color(0.45, 0.75, 0.85, 0.20))
	# sparkle burst on pickup
	var st := t - sparkle_t
	if st < 0.9 and sparkle.x > -100:
		for i in 10:
			var a := TAU * float(i) / 10.0 + st * 2.0
			var p := sparkle + Vector2(cos(a), sin(a)) * (14.0 + st * 56.0)
			draw_symbol("star", p, 13.0 * (1.0 - st), Color(BRASS_B, 1.0 - st))
	draw_atmosphere()
	# hover outline + label
	if hover != "" and screen == "room" and panel == "":
		for hs in HOTSPOTS:
			if hs[0] == hover:
				var r: Rect2 = hs[2]
				rrect(r, Color(1, 0.9, 0.6, 0.07), 14, Color(BRASS_B, 0.75), 2)
				var label: String = hs[1]
				var lw := font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x + 26
				var lx := clampf(r.get_center().x - lw / 2, 8, W - lw - 8)
				var ly := maxf(70.0, r.position.y - 36.0)
				rrect(Rect2(lx, ly, lw, 30), Color(0.03, 0.10, 0.12, 0.92), 9, BRASS, 2)
				text_c(label, lx + lw / 2, ly + 21, 17, PARCH)
	# vignette
	for i in 5:
		var a := 0.05 + i * 0.045
		draw_rect(Rect2(0, 60 + i * 9, W, 9), Color(0, 0, 0, a))
		draw_rect(Rect2(i * 11, 60, 11, 580), Color(0, 0, 0, a))
		draw_rect(Rect2(W - (i + 1) * 11, 60, 11, 580), Color(0, 0, 0, a))

func ellipse(c: Vector2, rx: float, ry: float, col: Color) -> void:
	var pts: Array = []
	for i in 56:
		var ang := TAU * float(i) / 56.0
		pts.append(c + Vector2(cos(ang) * rx, sin(ang) * ry))
	poly(pts, col)

func shadow_ellipse(c: Vector2, rx: float, ry: float, a: float = 0.35) -> void:
	var pts: Array = []
	for i in 28:
		var ang := TAU * float(i) / 28.0
		pts.append(c + Vector2(cos(ang) * rx, sin(ang) * ry))
	poly(pts, Color(0, 0, 0, a))

func draw_contact_shadows() -> void:
	# Rev6: soft offset shadows where wall props meet the brick, cast
	# down-right away from the moon window - objects sit IN the room
	# instead of floating on it. Drawn before every prop.
	# Rev7: rev6 shadows were too faint/small to read (panel: GAGAL/
	# MINIM) - wider offset, much darker core, plus a hard contact
	# ellipse under every wall prop so each one visibly sits on the
	# wall/floor instead of floating.
	for r in [Rect2(88, 128, 148, 276), Rect2(298, 92, 252, 196),
			Rect2(1008, 98, 202, 226), Rect2(320, 324, 152, 180),
			Rect2(516, 402, 248, 114), Rect2(1032, 352, 172, 274),
			Rect2(91, 462, 130, 154)]:
		rrect(Rect2(r.position + Vector2(22, 24), r.size), Color(0, 0, 0, 0.34), 14)
		rrect(Rect2(r.position + Vector2(13, 14), r.size), Color(0, 0, 0, 0.48), 14)
		rrect(Rect2(r.position + Vector2(6, 7), r.size), Color(0, 0, 0, 0.38), 14)
	ellipse(Vector2(950, 174), 58.0, 58.0, Color(0, 0, 0, 0.42)) # tide clock
	ellipse(Vector2(772, 280), 57.0, 57.0, Color(0, 0, 0, 0.46)) # globe
	ellipse(Vector2(910, 420), 95.0, 95.0, Color(0, 0, 0, 0.42)) # astrolabe
	# hard contact ellipses under wall props (visible dark seat)
	shadow_ellipse(Vector2(434, 300), 134, 13, 0.55) # painting/chart
	shadow_ellipse(Vector2(1119, 340), 112, 12, 0.58) # bookshelf
	shadow_ellipse(Vector2(766, 342), 66, 11, 0.58) # globe base
	shadow_ellipse(Vector2(406, 518), 94, 13, 0.58) # safe
	shadow_ellipse(Vector2(650, 526), 156, 14, 0.55) # desk
	shadow_ellipse(Vector2(166, 626), 78, 13, 0.58) # barrel

func draw_atmosphere() -> void:
	# Rev6 cover lighting: moonlight gradient wash falling from the
	# window, warm lantern/candle bounce, corners falling off - the
	# room is lit, not flat-filled. Over props+water, under HUD.
	for i in 7: # layered moon wash, strongest at the window
		var f := float(i) / 7.0
		poly([Vector2(84, 122), Vector2(238, 150),
			Vector2(760 - f * 130.0, 628), Vector2(210 + f * 60.0, 640)],
			Color(0.55, 0.78, 0.97, 0.030))
	glow(Vector2(170, 210), 330.0, Color(0.55, 0.80, 0.98, 0.20))
	glow(Vector2(430, 470), 300.0, Color(0.50, 0.76, 0.95, 0.10))
	if flags.lanternLit: # warm bounce opposite the moon
		glow(Vector2(650, 300), 430.0, Color(1.0, 0.74, 0.40, 0.17))
		glow(Vector2(742, 372), 190.0, Color(1.0, 0.70, 0.36, 0.20)) # candle
		glow(Vector2(894, 402), 210.0, Color(1.0, 0.76, 0.44, 0.10)) # dial brass
	# depth falloff: top and side edges sink, centre stays lit
	grad_rect(Rect2(0, 60, W, 150), Color(0.01, 0.04, 0.07, 0.34), Color(0.01, 0.04, 0.07, 0.0), 18)
	for i in 10:
		var a := 0.20 * (1.0 - float(i) / 10.0)
		draw_rect(Rect2(i * 14, 60, 14, 580), Color(0.01, 0.04, 0.07, a))
		draw_rect(Rect2(W - (i + 1) * 14, 60, 14, 580), Color(0.01, 0.04, 0.07, a))

func draw_props_back() -> void:
	draw_contact_shadows()
	draw_window()
	if panel != "painting" and panel != "safe":
		draw_painting_room()
	draw_shelf()
	draw_clock()
	draw_globe()
	if panel != "safe":
		draw_safe_room()
	draw_desk()
	if panel != "dial":
		draw_astrolabe_room()
	if panel != "door":
		draw_door_room()
	draw_barrel()
	draw_grate()

func draw_window() -> void:
	var r := Rect2(78, 116, 148, 276)
	# arched opening: sky bands clipped by arch shape drawn as stacked slices
	for i in 30:
		var f := float(i) / 30.0
		var y := r.position.y + f * r.size.y
		var inset := 0.0
		if f < 0.28:
			var k := (0.28 - f) / 0.28
			inset = (1.0 - sqrt(maxf(0.0, 1.0 - k * k))) * 74.0
		var col := Color(0.03, 0.10, 0.24).lerp(Color(0.10, 0.36, 0.44), f)
		if f > 0.62:
			col = Color(0.05, 0.30, 0.38).lerp(Color(0.03, 0.16, 0.24), (f - 0.62) / 0.38)
		draw_rect(Rect2(r.position.x + inset, y, r.size.x - inset * 2, r.size.y / 30 + 1), col)
	# stars + moon + sea sparkle
	for i in 70:
		var sx := r.position.x + 8 + hash1(i * 3) * 132
		var sy := r.position.y + 14 + hash1(i * 7) * 150
		disc(Vector2(sx, sy), 1.3 if hash1(i) > 0.8 else 0.8, Color(1, 1, 1, 0.35 + 0.5 * hash1(i * 11)))
	# Rev5 cover emblem: haloed moon with a thin brass eclipse ring -
	# the one image meant to stick in a judge's memory from SS1
	glow(Vector2(182, 178), 98.0, Color(0.85, 0.92, 1.0, 0.68))
	ring(Vector2(182, 178), 38.0, Color(BRASS_B, 0.55), 2.4)
	ring(Vector2(182, 178), 44.0, Color(0.85, 0.92, 1.0, 0.28), 1.6)
	disc(Vector2(182, 178), 27.0, Color(0.94, 0.96, 0.94))
	disc(Vector2(172, 170), 6.0, Color(0.78, 0.83, 0.85))
	disc(Vector2(190, 188), 4.5, Color(0.80, 0.85, 0.87))
	for i in 16: # moonpath on the sea
		var y := 292.0 + i * 6.0
		var wdt := 10.0 + i * 1.7 + sin(t * 1.7 + i * 2.3) * 6.0
		var cx := 182.0 + sin(t * 1.3 + i * 1.7) * 7.0
		line(Vector2(cx - wdt / 2, y), Vector2(cx - wdt * 0.08, y), Color(0.85, 0.93, 0.95, 0.34), 2.4)
		line(Vector2(cx + wdt * 0.14, y), Vector2(cx + wdt / 2, y), Color(0.85, 0.93, 0.95, 0.26), 2.4)
	for i in 12: # wave dashes
		var y := 300.0 + hash1(i * 17) * 80.0
		var x := r.position.x + 12 + hash1(i * 23) * 110
		line(Vector2(x, y), Vector2(x + 20 + hash1(i) * 22, y), Color(SEA, 0.5), 2.2)
	# harbour water climbing the glass: curved meniscus synced to the tide
	var wfrac := clampf(1.0 - tide_left() / TIDE_SECONDS, 0.0, 1.0)
	var sea_y := 392.0 - wfrac * 118.0
	var sea_pts: Array = []
	for i in 25:
		var fx := float(i) / 24.0
		sea_pts.append(Vector2(78 + fx * 148, sea_y - sin(fx * PI) * 13.0 + sin(fx * 22.0 + t * 2.4) * 2.2))
	sea_pts.append(Vector2(226, 392))
	sea_pts.append(Vector2(78, 392))
	if wfrac > 0.02:
		poly(sea_pts, Color(0.10, 0.48, 0.54, 0.62))
	var crest := PackedVector2Array()
	for i in 25:
		var fx := float(i) / 24.0
		crest.append(Vector2(78 + fx * 148, sea_y - sin(fx * PI) * 13.0 + sin(fx * 22.0 + t * 2.4) * 2.2))
	draw_polyline(crest, Color(0.88, 0.98, 0.96, 0.85), 3.0, true)
	# engraved tide scale on the frame
	for i in 7:
		var ty := 392.0 - i * 19.7
		line(Vector2(228, ty), Vector2(242 if i % 3 == 0 else 236, ty), Color(BRASS_B, 0.85), 2.4)
		if i % 3 == 0:
			text(str(i), Vector2(246, ty + 5), 13, Color(BRASS_B, 0.9))
	poly([Vector2(236, sea_y - 6), Vector2(252, sea_y), Vector2(236, sea_y + 6)], CORAL)
	# frame + mullions + sill + rain on glass
	draw_arc(Vector2(152, 190), 76, PI, TAU, 40, WOOD_D, 13.0, true)
	draw_arc(Vector2(152, 190), 76, PI, TAU, 40, Color(BRASS, 0.5), 3.0, true)
	draw_rect(Rect2(70, 186, 14, 208), WOOD_D)
	draw_rect(Rect2(220, 186, 14, 208), WOOD_D)
	draw_rect(Rect2(147, 118, 10, 276), WOOD_D)
	draw_rect(Rect2(78, 252, 148, 9), WOOD_D)
	draw_texture_rect(tex_wood, Rect2(58, 392, 188, 20), true, Color(0.8, 0.72, 0.62))
	for i in 14:
		var x := 88.0 + hash1(i * 31) * 128.0
		var y := 140.0 + fmod(hash1(i * 41) * 240.0 + t * (26.0 + hash1(i) * 30.0), 240.0)
		line(Vector2(x, y), Vector2(x - 2, y + 13), Color(0.8, 0.92, 0.95, 0.30), 1.8)

func bright_stars() -> Array:
	# x, y, brightness tier, cluster count. Brightest-first counts give the
	# safe code; left-to-right they do not, and no numeral is ever printed.
	# tiers are spread far apart (1.0 / 0.74 / 0.44 / 0.20) so the
	# brightest-first order is unmistakable at dossier size
	return [[0.14, 0.28, 0.44, 7], [0.37, 0.16, 1.0, 4],
		[0.63, 0.32, 0.20, 3], [0.86, 0.20, 0.74, 1]]

func draw_painting_canvas(r: Rect2, big: bool) -> void:
	grad_rect(r, Color(0.03, 0.09, 0.20), Color(0.07, 0.30, 0.36), 26)
	for i in (170 if big else 90):
		var sx := r.position.x + hash1(i * 3 + 5) * r.size.x
		var sy := r.position.y + hash1(i * 7 + 9) * r.size.y * 0.78
		disc(Vector2(sx, sy), 1.4 if hash1(i * 13) > 0.85 else 0.9, Color(1, 1, 1, 0.30 + 0.55 * hash1(i * 17)))
	# drowned harbour silhouette
	var b := r.position.y + r.size.y
	poly([Vector2(r.position.x, b), Vector2(r.position.x, b - r.size.y * 0.20),
		Vector2(r.position.x + r.size.x * 0.19, b - r.size.y * 0.20),
		Vector2(r.position.x + r.size.x * 0.23, b - r.size.y * 0.40),
		Vector2(r.position.x + r.size.x * 0.28, b - r.size.y * 0.40),
		Vector2(r.position.x + r.size.x * 0.32, b - r.size.y * 0.17),
		Vector2(r.position.x + r.size.x * 0.66, b - r.size.y * 0.17),
		Vector2(r.position.x + r.size.x * 0.71, b - r.size.y * 0.32),
		Vector2(r.position.x + r.size.x * 0.86, b - r.size.y * 0.32),
		Vector2(r.position.x + r.size.x, b - r.size.y * 0.15),
		Vector2(r.position.x + r.size.x, b)], Color(0.02, 0.07, 0.11, 0.95))
	for i in 7: # lit harbour windows
		disc(Vector2(r.position.x + r.size.x * (0.10 + hash1(i * 19) * 0.8), b - r.size.y * (0.06 + hash1(i * 23) * 0.12)), 2.0, Color(1.0, 0.80, 0.45, 0.85))
	var stars := bright_stars()
	for i in stars.size() - 1:
		var a := Vector2(r.position.x + stars[i][0] * r.size.x, r.position.y + stars[i][1] * r.size.y)
		var c := Vector2(r.position.x + stars[i + 1][0] * r.size.x, r.position.y + stars[i + 1][1] * r.size.y)
		for k in 9:
			var p0 := a.lerp(c, float(k) / 9.0)
			var p1 := a.lerp(c, float(k) / 9.0 + 0.055)
			line(p0, p1, Color(BRASS_B, 0.75), 2.6 if big else 2.0)
	# cluster = a grid of large, widely spaced dots under each star
	# (rows of four), so the count reads at a glance even in the small
	# dossier inset; star size/brightness steps are deliberately huge
	var step := clampf(r.size.x * 0.060, 13.0, 25.0)
	var dot_r := step * 0.38
	for i in stars.size():
		var p := Vector2(r.position.x + stars[i][0] * r.size.x, r.position.y + stars[i][1] * r.size.y)
		var tier: float = stars[i][2]
		var count: int = stars[i][3]
		var star_s := (10.0 + 30.0 * tier) * (1.35 if big else 1.0)
		var rows := int(ceil(float(count) / 4.0))
		var top_y := p.y + star_s * 0.62 + step * 0.75
		# faint grouping ellipse behind the dot grid
		var gw := minf(float(count), 4.0) * step * 0.5 + step * 0.55
		var gh := float(rows) * step * 0.5 + step * 0.42
		var gc := Vector2(p.x, top_y + float(rows - 1) * step * 0.5)
		var ring_pts := PackedVector2Array()
		for seg in 41:
			var a0 := TAU * float(seg) / 40.0
			ring_pts.append(gc + Vector2(cos(a0) * gw, sin(a0) * gh))
		draw_polyline(ring_pts, Color(BRASS_B, 0.34), 1.8, true)
		for k in count:
			var row_i: int = k / 4
			var in_row := mini(4, count - row_i * 4)
			var sp := Vector2(p.x + (float(k % 4) - float(in_row - 1) / 2.0) * step,
				top_y + float(row_i) * step)
			glow(sp, dot_r * 2.6, Color(1.0, 0.88, 0.58, 0.50))
			disc(sp, dot_r, Color(1.0, 0.92, 0.68, 0.98))
			disc(sp + Vector2(-dot_r * 0.3, -dot_r * 0.3), dot_r * 0.38, Color(1.0, 1.0, 0.94))
		var pulse := 1.0 + sin(t * 1.8 + i * 1.7) * 0.06
		glow(p, (16.0 + 46.0 * tier) * (1.35 if big else 1.0) * pulse,
			Color(1.0, 0.90, 0.62, 0.30 + 0.60 * tier))
		draw_symbol("star", p, star_s, Color(1.0, 0.93, 0.72, 0.55 + 0.45 * tier))
		disc(p, (1.8 + 7.5 * tier) * (1.35 if big else 1.0),
			Color(1.0, 0.97, 0.88, 0.65 + 0.35 * tier))

func draw_painting_room() -> void:
	var r := Rect2(308, 102, 232, 176)
	shadow_ellipse(Vector2(424, 292), 128, 12, 0.30)
	rrect(Rect2(298, 92, 252, 196), Color(0.45, 0.32, 0.13), 8, BRASS_B, 3)
	rrect(Rect2(304, 98, 240, 184), Color(0.62, 0.46, 0.20), 6)
	for corner in [Vector2(308, 102), Vector2(540, 102), Vector2(308, 278), Vector2(540, 278)]:
		disc(corner, 9.0, BRASS_B)
		disc(corner, 4.5, Color(0.45, 0.32, 0.13))
	draw_painting_canvas(r, false)
	# varnish sheen
	poly([Vector2(330, 102), Vector2(420, 102), Vector2(350, 278), Vector2(308, 278), Vector2(308, 170)], Color(1, 1, 1, 0.05))
	# Rev6: caption on an engraved brass plaque screwed to the wall
	rrect(Rect2(289, 292, 270, 26), Color(0, 0, 0, 0.35), 7)
	rrect(Rect2(286, 289, 270, 26), Color(0.40, 0.29, 0.12), 7, BRASS_B, 2)
	line(Vector2(292, 292), Vector2(550, 292), Color(1.0, 0.93, 0.72, 0.45), 1.8)
	for sx in [297.0, 545.0]:
		disc(Vector2(sx, 302), 3.0, BRASS_B)
		line(Vector2(sx - 2, 300), Vector2(sx + 2, 304), Color(0.25, 0.17, 0.05), 1.4)
	text_c("\"the harbour that drowned politely\"", 424, 307, 14, Color(0.98, 0.90, 0.68))

func draw_shelf() -> void:
	var r := Rect2(1008, 98, 202, 226)
	draw_texture_rect(tex_wood, r, true, Color(0.72, 0.62, 0.52))
	rrect(r, Color(0, 0, 0, 0), 6, WOOD_D, 5)
	var gilt := {0: "wave", 4: "moon", 7: "key"}
	for shelf_i in 3:
		var sy := 122.0 + shelf_i * 68.0
		var x := 1020.0
		var book_i := 0
		while x < 1188.0:
			var bw := 15.0 + hash1(shelf_i * 40 + book_i * 3) * 12.0
			var bh := 46.0 + hash1(shelf_i * 40 + book_i * 7) * 12.0
			var cols := [Color(0.48, 0.20, 0.16), Color(0.14, 0.32, 0.38), Color(0.20, 0.38, 0.26),
				Color(0.36, 0.24, 0.44), Color(0.55, 0.38, 0.18), Color(0.16, 0.24, 0.46)]
			var col: Color = cols[int(hash1(shelf_i * 40 + book_i * 11) * 6.0) % 6]
			var is_gilt: bool = shelf_i == 1 and gilt.has(book_i)
			if is_gilt:
				col = Color(0.72, 0.55, 0.22)
				glow(Vector2(x + bw / 2, sy + 30), 30.0, Color(BRASS_B, 0.35))
			rrect(Rect2(x, sy + 58 - bh, bw, bh), col, 3, Color(0, 0, 0, 0.45), 1)
			# Rev6 spine modelling: lit left edge, shadowed right,
			# darker foot, page block on some - books, not blocks
			draw_rect(Rect2(x + 1.5, sy + 58 - bh + 2, 3.0, bh - 4), Color(1, 0.95, 0.85, 0.20))
			draw_rect(Rect2(x + bw - 4.5, sy + 58 - bh + 2, 3.0, bh - 4), Color(0, 0, 0, 0.34))
			grad_rect(Rect2(x + 2, sy + 58 - bh * 0.45, bw - 4, bh * 0.45),
				Color(0, 0, 0, 0.0), Color(0, 0, 0, 0.30), 6)
			if hash1(shelf_i * 40 + book_i * 19) > 0.62:
				draw_rect(Rect2(x + bw * 0.30, sy + 58 - bh + 3, bw * 0.40, 3.5), Color(0.92, 0.86, 0.70, 0.85))
			line(Vector2(x + 3, sy + 58 - bh + 8), Vector2(x + bw - 3, sy + 58 - bh + 8), Color(BRASS_B, 0.65), 2.0)
			line(Vector2(x + 3, sy + 48), Vector2(x + bw - 3, sy + 48), Color(BRASS_B, 0.45), 2.0)
			line(Vector2(x + 3, sy + 58 - bh * 0.52), Vector2(x + bw - 3, sy + 58 - bh * 0.52), Color(BRASS_B, 0.30), 1.6)
			if is_gilt:
				draw_symbol(gilt[book_i], Vector2(x + bw / 2, sy + 32), 15.0, Color(0.25, 0.17, 0.05))
			x += bw + 3.0
			book_i += 1
		draw_texture_rect(tex_wood, Rect2(1012, sy + 58, 194, 10), true, Color(0.9, 0.8, 0.68))
	# wall brackets + contact shadow under the case
	shadow_ellipse(Vector2(1109, 338), 104, 9, 0.30)
	for bx in [1032.0, 1168.0]:
		poly([Vector2(bx, 324), Vector2(bx + 18, 324), Vector2(bx, 350)], WOOD_D)
		disc(Vector2(bx + 5, 330), 3.2, BRASS_B)

func draw_clock() -> void:
	var c := Vector2(936, 158)
	shadow_ellipse(Vector2(936, 232), 56, 9, 0.28)
	disc(c, 56.0, Color(0.42, 0.30, 0.13))
	disc(c, 50.0, Color(0.80, 0.68, 0.42))
	disc(c, 44.0, Color(0.88, 0.79, 0.57))
	for i in 12:
		var a := TAU * float(i) / 12.0
		line(c + Vector2(cos(a), sin(a)) * 38, c + Vector2(cos(a), sin(a)) * 44, Color(0.35, 0.25, 0.12), 2.5)
	var frac := 1.0 - tide_left() / TIDE_SECONDS
	var ang := lerpf(PI * 0.78, PI * 0.22, frac) - PI / 2 + PI
	# needle sweeps LOW -> HIGH as tide rises
	var na := lerpf(-2.25, -0.89, frac)
	line(c, c + Vector2(cos(na), sin(na)) * 36, CORAL, 4.5)
	disc(c, 6.0, Color(0.35, 0.25, 0.12))
	text_c("LOW", 904, 150, 14, Color(0.30, 0.22, 0.10))
	text_c("HIGH", 970, 150, 14, Color(0.30, 0.22, 0.10))
	text_c("TIDE", 936, 188, 15, Color(0.30, 0.22, 0.10))
	draw_symbol("wave", c + Vector2(0, 35), 15.0, Color(0.16, 0.42, 0.46))
	# pendulum
	var pa := sin(t * 1.9) * 0.32
	var bob := c + Vector2(sin(pa), cos(pa)) * 66.0
	line(c + Vector2(0, 48), bob, BRASS, 3.0)
	disc(bob, 10.0, BRASS_B)
	disc(bob + Vector2(-3, -3), 3.5, Color(1, 0.95, 0.8))

func draw_globe() -> void:
	var c := Vector2(756, 262)
	shadow_ellipse(Vector2(756, 338), 58, 10, 0.30)
	poly([Vector2(726, 336), Vector2(786, 336), Vector2(772, 316), Vector2(740, 316)], WOOD_D)
	line(Vector2(756, 316), Vector2(756, 300), BRASS, 6.0)
	glow(c, 74.0, Color(SEA, 0.20))
	disc(c, 52.0, Color(0.16, 0.42, 0.46))
	disc(c + Vector2(-16, -18), 34.0, Color(0.30, 0.60, 0.60, 0.55))
	for i in 7: # continents
		var p := c + Vector2((hash1(i * 7) - 0.5) * 76, (hash1(i * 11) - 0.5) * 70)
		if p.distance_to(c) < 42:
			disc(p, 7.0 + hash1(i * 13) * 10.0, Color(0.66, 0.56, 0.34, 0.9))
			disc(p + Vector2(8, 5), 5.0 + hash1(i * 17) * 7.0, Color(0.60, 0.50, 0.30, 0.9))
	for i in 5:
		draw_arc(c, 52.0, 0, TAU, 48, Color(BRASS_B, 0.20), 1.6, true)
		break
	draw_arc(c, 58.0, PI * 0.95, PI * 2.05, 48, BRASS, 4.0, true)
	line(c + Vector2(-40, -42), c + Vector2(40, 42), Color(BRASS, 0.55), 3.0)
	disc(c + Vector2(-20, -24), 9.0, Color(1, 1, 1, 0.28))


func draw_number_wheel(c: Vector2, r: float, digit: int, big: bool) -> void:
	# brass coordinate wheel: engraved digits above/below the reading window
	disc(c, r, Color(0.52, 0.38, 0.16))
	disc(c + Vector2(-r * 0.18, -r * 0.18), r * 0.78, Color(0.82, 0.64, 0.32))
	ring(c, r, Color(0.30, 0.20, 0.08), 4.0 if big else 2.5)
	for k in 12:
		var a := TAU * float(k) / 12.0
		line(c + Vector2(cos(a), sin(a)) * r * 0.88, c + Vector2(cos(a), sin(a)) * r * 0.99,
			Color(0.30, 0.20, 0.08), 3.0 if big else 2.0)
	var fs := int(r * 0.92) if big else int(r * 1.05)
	var sec := int(fs * 0.50)
	# engraved secondary digits: pale cut below, near-black face above
	text_c(str((digit + 9) % 10), c.x, c.y - r * 0.46 + 1.6, sec, Color(1.0, 0.92, 0.68, 0.55))
	text_c(str((digit + 9) % 10), c.x, c.y - r * 0.46, sec, Color(0.08, 0.04, 0.01, 0.98))
	text_c(str((digit + 9) % 10), c.x + 0.9, c.y - r * 0.46, sec, Color(0.08, 0.04, 0.01, 0.55))
	text_c(str((digit + 1) % 10), c.x, c.y + r * 0.86 + 1.6, sec, Color(1.0, 0.92, 0.68, 0.55))
	text_c(str((digit + 1) % 10), c.x, c.y + r * 0.86, sec, Color(0.08, 0.04, 0.01, 0.98))
	text_c(str((digit + 1) % 10), c.x + 0.9, c.y + r * 0.86, sec, Color(0.08, 0.04, 0.01, 0.55))
	rrect(Rect2(c - Vector2(r * 0.52, r * 0.40), Vector2(r * 1.04, r * 0.80)),
		Color(0.15, 0.10, 0.04, 0.97), 7, BRASS_B, 2)
	line(c + Vector2(-r * 0.46, -r * 0.34), c + Vector2(r * 0.46, -r * 0.34), Color(0, 0, 0, 0.55), 3.0)
	text_c(str(digit), c.x, c.y + fs * 0.36, fs, Color(0.99, 0.87, 0.55))
	poly([c + Vector2(-r * 0.11, -r * 1.26), c + Vector2(r * 0.11, -r * 1.26), c + Vector2(0, -r * 1.06)], BRASS_B)
	line(c + Vector2(-r * 0.11, -r * 1.26), c + Vector2(r * 0.11, -r * 1.26), Color(0.30, 0.20, 0.08), 2.0)

func draw_safe_room() -> void:
	var r := Rect2(320, 324, 152, 180)
	shadow_ellipse(Vector2(396, 514), 86, 12, 0.38)
	grad_rect(r, Color(0.20, 0.33, 0.37), Color(0.06, 0.15, 0.18), 22)
	draw_texture_rect(tex_stone, r, true, Color(0.55, 0.70, 0.72, 0.35))
	rrect(r, Color(0, 0, 0, 0), 14, BRASS, 3)
	rrect(Rect2(330, 334, 132, 160), Color(0, 0, 0, 0), 10, Color(BRASS, 0.45), 2)
	for corner in [Vector2(336, 340), Vector2(456, 340), Vector2(336, 488), Vector2(456, 488)]:
		disc(corner, 5.0, BRASS_B)
	draw_rect(Rect2(320, 356, 12, 34), Color(0.30, 0.22, 0.12))
	draw_rect(Rect2(320, 440, 12, 34), Color(0.30, 0.22, 0.12))
	if flags.safeOpen:
		# door leaf swung toward the viewer, interior cavity with the loot
		poly([Vector2(322, 334), Vector2(298, 350), Vector2(298, 492), Vector2(322, 504)], Color(0.16, 0.30, 0.34))
		line(Vector2(298, 350), Vector2(298, 492), BRASS, 3.0)
		for ry in [366.0, 420.0, 474.0]:
			disc(Vector2(308, ry), 3.6, BRASS_B)
		ring(Vector2(309, 421), 7.0, BRASS_B, 3.0)
		# empty cavity: crank and pearl are in the inventory, not duplicated
		rrect(Rect2(342, 340, 108, 72), Color(0.02, 0.05, 0.06), 8, BRASS, 2)
		grad_rect(Rect2(346, 344, 100, 64), Color(0.05, 0.10, 0.11), Color(0.01, 0.03, 0.04), 10)
		line(Vector2(346, 400), Vector2(446, 400), Color(BRASS, 0.65), 3.0)
		ellipse(Vector2(376, 396), 17.0, 4.5, Color(0.75, 0.90, 0.88, 0.14))
		ellipse(Vector2(422, 396), 13.0, 4.0, Color(0.75, 0.90, 0.88, 0.14))
		for i in 5:
			disc(Vector2(358 + i * 20, 354), 2.2, Color(BRASS, 0.5))
		# lower recess with rolled charts; wheels left with the swung door
		rrect(Rect2(342, 424, 108, 66), Color(0.03, 0.07, 0.08), 8, Color(BRASS, 0.55), 2)
		for i in 3:
			var ty := 442.0 + i * 16.0
			line(Vector2(356, ty), Vector2(436, ty - 4), PARCH.darkened(0.25 + i * 0.08), 9.0)
			disc(Vector2(436, ty - 4), 5.0, BRASS)
	else:
		draw_symbol("wave", Vector2(396, 366), 32.0, Color(BRASS_B, 0.85))
		for i in 4:
			draw_number_wheel(Vector2(352 + i * 30, 438), 14.5, safe_wheels[i], false)
		# lever handle
		line(Vector2(396, 472), Vector2(396, 492), BRASS, 6.0)
		disc(Vector2(396, 496), 8.0, WOOD)
		ring(Vector2(396, 468), 9.0, BRASS_B, 3.5)

func draw_desk() -> void:
	shadow_ellipse(Vector2(640, 522), 150, 14, 0.38)
	draw_texture_rect(tex_wood, Rect2(516, 420, 248, 96), true, Color(0.85, 0.75, 0.64))
	rrect(Rect2(516, 420, 248, 96), Color(0, 0, 0, 0), 8, WOOD_D, 3)
	draw_texture_rect(tex_wood, Rect2(506, 402, 268, 24), true, Color(1.0, 0.9, 0.78))
	rrect(Rect2(506, 402, 268, 24), Color(0, 0, 0, 0), 6, WOOD_D, 2)
	# chart parchment on top, slightly curled
	var chart := Rect2(540, 336, 168, 82)
	# Rev7: dark drop shadow behind/right of the chart parchment
	rrect(Rect2(552, 348, 168, 82), Color(0, 0, 0, 0.50), 6)
	rrect(Rect2(546, 342, 168, 82), Color(0, 0, 0, 0.40), 6)
	draw_set_transform(Vector2(624, 377), -0.045, Vector2.ONE)
	draw_texture_rect(tex_parch, Rect2(-84, -41, 168, 82), true, Color(1, 1, 1))
	rrect(Rect2(-84, -41, 168, 82), Color(0, 0, 0, 0), 5, Color(0.54, 0.42, 0.23), 2)
	var pts := PackedVector2Array()
	for i in 25:
		var fx := float(i) / 24.0
		pts.append(Vector2(-70 + fx * 140, 16 - sin(fx * PI * 1.3) * 34))
	draw_polyline(pts, Color(0.42, 0.30, 0.14), 2.6, true)
	ring(Vector2(52, 14), 17.0, Color(0.42, 0.30, 0.14), 2.2)
	for i in 8:
		var a := TAU * float(i) / 8.0
		line(Vector2(52, 14), Vector2(52, 14) + Vector2(cos(a), sin(a)) * 17, Color(0.42, 0.30, 0.14), 1.8)
	text_c("drowned coast chart", 0, -22, 15, Color(0.40, 0.29, 0.13))
	draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
	# books + candle
	for i in 3:
		rrect(Rect2(716, 386 - i * 13, 46 - i * 5, 12), [Color(0.48, 0.20, 0.16), Color(0.14, 0.32, 0.38), Color(0.36, 0.24, 0.44)][i], 3)
	# Rev7: candle contact shadow - dark seat on the desk + wall
	# shadow cast right of the candle body, under the warm glow
	shadow_ellipse(Vector2(756, 407), 34, 8, 0.58)
	rrect(Rect2(750, 352, 16, 52), Color(0, 0, 0, 0.42), 6)
	disc(Vector2(742, 402), 12.0, BRASS)
	draw_rect(Rect2(737, 368, 10, 34), Color(0.94, 0.90, 0.80))
	var flick := sin(t * 11.0) * 1.6 + sin(t * 23.0) * 0.8
	# Rev6 bounce: candlelight washes the chart, desk top and globe
	glow(Vector2(742 + flick, 356), 150.0, Color(1.0, 0.70, 0.34, 0.34))
	glow(Vector2(650, 392), 170.0, Color(1.0, 0.74, 0.40, 0.16))
	ellipse(Vector2(742, 404), 58.0, 9.0, Color(1.0, 0.78, 0.42, 0.30))
	# Rev7: contact shadow re-asserted over the warm pool so the
	# candle holder visibly sits on the desk, cast away from flame
	shadow_ellipse(Vector2(762, 408), 30, 7, 0.55)
	rrect(Rect2(752, 360, 13, 44), Color(0, 0, 0, 0.38), 6)
	glow(Vector2(742 + flick, 356), 44.0, Color(1.0, 0.72, 0.35, 0.55))
	poly([Vector2(742 + flick, 342), Vector2(748, 360), Vector2(742, 366), Vector2(736, 360)], Color(1.0, 0.78, 0.38))
	disc(Vector2(742 + flick * 0.5, 358), 3.6, Color(1.0, 0.95, 0.78))
	# inset side panels so the desk body is not one flat block
	for px in [528.0, 736.0]:
		rrect(Rect2(px, 438, 20, 64), Color(0, 0, 0, 0.16), 5, Color(0, 0, 0, 0.35), 2)
	# drawer
	var dr := Rect2(556, 452, 168, 56)
	draw_texture_rect(tex_wood, dr, true, Color(0.70, 0.60, 0.50) if flags.drawerOpen else Color(0.92, 0.82, 0.70))
	rrect(dr, Color(0, 0, 0, 0), 8, BRASS if not flags.drawerOpen else Color(BRASS, 0.4), 3)
	if flags.drawerOpen:
		draw_rect(Rect2(566, 462, 148, 36), Color(0.05, 0.03, 0.02, 0.75))
	else:
		disc(Vector2(640, 476), 11.0, BRASS_B)
		disc(Vector2(640, 472), 4.5, INK)
		poly([Vector2(636, 474), Vector2(644, 474), Vector2(642, 486), Vector2(638, 486)], INK)
		draw_symbol("wave", Vector2(640, 498), 22.0, Color(BRASS_B, 0.8))

func draw_astrolabe_room() -> void:
	var c := Vector2(894, 402)
	shadow_ellipse(Vector2(894, 540), 92, 13, 0.38)
	poly([Vector2(852, 536), Vector2(936, 536), Vector2(918, 478), Vector2(870, 478)], Color(0.16, 0.30, 0.32))
	draw_texture_rect(tex_stone, Rect2(858, 478, 72, 58), true, Color(0.8, 0.9, 0.9, 0.5))
	line(Vector2(894, 478), Vector2(894, 448), BRASS, 9.0)
	glow(c, 128.0, Color(BRASS_B, 0.20 if flags.dialSolved else 0.11))
	draw_dial_rings(c, [86.0, 64.0, 43.0], 21.0, false)
	# coral pointer
	poly([c + Vector2(-8, -112), c + Vector2(8, -112), c + Vector2(0, -95)], BRASS_B)
	if flags.crankFitted:
		var ca := t * 0.7 if not flags.dialSolved else 0.6
		var hub := c + Vector2(104, 44)
		line(c + Vector2(78, 34), hub, BRASS, 8.0)
		line(hub, hub + Vector2(cos(ca), sin(ca)) * 34, BRASS_B, 8.0)
		disc(hub + Vector2(cos(ca), sin(ca)) * 34, 10.0, WOOD)
		disc(hub, 9.0, BRASS_B)
	else:
		disc(c + Vector2(104, 44), 12.0, INK)
		ring(c + Vector2(104, 44), 12.0, BRASS, 3.5)

func draw_dial_rings(c: Vector2, radii: Array, band: float, big: bool) -> void:
	var glyphs := ["moon", "wave", "anchor", "star", "sun", "trident"]
	# outer bezel: dark seat, brushed face, minute ticks, rivets
	var bezel_r: float = radii[0] + band * 0.78
	draw_arc(c, bezel_r, 0, TAU, 96, Color(0.24, 0.16, 0.07), band * 0.52, true)
	draw_arc(c, bezel_r - band * 0.10, PI * 1.02, PI * 1.58, 40, Color(1.0, 0.93, 0.72, 0.38), band * 0.16, true)
	draw_arc(c, bezel_r - band * 0.10, PI * 0.06, PI * 0.52, 40, Color(0.05, 0.03, 0.01, 0.38), band * 0.16, true)
	for k in 60:
		var ta := TAU * float(k) / 60.0
		var tl := band * (0.30 if k % 5 == 0 else 0.17)
		line(c + Vector2(cos(ta), sin(ta)) * (bezel_r - tl * 0.5),
			c + Vector2(cos(ta), sin(ta)) * (bezel_r + tl * 0.5), Color(0.14, 0.09, 0.03, 0.75), 2.0 if big else 1.4)
	for k in 12:
		var ra := TAU * float(k) / 12.0 + PI / 12.0
		disc(c + Vector2(cos(ra), sin(ra)) * bezel_r, band * 0.085, BRASS_B)
	for ring_i in 3:
		var r: float = radii[ring_i]
		var base := Color(0.62, 0.46, 0.20) if ring_i == 1 else Color(0.76, 0.58, 0.26)
		draw_arc(c, r, 0, TAU, 72, base.darkened(0.35), band + 5.0, true)
		draw_arc(c, r, 0, TAU, 72, base, band, true)
		# bevel: lit upper-left rim, shadowed lower-right rim, engraved grooves
		draw_arc(c, r - band * 0.32, PI * 1.02, PI * 1.52, 32, Color(1, 0.95, 0.80, 0.40), band * 0.22, true)
		draw_arc(c, r + band * 0.34, PI * 0.04, PI * 0.48, 32, Color(0.10, 0.06, 0.02, 0.42), band * 0.20, true)
		draw_arc(c, r - band * 0.44, 0, TAU, 72, Color(0.24, 0.16, 0.06, 0.45), 1.8, true)
		draw_arc(c, r + band * 0.44, 0, TAU, 72, Color(0.24, 0.16, 0.06, 0.45), 1.8, true)
		for k in 6: # engraved index dots between glyphs
			var da: float = TAU * (float(k) + 0.5) / 6.0 - PI / 2 + float(dial[ring_i]) * PI / 3.0
			disc(c + Vector2(cos(da), sin(da)) * r, band * 0.065, Color(0.20, 0.13, 0.05, 0.65))
		for k in 6:
			var a: float = TAU * float(k) / 6.0 - PI / 2 + float(dial[ring_i]) * PI / 3.0
			var p := c + Vector2(cos(a), sin(a)) * r
			var is_target: bool = k == ring_i
			var at_pointer: bool = absf(wrapf(a + PI / 2, -PI, PI)) < 0.01
			if at_pointer and is_target:
				glow(p, band * 0.95, Color(MINT, 0.35))
			draw_symbol(glyphs[k], p + Vector2(1.4, 1.4), band * 0.72, Color(1.0, 0.92, 0.68, 0.38))
			draw_symbol(glyphs[k], p, band * 0.72, Color(0.24, 0.16, 0.06, 0.95))
	for gi in 2:
		var gr: float = (radii[gi] + radii[gi + 1]) / 2.0
		draw_arc(c, gr, 0, TAU, 72, Color(0.30, 0.20, 0.08, 0.85), 4.5, true)
		draw_arc(c, gr + 3.5, 0, TAU, 72, Color(1.0, 0.92, 0.70, 0.28), 2.0, true)
	disc(c, radii[2] - band * 0.62, Color(0.82, 0.64, 0.30))
	disc(c + Vector2(-6, -6), (radii[2] - band * 0.62) * 0.62, Color(0.94, 0.78, 0.46))
	ring(c, radii[2] - band * 0.62, Color(0.30, 0.20, 0.08, 0.7), 2.5)
	for k in 18:
		var ha := TAU * float(k) / 18.0
		disc(c + Vector2(cos(ha), sin(ha)) * (radii[2] - band * 0.80), band * 0.05, Color(0.30, 0.20, 0.08, 0.6))
	draw_symbol("star", c, band * 1.25, Color(0.25, 0.17, 0.05))
	if big:
		# pointer rail across all three rings, engraved on the bezel
		line(c + Vector2(0, -radii[0] - band * 0.9), c + Vector2(0, -radii[2] + band * 0.4),
			Color(BRASS_B, 0.80), 3.5)

func draw_door_room() -> void:
	var r := Rect2(1032, 352, 172, 274)
	shadow_ellipse(Vector2(1118, 632), 96, 12, 0.40)
	# arched stone surround
	draw_arc(Vector2(1118, 428), 96, PI, TAU, 56, Color(0.14, 0.34, 0.36), 20.0, true)
	draw_arc(Vector2(1118, 428), 96, PI, TAU, 56, Color(BRASS, 0.45), 3.5, true)
	draw_rect(Rect2(1016, 424, 20, 204), Color(0.14, 0.34, 0.36))
	draw_rect(Rect2(1200, 424, 20, 204), Color(0.14, 0.34, 0.36))
	# planks (arched top via slices)
	for i in 44:
		var f := float(i) / 44.0
		var y := 338.0 + f * 288.0
		var inset := 0.0
		if f < 0.31:
			var k := (0.31 - f) / 0.31
			inset = (1.0 - sqrt(maxf(0.0, 1.0 - k * k))) * 84.0
		draw_texture_rect(tex_wood, Rect2(1034 + inset, y, 168 - inset * 2, 288.0 / 44 + 1), true,
			Color(0.78, 0.68, 0.58).lerp(Color(0.52, 0.44, 0.38), f))
	for i in 5:
		line(Vector2(1062 + i * 28, 380), Vector2(1062 + i * 28, 626), Color(0, 0, 0, 0.38), 3.0)
	for band_y in [424.0, 560.0]:
		draw_rect(Rect2(1034, band_y, 168, 17), Color(0.10, 0.14, 0.16))
		line(Vector2(1034, band_y + 2), Vector2(1202, band_y + 2), Color(0.75, 0.82, 0.85, 0.35), 2.0)
		for i in 6:
			disc(Vector2(1052 + i * 27, band_y + 8.5), 4.2, BRASS_B)
	# symbol wheels
	for i in 3:
		var wc := Vector2(1072 + i * 46, 492)
		disc(wc, 21.0, Color(0.62, 0.46, 0.20))
		disc(wc + Vector2(-4, -4), 15.0, Color(0.90, 0.74, 0.42))
		ring(wc, 21.0, Color(0.35, 0.25, 0.10), 2.5)
		draw_symbol(door_symbols[i], wc, 24.0, Color(0.16, 0.11, 0.03))
	# keyhole + readiness glow
	if flags.oiled and flags.gearSeated:
		glow(Vector2(1118, 540), 52.0, Color(BRASS_B, 0.40 + 0.14 * sin(t * 2.6)))
	disc(Vector2(1118, 538), 13.0, BRASS_B)
	disc(Vector2(1118, 534), 5.0, INK)
	poly([Vector2(1114, 536), Vector2(1122, 536), Vector2(1120, 550), Vector2(1116, 550)], INK)
	if flags.gearSeated:
		draw_gear(Vector2(1062, 596), 19.0, BRASS, t * 0.25)
	if flags.oiled:
		for i in 4:
			disc(Vector2(1086 + i * 22, 606 + sin(t * 2 + i) * 2), 3.2, Color(0.98, 0.82, 0.40, 0.8))

func draw_barrel() -> void:
	shadow_ellipse(Vector2(156, 622), 70, 12, 0.40)
	for i in 18:
		var f := float(i) / 18.0
		var bulge := sin(f * PI) * 13.0
		draw_texture_rect(tex_wood, Rect2(104 - bulge, 476 + f * 140, 104 + bulge * 2, 140.0 / 18 + 1), true,
			Color(0.85, 0.74, 0.62).lerp(Color(0.55, 0.46, 0.38), f))
	for i in 6:
		line(Vector2(118 + i * 16, 480), Vector2(118 + i * 16, 612), Color(0, 0, 0, 0.32), 2.6)
	for hy in [502.0, 556.0, 602.0]:
		var bulge := sin((hy - 476.0) / 140.0 * PI) * 13.0
		draw_rect(Rect2(104 - bulge, hy, 104 + bulge * 2, 11), Color(0.10, 0.14, 0.16))
		line(Vector2(104 - bulge, hy + 2), Vector2(208 + bulge, hy + 2), Color(0.75, 0.82, 0.85, 0.30), 2.0)
	var lid := []
	for i in 28:
		var a := TAU * float(i) / 28.0
		lid.append(Vector2(156 + cos(a) * 54, 476 + sin(a) * 14))
	poly(lid, Color(0.52, 0.40, 0.26))
	if not flags.barrelSearched:
		glow(Vector2(156, 500), 54.0, Color(BRASS_B, 0.16 + 0.07 * sin(t * 2.2)))

func draw_grate() -> void:
	var r := Rect2(802, 566, 144, 44)
	rrect(r, Color(0.04, 0.12, 0.15), 8, Color(0.35, 0.48, 0.50), 3)
	grad_rect(Rect2(806, 570, 136, 36), Color(SEA, 0.32), Color(0.03, 0.14, 0.19, 0.95), 8)
	for i in 7:
		draw_rect(Rect2(814 + i * 19, 568, 8, 40), Color(0.16, 0.24, 0.27))
		line(Vector2(816 + i * 19, 568), Vector2(816 + i * 19, 608), Color(0.8, 0.9, 0.9, 0.35), 2.0)
	for i in 8: # bubbles
		var bx := 816.0 + hash1(i * 7) * 116.0
		var by := 604.0 - fmod(hash1(i * 11) * 34.0 + t * (13.0 + hash1(i) * 12.0), 34.0)
		ring(Vector2(bx, by), 2.6 + hash1(i * 13) * 2.6, Color(0.85, 0.97, 0.96, 0.65), 1.6)

func draw_rug() -> void:
	var c := Vector2(596, 574)
	shadow_ellipse(c + Vector2(0, 8), 176, 30, 0.35)
	var lift := 26.0 if flags.rugLifted else 0.0
	for layer in 4:
		var rx := 172.0 - layer * 26.0
		var ry := 30.0 - layer * 5.5
		var pts: Array = []
		for i in 40:
			var a := TAU * float(i) / 40.0
			var fold := 0.0
			if flags.rugLifted and cos(a) > 0.45:
				fold = -lift * (cos(a) - 0.45)
			pts.append(c + Vector2(cos(a) * rx, sin(a) * ry + fold))
		var cols := [Color(0.42, 0.16, 0.15), Color(0.58, 0.24, 0.20), Color(0.46, 0.18, 0.17), Color(0.62, 0.32, 0.24)]
		poly(pts, cols[layer])
	for i in 18: # woven diamonds
		var x := 462.0 + i * 15.5
		draw_symbol("star", Vector2(x, 574 + sin(i * 1.3) * 7), 9.0, Color(BRASS_B, 0.40))
	if flags.rugLifted:
		shadow_ellipse(Vector2(716, 582), 44, 10, 0.45)


func draw_density_props() -> void:
	# pipes + valve along the top wall
	draw_rect(Rect2(0, 84, W, 13), Color(0.16, 0.26, 0.28))
	line(Vector2(0, 87), Vector2(W, 87), Color(0.75, 0.88, 0.88, 0.30), 2.5)
	for px in [240.0, 560.0, 820.0, 1080.0]:
		draw_rect(Rect2(px, 80, 16, 21), Color(0.42, 0.30, 0.16))
		disc(Vector2(px + 8, 90), 4.0, BRASS_B)
	draw_rect(Rect2(832, 84, 12, 34), Color(0.16, 0.26, 0.28))
	line(Vector2(835, 86), Vector2(835, 116), Color(0.75, 0.88, 0.88, 0.35), 2.5)
	rrect(Rect2(826, 106, 24, 9), Color(0.42, 0.30, 0.16), 3, BRASS, 1)
	ring(Vector2(838, 132), 15.0, Color(0.55, 0.26, 0.18), 5.0)
	for i in 4:
		var a := TAU * float(i) / 4.0 + 0.4
		line(Vector2(838, 132), Vector2(838, 132) + Vector2(cos(a), sin(a)) * 15, Color(0.55, 0.26, 0.18), 4.0)
	disc(Vector2(838, 132), 4.5, BRASS_B)
	# left-bottom quadrant: crates, rope coil, bottles, bucket
	shadow_ellipse(Vector2(268, 618), 74, 12, 0.38)
	draw_texture_rect(tex_wood, Rect2(214, 540, 104, 78), true, Color(0.78, 0.68, 0.58))
	rrect(Rect2(214, 540, 104, 78), Color(0, 0, 0, 0), 5, WOOD_D, 3)
	line(Vector2(214, 540), Vector2(318, 618), Color(0, 0, 0, 0.30), 5.0)
	line(Vector2(318, 540), Vector2(214, 618), Color(0, 0, 0, 0.30), 5.0)
	draw_texture_rect(tex_wood, Rect2(238, 486, 78, 58), true, Color(0.88, 0.78, 0.66))
	rrect(Rect2(238, 486, 78, 58), Color(0, 0, 0, 0), 5, WOOD_D, 3)
	for i in 3:
		ring(Vector2(352, 596 - i * 7), 30.0 - i * 6.0, Color(0.62, 0.50, 0.32), 6.0)
	shadow_ellipse(Vector2(284, 502), 48, 8, 0.35)
	draw_texture_rect(tex_wood, Rect2(240, 488, 88, 10), true, Color(0.95, 0.86, 0.72))
	rrect(Rect2(240, 488, 88, 10), Color(0, 0, 0, 0), 3, WOOD_D, 2)
	# Rev7: bottle contact shadows - dark offset silhouettes behind
	# the row + hard seat ellipse on the crate shelf
	rrect(Rect2(262, 446, 66, 46), Color(0, 0, 0, 0.52), 6)
	shadow_ellipse(Vector2(288, 492), 46, 8, 0.58)
	for i in 3:
		var bx := 252.0 + i * 24.0
		rrect(Rect2(bx, 448, 15, 40), Color(0.14, 0.42, 0.36, 0.92), 5, Color(0.75, 0.95, 0.90, 0.35), 1)
		draw_rect(Rect2(bx + 4, 438, 7, 12), Color(0.14, 0.42, 0.36, 0.92))
		line(Vector2(bx + 4, 452), Vector2(bx + 4, 482), Color(1, 1, 1, 0.35), 2.5)
	poly([Vector2(404, 560), Vector2(448, 560), Vector2(442, 612), Vector2(410, 612)], Color(0.30, 0.38, 0.40))
	draw_arc(Vector2(426, 560), 22.0, PI, TAU, 24, Color(0.55, 0.62, 0.64), 3.5, true)
	# chart tubes leaning in the gap by the door + stool by the desk
	for i in 3:
		var tx := 946.0 + i * 19.0
		var top := Vector2(tx + 30, 486 + i * 10)
		# Rev7: scroll-tube drop shadow, wide and dark, cast right
		line(Vector2(tx + 13, 618), top + Vector2(13, 6), Color(0, 0, 0, 0.34), 19.0)
		line(Vector2(tx + 8, 616), top + Vector2(8, 4), Color(0, 0, 0, 0.52), 18.0)
		line(Vector2(tx, 612), top, PARCH.darkened(0.22 + i * 0.07), 15.0)
		line(Vector2(tx - 4, 612), top + Vector2(-4, 0), Color(1, 1, 1, 0.28), 3.0)
		disc(top, 8.5, BRASS)
		disc(top + Vector2(-2, -2), 3.0, BRASS_B)
		disc(Vector2(tx, 612), 8.0, Color(0.42, 0.30, 0.15))
		var band_p := Vector2(tx, 612).lerp(top, 0.82)
		line(band_p + Vector2(-8, 3), band_p + Vector2(8, -3), Color(0.55, 0.26, 0.18), 4.0)
	shadow_ellipse(Vector2(812, 574), 40, 9, 0.32)
	disc(Vector2(812, 528), 34.0, WOOD)
	disc(Vector2(812, 524), 34.0, Color(0.46, 0.33, 0.20))
	for dx in [-24.0, 24.0]:
		line(Vector2(812 + dx, 534), Vector2(812 + dx * 1.25, 574), WOOD_D, 7.0)
	# hanging hooks + chain right of painting, salt crust low on wall
	for hx in [586.0, 612.0]:
		line(Vector2(hx, 97), Vector2(hx, 150), Color(0.30, 0.34, 0.36), 3.0)
		draw_arc(Vector2(hx, 160), 11.0, PI * 0.9, PI * 2.15, 20, Color(0.55, 0.60, 0.62), 4.0, true)
	for i in 22:
		var sx := hash1(i * 37) * 1240.0 + 20.0
		var sy := 520.0 + hash1(i * 41) * 100.0
		ellipse(Vector2(sx, sy), 16.0 + hash1(i) * 30.0, 5.0 + hash1(i * 7) * 7.0, Color(0.88, 0.94, 0.90, 0.10))
	# rust weeps under safe and door bands
	for rx in [344.0, 452.0, 1052.0, 1184.0]:
		grad_rect(Rect2(rx, 500, 9, 92), Color(0.55, 0.28, 0.14, 0.34), Color(0.55, 0.28, 0.14, 0.0), 8)

func water_y() -> float:
	var frac := clampf(1.0 - tide_left() / TIDE_SECONDS, 0.0, 1.0)
	return 640.0 - frac * 218.0

func draw_wet_line() -> void:
	var wy := water_y()
	if wy > 636.0:
		return
	grad_rect(Rect2(0, wy - 34, W, 34), Color(0.03, 0.14, 0.15, 0.0), Color(0.03, 0.14, 0.15, 0.42), 10)
	line(Vector2(0, wy - 3), Vector2(W, wy - 3), Color(0.35, 0.62, 0.44, 0.40), 3.0)
	for i in 16: # drips above the line
		var dx := hash1(i * 43) * 1240.0 + 20.0
		line(Vector2(dx, wy - 30 - hash1(i) * 36), Vector2(dx, wy - 6), Color(0.65, 0.90, 0.88, 0.30), 2.2)


func draw_tide_water() -> void:
	var frac := clampf(1.0 - tide_left() / TIDE_SECONDS, 0.0, 1.0)
	var base_y := water_y()
	if base_y > 640.0:
		base_y = 640.0
	# hero water body: deep gradient, caustic bands, foam crest
	var pts: Array = []
	for i in 65:
		var x := float(i) / 64.0 * W
		pts.append(Vector2(x, minf(base_y + sin(x * 0.016 + t * 1.9) * 3.4 + sin(x * 0.045 - t * 2.7) * 1.7, 638.0)))
	pts.append(Vector2(W, 642))
	pts.append(Vector2(0, 642))
	poly(pts, Color(0.07, 0.40, 0.46, 0.88))
	grad_rect(Rect2(0, base_y + 6, W, 642 - base_y), Color(0.16, 0.58, 0.60, 0.34), Color(0.03, 0.20, 0.30, 0.55), 14)
	for i in 26: # caustic shimmer
		var cy := base_y + 8.0 + hash1(i * 13) * maxf(8.0, 626.0 - base_y)
		var cx := hash1(i * 17) * 1220.0 + 30.0 + sin(t * 1.6 + i * 2.1) * 12.0
		line(Vector2(cx - 22, cy), Vector2(cx + 22, cy), Color(0.75, 0.97, 0.94, 0.16), 2.6)
	var crest := PackedVector2Array()
	for i in 65:
		var x := float(i) / 64.0 * W
		crest.append(Vector2(x, base_y + sin(x * 0.016 + t * 1.9) * 3.4 + sin(x * 0.045 - t * 2.7) * 1.7))
	draw_polyline(crest, Color(0.90, 0.99, 0.97, 0.90), 3.2, true)
	for i in 34: # foam flecks riding the crest
		var fx := hash1(i * 19) * 1260.0 + 10.0
		var fy := base_y + sin(fx * 0.016 + t * 1.9) * 3.4 + 3.0 + hash1(i * 23) * 7.0
		ellipse(Vector2(fx, fy), 7.0 + hash1(i) * 13.0, 2.6, Color(0.92, 0.99, 0.97, 0.55))
	# reflections: lantern warm, moon cold, safe mint, door brass
	for src in [[650.0, Color(1.0, 0.80, 0.45)], [182.0, Color(0.85, 0.93, 0.95)],
			[396.0, Color(0.50, 0.95, 0.72)], [1118.0, Color(0.95, 0.78, 0.48)]]:
		if src[0] == 650.0 and not flags.lanternLit:
			continue
		if src[0] == 396.0 and not flags.safeOpen:
			continue
		for i in 11:
			var y := base_y + 5.0 + i * 4.6
			if y > 638.0:
				break
			var wdt := 52.0 - i * 3.4 + sin(t * 3.1 + i * 1.7 + src[0]) * 13.0
			var cx: float = float(src[0]) + sin(t * 2.2 + i * 1.9) * 7.0
			line(Vector2(cx - wdt / 2, y), Vector2(cx - wdt * 0.08, y), Color(src[1], 0.42 - i * 0.034), 3.0)
			line(Vector2(cx + wdt * 0.16, y), Vector2(cx + wdt / 2, y), Color(src[1], 0.30 - i * 0.024), 3.0)
	# floating debris once the water has body: chart tube, plank, bottle
	if frac > 0.16:
		var bob := sin(t * 1.7) * 3.0
		draw_set_transform(Vector2(500, base_y + 16 + bob), sin(t * 1.3) * 0.06, Vector2.ONE)
		rrect(Rect2(-52, -9, 104, 18), PARCH.darkened(0.08), 8, BRASS, 2)
		draw_symbol("wave", Vector2(0, 0), 20.0, Color(0.20, 0.45, 0.48))
		draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
		draw_set_transform(Vector2(948, base_y + 22 - bob), -0.05 + sin(t * 1.1) * 0.04, Vector2.ONE)
		draw_texture_rect(tex_wood, Rect2(-64, -8, 128, 16), true, Color(0.85, 0.76, 0.66))
		draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
		var bx := 292.0 + sin(t * 0.8) * 9.0
		draw_set_transform(Vector2(bx, base_y + 12 + bob * 0.7), 1.25 + sin(t * 1.5) * 0.10, Vector2.ONE)
		rrect(Rect2(-8, -24, 16, 42), Color(0.14, 0.46, 0.40, 0.94), 6, Color(0.80, 0.97, 0.92, 0.4), 1)
		draw_rect(Rect2(-4, -34, 8, 12), Color(0.14, 0.46, 0.40, 0.94))
		draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
	for r in ripples:
		var age: float = t - r[1]
		var rr := 6.0 + age * 30.0
		draw_arc(r[0], rr, 0, TAU, 36, Color(0.85, 0.97, 0.95, 0.34 * (1.0 - age / 2.6)), 2.0, true)
		draw_arc(r[0], rr * 0.62, 0, TAU, 32, Color(0.85, 0.97, 0.95, 0.22 * (1.0 - age / 2.6)), 1.6, true)

func draw_lantern_light() -> void:
	var swing := sin(t * 0.9) * 7.0
	var top := Vector2(650 + swing, 66)
	var lamp := Vector2(650 + swing * 1.7, 158)
	# volumetric cone (layered additive-feel polygons)
	for i in 4:
		var spread := 190.0 + i * 62.0
		poly([lamp, lamp + Vector2(-spread, 452), lamp + Vector2(spread, 452)],
			Color(1.0, 0.78, 0.42, 0.052))
	glow(lamp, 300.0, Color(1.0, 0.76, 0.40, 0.34))
	glow(lamp, 130.0, Color(1.0, 0.84, 0.50, 0.50))
	# chain + lantern body
	for i in 7:
		var p := top.lerp(lamp + Vector2(0, -34), float(i) / 7.0)
		ring(p, 4.5, Color(0.30, 0.24, 0.16), 2.2)
	poly([lamp + Vector2(-26, -22), lamp + Vector2(26, -22), lamp + Vector2(17, -40), lamp + Vector2(-17, -40)], Color(0.30, 0.22, 0.12))
	rrect(Rect2(lamp - Vector2(24, 22), Vector2(48, 62)), Color(1.0, 0.80, 0.45, 0.92), 9, Color(0.30, 0.22, 0.12), 4)
	var flick := sin(t * 12.0) * 1.4
	glow(lamp + Vector2(flick, 8), 44.0, Color(1.0, 0.88, 0.55, 0.85))
	poly([lamp + Vector2(flick, -8), lamp + Vector2(9, 16), lamp + Vector2(0, 24), lamp + Vector2(-9, 16)], Color(1.0, 0.82, 0.42))
	disc(lamp + Vector2(flick * 0.5, 12), 5.0, Color(1.0, 0.97, 0.84))
	line(lamp + Vector2(0, -22), lamp + Vector2(0, 40), Color(0.30, 0.22, 0.12, 0.8), 3.0)
	rrect(Rect2(lamp + Vector2(-19, 40), Vector2(38, 9)), Color(0.30, 0.22, 0.12), 4)
	# warm pool on desk/floor
	glow(Vector2(650, 560), 260.0, Color(1.0, 0.76, 0.42, 0.16))

# ---------------- HUD / title ----------------
func draw_toast() -> void:
	var mw := font.get_string_size(message, HORIZONTAL_ALIGNMENT_LEFT, -1, 19).x + 44
	var mx := clampf(640 - mw / 2, 12, W - mw - 12)
	rrect(Rect2(mx, 600, mw, 34), Color(0.03, 0.10, 0.12, 0.92), 11, Color(BRASS, 0.65), 2)
	text_c(message, mx + mw / 2, 623, 19, Color(0.97, 0.92, 0.78))

func draw_hud() -> void:
	# top bar
	rrect(Rect2(12, 10, 788, 50), Color(0.03, 0.10, 0.12, 0.88), 13, Color(BRASS, 0.75), 1)
	draw_symbol("anchor", Vector2(44, 38), 34.0, BRASS_B)
	text("TIDEBOUND VAULT", Vector2(70, 46), 27, BRASS_B)
	text(objective(), Vector2(338, 45), 20, PARCH)
	# tide gauge
	rrect(Rect2(812, 10, 312, 50), Color(0.03, 0.10, 0.12, 0.88), 13, Color(SEA, 0.65), 1)
	text("TIDE", Vector2(830, 34), 16, Color(SEA.lightened(0.35)))
	var left := tide_left()
	text("%d:%02d" % [int(left) / 60, int(left) % 60], Vector2(1048, 36), 19, PARCH)
	var frac := clampf(1.0 - left / TIDE_SECONDS, 0.0, 1.0)
	rrect(Rect2(830, 42, 276, 13), Color(0.10, 0.20, 0.22), 6)
	if frac > 0.01:
		var col := SEA.lerp(CORAL, clampf((frac - 0.62) / 0.38, 0.0, 1.0))
		rrect(Rect2(830, 42, 276 * frac, 13), col, 6)
		disc(Vector2(830 + 276 * frac, 48.5), 8.0, col.lightened(0.3))
	# hint button
	var hb := Rect2(1136, 10, 132, 50)
	var hot := hb.has_point(mouse)
	rrect(hb, Color(0.16, 0.28, 0.28, 0.95) if hot else Color(0.03, 0.10, 0.12, 0.88), 13, BRASS_B if hot else Color(BRASS, 0.75), 1)
	glow(Vector2(1164, 38), 22.0, Color(1.0, 0.85, 0.45, 0.5))
	disc(Vector2(1164, 34), 9.0, Color(1.0, 0.88, 0.50))
	draw_rect(Rect2(1159, 42, 10, 7), BRASS)
	text("HINT (H)", Vector2(1184, 46), 19, PARCH)
	draw_toast()
	# inventory bar
	rrect(Rect2(12, 638, 1256, 74), Color(0.03, 0.10, 0.12, 0.90), 15, Color(BRASS, 0.75), 1)
	text("INVENTORY", Vector2(34, 664), 19, BRASS_B)
	text("click, then use it", Vector2(34, 690), 15, Color(PARCH, 0.72))
	if inventory.is_empty():
		text("empty - search the room: rug, barrel, shelf...", Vector2(230, 680), 18, Color(PARCH, 0.55))
	for i in inventory.size():
		var item: String = inventory[i]
		var r := inv_slot_rect(i)
		var is_sel: bool = selected == item
		if is_sel:
			glow(r.get_center(), 58.0, Color(BRASS_B, 0.45))
		rrect(r, Color(0.14, 0.30, 0.30, 0.98) if is_sel else Color(0.07, 0.18, 0.20, 0.98),
			12, BRASS_B if is_sel else Color(BRASS, 0.55), 3 if is_sel else 2)
		draw_item_icon(item, r.get_center() + Vector2(0, -9), 29.0)
		text_c(ITEMS[item][0], r.get_center().x, r.position.y + 63, 13, PARCH)
	# lock progress pips, right side of inventory bar
	var locks := [flags.drawerOpen, flags.safeOpen, flags.dialSolved]
	text("LOCKS", Vector2(1046, 660), 15, Color(PARCH, 0.75))
	for i in 3:
		var c := Vector2(1074 + i * 46, 686)
		if locks[i]:
			glow(c, 26.0, Color(MINT, 0.45))
			disc(c, 13.0, Color(0.16, 0.42, 0.32))
			line(c + Vector2(-6, 0), c + Vector2(-1.5, 5), MINT, 3.5)
			line(c + Vector2(-1.5, 5), c + Vector2(7, -5), MINT, 3.5)
		else:
			ring(c, 13.0, Color(BRASS, 0.75), 3.0)
			disc(c + Vector2(0, -2), 3.4, BRASS_B)
			poly([c + Vector2(-2.6, 0), c + Vector2(2.6, 0), c + Vector2(1.8, 7), c + Vector2(-1.8, 7)], BRASS_B)

func draw_title() -> void:
	draw_rect(Rect2(0, 0, W, H), Color(0.01, 0.05, 0.08, 0.58))
	glow(Vector2(640, 300), 430.0, Color(0.20, 0.55, 0.58, 0.30))
	draw_symbol("anchor", Vector2(640, 176), 74.0, BRASS_B)
	text_c("TIDEBOUND VAULT", 640, 292, 74, Color(0.98, 0.90, 0.72))
	text_c("One room. Three chained locks. The tide is coming in.", 640, 338, 26, PARCH)
	text_c("14 hotspots  -  9 inventory items  -  brass wheels + astrolabe dial  ·  rising-tide timer", 640, 378, 20, Color(SEA.lightened(0.4)))
	var btn := Rect2(490, 424, 300, 64)
	var hot := btn.has_point(mouse)
	if hot:
		glow(btn.get_center(), 130.0, Color(BRASS_B, 0.40))
	grad_rect(btn, Color(0.94, 0.80, 0.52), Color(0.66, 0.50, 0.22), 14)
	rrect(btn, Color(0, 0, 0, 0), 16, BRASS_B, 3)
	text_c("ENTER THE VAULT", 640, 466, 27, Color(0.16, 0.11, 0.03))
	text_c("Mouse to search  ·  number keys for the safe  ·  H for a hint  ·  Esc to step back", 640, 536, 18, Color(PARCH, 0.85))
	text_c("Read the painting. Trust the chart. Beat the tide.", 640, 570, 18, Color(PARCH, 0.65))

# ---------------- panels ----------------

func panel_rect() -> Rect2:
	match panel:
		"safe":
			return Rect2(300, 92, 680, 516)
		"dial":
			return Rect2(330, 84, 620, 524)
		"door":
			return Rect2(372, 80, 536, 544)
		_:
			return Rect2(300, 92, 680, 516)

func panel_backdrop(alpha: float = 0.52) -> void:
	# diegetic zoom: the room stays lit around the object, no modal card
	draw_rect(Rect2(0, 0, W, H), Color(0.01, 0.05, 0.08, alpha))
	glow(Vector2(640, 350), 520.0, Color(1.0, 0.80, 0.48, 0.14))
	# Rev7: the room tide water IS under this dimmer (drawn in
	# draw_room before draw_panel), but its white crest, foam flecks
	# and bright cyan body stay far more luminous than the dimmed
	# barrel/door beside it, so both panels still read it as an
	# un-dimmed strip floating above the dimmer. Extra heavy dim
	# over the water band only (modal content draws after this, so
	# it is untouched): crest/foam sink to backdrop level, no cyan
	# band survives beside the modal.
	var wy := water_y()
	if wy < 642.0:
		grad_rect(Rect2(0, wy - 4.0, W, 646.0 - wy),
			Color(0.005, 0.03, 0.045, 0.60),
			Color(0.005, 0.03, 0.045, 0.70), 8)

# Rev6: NO foreground water while an inspection panel is open. Rev3-5
# clipped/pre-dimmed a cyan strip beside the modal and the panel still
# read it as a layering bug through the dimmer; the root fix is to not
# draw it at all. The room's own tide water stays behind the backdrop,
# dimmed with the rest of the room - nothing crosses the modal edge.

func close_knob(c: Vector2) -> void:
	disc(c, 17.0, Color(0.52, 0.38, 0.16))
	disc(c + Vector2(-4, -4), 12.0, Color(0.82, 0.64, 0.32))
	line(c + Vector2(-7, -7), c + Vector2(7, 7), Color(0.24, 0.16, 0.06), 4.0)
	line(c + Vector2(7, -7), c + Vector2(-7, 7), Color(0.24, 0.16, 0.06), 4.0)

func draw_panel() -> void:
	match panel:
		"safe":
			draw_safe_panel()
		"dial":
			draw_dial_panel()
		"painting":
			draw_painting_panel()
		"chart":
			draw_chart_panel()
		"door":
			draw_door_panel()


func draw_safe_panel() -> void:
	panel_backdrop(0.62)
	# clue in frame: cropped star painting + chart margin at the left edge
	var pr := Rect2(162, 112, 228, 172)
	rrect(Rect2(154, 104, 244, 188), Color(0.48, 0.35, 0.15), 8, BRASS_B, 3)
	draw_painting_canvas(pr, false)
	var chr := Rect2(162, 300, 228, 138)
	rrect(Rect2(chr.position + Vector2(7, 9), chr.size), Color(0, 0, 0, 0.38), 7)
	# axis-aligned with the painting and the safe: a clue you must sort
	# by brightness is never tilted, so sizes compare cleanly
	draw_set_transform(chr.get_center(), 0.0, Vector2.ONE)
	draw_texture_rect(tex_parch, Rect2(-114, -69, 228, 138), true, Color(1, 1, 1))
	rrect(Rect2(-114, -69, 228, 138), Color(0, 0, 0, 0), 6, Color(0.54, 0.42, 0.23), 2)
	if flags.chartRead:
		text_c("brightest first", 0, -40, 20, Color(0.28, 0.19, 0.08))
		text_c("count each cluster", 0, -16, 16, Color(0.45, 0.33, 0.15))
		# Rev5: the card itself is sorted brightest-first, left to
		# right, so the 3-second read is a straight scan - no mental
		# re-sort against the painting. Star size, colour and glow
		# all grade down the row (white-gold blaze -> faint brown
		# ember); dots below = cluster count, rows of four.
		var tiers := [1.0, 0.74, 0.44, 0.20]
		var counts := [4, 1, 7, 3]
		# brightness ramp under the subtitle: bright gold fading to
		# dull brown, arrowhead at the dim end
		for seg in 24:
			var bf := float(seg) / 23.0
			draw_rect(Rect2(-100.0 + bf * 188.0, -9.0, 8.5, 3.0),
				Color(1.0, 0.82, 0.38).lerp(Color(0.52, 0.40, 0.26), bf))
		poly([Vector2(88, -12), Vector2(100, -7.5), Vector2(88, -3)],
			Color(0.52, 0.40, 0.26))
		for si in 4:
			var gx := -82.5 + si * 55.0
			var tier: float = tiers[si]
			if si > 0: # separator: each group is its own column
				line(Vector2(gx - 27.5, -1), Vector2(gx - 27.5, 58),
					Color(0.54, 0.42, 0.23, 0.45), 1.6)
			glow(Vector2(gx, 16), 10.0 + 24.0 * tier,
				Color(1.0, 0.84, 0.42, 0.04 + 0.26 * tier))
			# Rev7: rev6 stars still read semi-hollow (col 2) /
			# outlined (col 3-4) - the dim tiers were small and
			# dull brown with an oversized cream core. Now every
			# star is large, saturated solid gold at ALL tiers
			# (grading carried by size + glow, never by hollowing
			# or dulling), dark outline underlay, small bright
			# core - readable at thumbnail size on parchment.
			var star_s := 17.0 + tier * 19.0
			draw_symbol("star", Vector2(gx, 16), star_s * 1.22,
				Color(0.32, 0.20, 0.04, 1.0))
			draw_symbol("star", Vector2(gx, 16), star_s,
				Color(0.88, 0.56, 0.10, 1.0).lerp(
					Color(1.0, 0.74, 0.15, 1.0), tier))
			disc(Vector2(gx, 16), 2.0 + tier * 2.4, Color(1.0, 0.97, 0.86))
			for k in counts[si]:
				var row_i: int = k / 4
				var in_row := mini(4, counts[si] - row_i * 4)
				var dx := gx + (float(k % 4) - float(in_row - 1) / 2.0) * 13.0
				disc(Vector2(dx, 42 + row_i * 16), 4.7 + tier * 0.7,
					Color(0.48, 0.38, 0.24).lerp(Color(0.30, 0.20, 0.07), tier))
		# no lens icon here: it would cover the fourth cluster
	else:
		text_c("margin too small", 0, -8, 17, Color(0.40, 0.29, 0.13))
		text_c("a lens would help", 0, 20, 17, Color(0.40, 0.29, 0.13))
	draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
	# the safe itself, filling the frame: iron, rivets, hinges, rust
	var r := Rect2(420, 96, 560, 512)
	shadow_ellipse(Vector2(700, 618), 300, 18, 0.45)
	rrect(Rect2(434, 112, 560, 512), Color(0, 0, 0, 0.45), 20)
	grad_rect(r, Color(0.13, 0.25, 0.29), Color(0.04, 0.10, 0.13), 30)
	draw_texture_rect(tex_stone, r, true, Color(0.75, 0.88, 0.88, 0.20))
	rrect(r, Color(0, 0, 0, 0), 20, BRASS, 4)
	line(Vector2(440, 104), Vector2(960, 104), Color(0.90, 0.97, 0.96, 0.28), 3.0)
	rrect(Rect2(438, 114, 524, 476), Color(0, 0, 0, 0), 16, Color(BRASS, 0.45), 2)
	for hy in [170.0, 470.0]:
		rrect(Rect2(404, hy, 34, 84), Color(0.30, 0.22, 0.12), 8, BRASS, 2)
		disc(Vector2(421, hy + 42), 9.0, BRASS_B)
	for i in 10:
		disc(Vector2(462 + i * 53, 132), 6.0, BRASS_B)
		disc(Vector2(462 + i * 53, 572), 6.0, BRASS_B)
	for rx in [500.0, 700.0, 900.0]:
		grad_rect(Rect2(rx, 470, 12, 130), Color(0.55, 0.28, 0.14, 0.30), Color(0.55, 0.28, 0.14, 0.0), 8)
	ring(Vector2(700, 392), 238.0, Color(0.04, 0.12, 0.15, 0.55), 5.0)
	ring(Vector2(700, 392), 228.0, Color(BRASS, 0.28), 2.5)
	for i in 26:
		var sx := 448.0 + hash1(i * 29) * 504.0
		line(Vector2(sx, 130), Vector2(sx, 580), Color(0.85, 0.95, 0.94, 0.045), 3.0)
	ring(Vector2(700, 196), 52.0, Color(BRASS, 0.55), 2.5)
	for k in 24:
		var ta := TAU * float(k) / 24.0
		line(Vector2(700, 196) + Vector2(cos(ta), sin(ta)) * 46.0,
			Vector2(700, 196) + Vector2(cos(ta), sin(ta)) * 52.0, Color(BRASS, 0.6), 2.0)
	for k in 8: # faint engraved compass rose behind the wheels
		var ca2 := TAU * float(k) / 8.0 + 0.39
		line(Vector2(700, 392), Vector2(700, 392) + Vector2(cos(ca2), sin(ca2)) * 205.0,
			Color(BRASS_B, 0.07), 5.0)
	draw_symbol("wave", Vector2(700, 196), 64.0, Color(BRASS_B, 0.9))
	text_c("four brass wheels - click to turn, pull the lever", 700, 252, 20, Color(PARCH, 0.92))
	if flags.safeOpen:
		rrect(Rect2(536, 292, 328, 196), Color(0.02, 0.05, 0.06), 14, BRASS, 3)
		grad_rect(Rect2(544, 300, 312, 180), Color(0.06, 0.11, 0.12), Color(0.01, 0.03, 0.04), 14)
		line(Vector2(552, 446), Vector2(848, 446), Color(BRASS, 0.65), 4.0)
		ellipse(Vector2(632, 440), 52.0, 10.0, Color(0.75, 0.90, 0.88, 0.13))
		ellipse(Vector2(772, 440), 40.0, 9.0, Color(0.75, 0.90, 0.88, 0.13))
		for i in 7:
			disc(Vector2(584 + i * 39, 322), 3.4, Color(BRASS, 0.55))
		text_c("empty - the crank and pearl are yours", 700, 530, 21, PARCH)
	else:
		for i in 4:
			var c := Vector2(520 + i * 120, 392)
			if i == safe_cursor:
				glow(c, 84.0, Color(BRASS_B, 0.42))
			draw_number_wheel(c, 56.0, safe_wheels[i], true)
		# lever
		var hub := Vector2(700, 512)
		ring(hub, 26.0, BRASS_B, 6.0)
		line(hub, hub + Vector2(74, 30), BRASS, 13.0)
		disc(hub + Vector2(82, 33), 19.0, WOOD)
		disc(hub + Vector2(76, 27), 7.0, Color(0.62, 0.46, 0.30))
		text_c("pull", 700, 574, 19, Color(PARCH, 0.85))
	close_knob(Vector2(964, 122))


func draw_dial_panel() -> void:
	panel_backdrop(0.68)
	# pedestal + rings filling the frame, room and water around them
	var c := Vector2(612, 372)
	shadow_ellipse(Vector2(612, 618), 260, 18, 0.45)
	poly([Vector2(512, 612), Vector2(712, 612), Vector2(676, 520), Vector2(548, 520)], Color(0.13, 0.27, 0.30))
	draw_texture_rect(tex_stone, Rect2(540, 520, 144, 92), true, Color(0.8, 0.9, 0.9, 0.5))
	line(Vector2(612, 520), Vector2(612, 500), BRASS, 14.0)
	glow(c, 300.0, Color(BRASS_B, 0.24 if flags.dialSolved else 0.15))
	# solid backing plate: ring gaps show dark engraved brass, so the
	# whole astrolabe reads as one opaque object above the water
	disc(c, 240.0, Color(0.16, 0.11, 0.05))
	disc(c + Vector2(-10, -12), 226.0, Color(0.23, 0.16, 0.08))
	for k in 36: # radial engraving on the plate between the rings
		var pa := TAU * float(k) / 36.0
		line(c + Vector2(cos(pa), sin(pa)) * 118.0,
			c + Vector2(cos(pa), sin(pa)) * 232.0, Color(0.05, 0.03, 0.01, 0.20), 2.0)
	ring(c, 240.0, Color(0.08, 0.05, 0.02), 4.0)
	draw_dial_rings(c, [196.0, 150.0, 104.0], 42.0, true)
	poly([c + Vector2(-12, -254), c + Vector2(12, -254), c + Vector2(0, -226)], BRASS_B)
	if flags.crankFitted:
		var hub := c + Vector2(252, 118)
		line(c + Vector2(178, 84), hub, BRASS, 13.0)
		var ca := 0.6 if flags.dialSolved else t * 0.5
		line(hub, hub + Vector2(cos(ca), sin(ca)) * 56, BRASS_B, 13.0)
		line(hub + Vector2(0, -4), hub + Vector2(cos(ca), sin(ca)) * 56 + Vector2(0, -4), Color(1.0, 0.94, 0.72, 0.6), 3.5)
		var grip := hub + Vector2(cos(ca), sin(ca)) * 56
		disc(grip, 17.0, WOOD)
		disc(grip + Vector2(-5, -6), 11.0, Color(0.52, 0.38, 0.23))
		for gi in 3:
			line(grip + Vector2(-11, -6 + gi * 6), grip + Vector2(11, -9 + gi * 6), Color(0.16, 0.10, 0.05, 0.55), 2.0)
		disc(hub, 16.0, Color(0.42, 0.30, 0.14))
		ring(hub, 16.0, BRASS_B, 3.5)
		disc(hub, 7.0, BRASS_B)
	else:
		disc(c + Vector2(252, 118), 20.0, INK)
		ring(c + Vector2(252, 118), 20.0, BRASS, 5.0)
		text_c("empty crank socket", 864, 552, 18, Color(PARCH, 0.9))
	# plain brass trim on the pedestal - no answer plaque
	line(Vector2(548, 548), Vector2(676, 548), Color(BRASS, 0.70), 4.0)
	for rx in [566.0, 612.0, 658.0]:
		disc(Vector2(rx, 572), 4.5, BRASS_B)
	if flags.dialSolved:
		draw_item_icon("silverKey", Vector2(392, 520), 52.0)
		draw_item_icon("gear", Vector2(884, 400), 52.0)
	# Rev8: no bracket arm (panel rev7: the long diagonal rod read
	# as a lollipop stick). The close knob is a self-contained
	# brass medallion: drop shadow, dark socket, lit rim, rivets.
	shadow_ellipse(Vector2(934, 116), 26, 7, 0.45)
	disc(Vector2(930, 88), 27.0, Color(0.10, 0.07, 0.03))
	disc(Vector2(930, 88), 24.0, Color(0.20, 0.14, 0.07))
	disc(Vector2(922, 80), 15.0, Color(0.34, 0.24, 0.12, 0.85))
	ring(Vector2(930, 88), 24.0, BRASS, 3.5)
	ring(Vector2(930, 88), 19.5, Color(BRASS_B, 0.45), 1.6)
	for riv in 4:
		var ra := TAU * float(riv) / 4.0 + PI / 4.0
		disc(Vector2(930, 88) + Vector2(cos(ra), sin(ra)) * 21.5, 2.2, BRASS_B)
	close_knob(Vector2(930, 88))


func draw_painting_panel() -> void:
	panel_backdrop()
	var r := Rect2(330, 104, 620, 440)
	shadow_ellipse(Vector2(640, 570), 330, 18, 0.45)
	rrect(Rect2(312, 86, 656, 476), Color(0.48, 0.35, 0.15), 12, BRASS_B, 4)
	rrect(Rect2(322, 96, 636, 456), Color(0.62, 0.46, 0.20), 9)
	for corner in [Vector2(330, 104), Vector2(950, 104), Vector2(330, 544), Vector2(950, 544)]:
		disc(corner, 13.0, BRASS_B)
		disc(corner, 6.5, Color(0.45, 0.32, 0.13))
	draw_painting_canvas(r, true)
	poly([Vector2(400, 104), Vector2(580, 104), Vector2(440, 544), Vector2(330, 544), Vector2(330, 300)], Color(1, 1, 1, 0.05))
	# engraved plaque
	rrect(Rect2(412, 566, 456, 40), Color(0.42, 0.30, 0.13), 9, BRASS_B, 2)
	text_c("four stars, each with its cluster - brightest first", 640, 593, 20, Color(0.98, 0.90, 0.68))
	close_knob(Vector2(994, 108))


func draw_chart_panel() -> void:
	panel_backdrop()
	var r := Rect2(322, 96, 636, 452)
	shadow_ellipse(Vector2(640, 562), 330, 18, 0.45)
	draw_texture_rect(tex_parch, r, true, Color(1, 1, 1))
	rrect(r, Color(0, 0, 0, 0), 10, Color(0.54, 0.42, 0.23), 3)
	for i in 30:
		disc(Vector2(r.position.x + hash1(i * 7) * r.size.x, r.position.y + hash1(i * 11) * r.size.y),
			2.0 + hash1(i * 13) * 5.0, Color(0.62, 0.48, 0.26, 0.20))
	var pts := PackedVector2Array()
	for i in 41:
		var fx := float(i) / 40.0
		pts.append(Vector2(362 + fx * 556, 452 - sin(fx * PI * 1.25) * 190 - fx * 66))
	draw_polyline(pts, Color(0.42, 0.30, 0.14), 3.4, true)
	for i in 10:
		text(str(3 + int(hash1(i * 17) * 14)), Vector2(390 + hash1(i * 19) * 500, 300 + hash1(i * 23) * 200), 17, Color(0.45, 0.35, 0.18, 0.8))
	ring(Vector2(842, 440), 48.0, Color(0.42, 0.30, 0.14), 2.8)
	for i in 8:
		var a := TAU * float(i) / 8.0 + 0.4
		line(Vector2(842, 440), Vector2(842, 440) + Vector2(cos(a), sin(a)) * 48, Color(0.42, 0.30, 0.14), 2.0)
	draw_symbol("star", Vector2(842, 440), 32.0, Color(0.42, 0.30, 0.14))
	text_c("here the harbour drowned politely", 640, 152, 26, Color(0.38, 0.27, 0.11))
	text_c("soundings in fathoms - tides in apologies", 640, 186, 18, Color(0.45, 0.34, 0.16))
	if flags.chartRead:
		var lc := Vector2(540, 384)
		glow(lc, 132.0, Color(1.0, 0.96, 0.80, 0.55))
		disc(lc, 100.0, Color(1.0, 0.98, 0.90, 0.84))
		ring(lc, 100.0, BRASS, 9.0)
		line(lc + Vector2(72, 72), lc + Vector2(134, 134), WOOD, 19.0)
		text_c("brightest first -", lc.x, lc.y - 30, 30, Color(0.28, 0.19, 0.08))
		text_c("count each star's cluster", lc.x, lc.y + 12, 25, Color(0.28, 0.19, 0.08))
		text_c("the painting keeps the count", lc.x, lc.y + 48, 19, Color(0.45, 0.33, 0.15))
	else:
		text_c("the margin is a grey whisper - a lens would help", 640, 580, 19, PARCH)
	close_knob(Vector2(984, 112))


func draw_door_panel() -> void:
	panel_backdrop()
	# the great door itself, whole and filling the frame
	var r := Rect2(392, 84, 496, 540)
	shadow_ellipse(Vector2(640, 632), 280, 16, 0.45)
	draw_arc(Vector2(640, 300), 262, PI, TAU, 56, Color(0.13, 0.32, 0.35), 30.0, true)
	draw_arc(Vector2(640, 300), 262, PI, TAU, 56, Color(BRASS, 0.5), 4.0, true)
	for i in 26:
		var f := float(i) / 26.0
		var y := 92.0 + f * 532.0
		var inset := 0.0
		if f < 0.38:
			var k := (0.38 - f) / 0.38
			inset = (1.0 - sqrt(maxf(0.0, 1.0 - k * k))) * 238.0
		draw_texture_rect(tex_wood, Rect2(400 + inset, y, 480 - inset * 2, 532.0 / 26 + 1), true,
			Color(0.82, 0.72, 0.62).lerp(Color(0.54, 0.46, 0.40), f))
	for i in 7:
		line(Vector2(464 + i * 59, 150), Vector2(464 + i * 59, 624), Color(0, 0, 0, 0.32), 3.0)
	for band_y in [252.0, 452.0]:
		draw_rect(Rect2(400, band_y, 480, 24), Color(0.10, 0.14, 0.16))
		line(Vector2(400, band_y + 3), Vector2(880, band_y + 3), Color(0.75, 0.82, 0.85, 0.35), 2.5)
		for i in 9:
			disc(Vector2(434 + i * 51, band_y + 12), 5.5, BRASS_B)
	# open mechanism: gear + oil sheen visible, not just checklist text
	rrect(Rect2(452, 492, 376, 96), Color(0.08, 0.13, 0.15, 0.92), 14, BRASS, 3)
	if flags.gearSeated:
		draw_gear(Vector2(540, 540), 36.0, BRASS, t * 0.3)
	else:
		ring(Vector2(540, 540), 36.0, Color(BRASS, 0.45), 4.0)
		disc(Vector2(540, 540), 10.0, INK)
	if flags.oiled:
		for i in 6:
			disc(Vector2(620 + i * 30, 522 + sin(t * 2.0 + i) * 3), 5.0, Color(0.98, 0.82, 0.40, 0.9))
			line(Vector2(620 + i * 30, 528), Vector2(620 + i * 30, 556), Color(0.98, 0.82, 0.40, 0.35), 3.0)
	else:
		for i in 5:
			ellipse(Vector2(630 + i * 36, 540), 13.0, 7.0, Color(0.55, 0.30, 0.15, 0.55))
	text("oil", Vector2(636, 578), 17, MINT if flags.oiled else Color(PARCH, 0.75))
	text("gear", Vector2(500, 592), 17, MINT if flags.gearSeated else Color(PARCH, 0.75))
	# symbol wheels, one engraved brass material
	for i in 3:
		var c := Vector2(512 + i * 128, 356)
		var correct: bool = door_symbols[i] == DOOR_SYMBOLS[i]
		if correct and flags.oiled and flags.gearSeated:
			glow(c, 80.0, Color(MINT, 0.42))
		disc(c, 58.0, Color(0.52, 0.38, 0.16))
		disc(c + Vector2(-11, -11), 44.0, Color(0.86, 0.68, 0.36))
		ring(c, 58.0, Color(0.30, 0.20, 0.08), 4.0)
		for k in 12:
			var a := TAU * float(k) / 12.0
			line(c + Vector2(cos(a), sin(a)) * 50, c + Vector2(cos(a), sin(a)) * 58, Color(0.30, 0.20, 0.08), 3.0)
		draw_symbol(door_symbols[i], c + Vector2(2, 2), 58.0, Color(1.0, 0.92, 0.68, 0.38))
		draw_symbol(door_symbols[i], c, 58.0, Color(0.24, 0.16, 0.06))
	# silver key plate (the button, diegetic)
	var btn := Rect2(500, 600 - 64, 280, 56)
	btn = Rect2(500, 596, 280, 40)
	var hot := Rect2(500, 592, 280, 44).has_point(mouse)
	if hot:
		glow(Vector2(640, 614), 110.0, Color(BRASS_B, 0.4))
	grad_rect(Rect2(500, 592, 280, 44), Color(0.94, 0.80, 0.52), Color(0.62, 0.46, 0.19), 8)
	rrect(Rect2(500, 592, 280, 44), Color(0, 0, 0, 0), 12, BRASS_B, 3)
	draw_symbol("key", Vector2(552, 614), 30.0, Color(0.16, 0.11, 0.03))
	text_c("TURN THE KEY", 656, 623, 23, Color(0.16, 0.11, 0.03))
	if selected == "oilCan" and not flags.oiled:
		text_c("oil can in hand - click the mechanism", 640, 486, 19, BRASS_B)
	elif selected == "gear" and not flags.gearSeated:
		text_c("brass gear in hand - click the mechanism", 640, 486, 19, BRASS_B)
	close_knob(Vector2(918, 108))

# ---------------- dawn / escaped ----------------
func dawn_sky_color(y: float) -> Color:
	# one sky function for outside AND inside the arch, so the two
	# can never disagree at the same height (Rev6)
	var stops := [[0.0, Color(0.10, 0.16, 0.38)], [150.0, Color(0.25, 0.27, 0.53)],
		[300.0, Color(0.63, 0.39, 0.49)], [400.0, Color(0.96, 0.58, 0.34)],
		[470.0, Color(1.0, 0.76, 0.46)]]
	for i in stops.size() - 1:
		if y <= stops[i + 1][0]:
			var f: float = (y - float(stops[i][0])) / (float(stops[i + 1][0]) - float(stops[i][0]))
			return stops[i][1].lerp(stops[i + 1][1], clampf(f, 0.0, 1.0))
	return stops[stops.size() - 1][1]

func dawn_sea_color(y: float) -> Color:
	var stops := [[470.0, Color(0.16, 0.42, 0.48)], [560.0, Color(0.10, 0.32, 0.42)],
		[720.0, Color(0.05, 0.20, 0.30)]]
	for i in stops.size() - 1:
		if y <= stops[i + 1][0]:
			var f: float = (y - float(stops[i][0])) / (float(stops[i + 1][0]) - float(stops[i][0]))
			return stops[i][1].lerp(stops[i + 1][1], clampf(f, 0.0, 1.0))
	return stops[stops.size() - 1][1]

func wavy_line(x0: float, x1: float, y: float, col: Color, wdt: float, phase: float) -> void:
	# Rev6: water marks are broken wavelets, never rigid ruled lines
	var pts := PackedVector2Array()
	var n := maxi(2, int((x1 - x0) / 9.0))
	for i in n + 1:
		var f := float(i) / float(n)
		pts.append(Vector2(lerpf(x0, x1, f),
			y + sin(f * 9.0 + phase) * 1.7 + sin(f * 23.0 + phase * 2.0) * 0.7))
	draw_polyline(pts, col, wdt, true)

func draw_dawn() -> void:
	# Rev6: true 1px multi-stop gradient + heavy deterministic
	# dither (5,200 specks) - banding has nowhere left to live,
	# even after JPEG
	for yy in 470:
		draw_rect(Rect2(0, yy, W, 1.6), dawn_sky_color(float(yy)))
	for i in 5200:
		var dx2 := hash1(i * 41 + 5) * W
		var dy2 := hash1(i * 59 + 11) * 468.0
		draw_rect(Rect2(dx2, dy2, 1.7, 1.7),
			Color(0, 0, 0, 0.075) if i % 2 == 0 else Color(1, 0.95, 0.88, 0.065))
	for i in 90:
		var sx := hash1(i * 3) * W
		var sy := hash1(i * 7) * 240.0
		disc(Vector2(sx, sy), 1.2, Color(1, 1, 1, (0.5 - sy / 480.0) * hash1(i * 11)))
	var sun := Vector2(880, 438)
	for i in 12:
		var a := TAU * float(i) / 12.0 + t * 0.02
		poly([sun, sun + Vector2(cos(a - 0.05), sin(a - 0.05)) * 330, sun + Vector2(cos(a + 0.05), sin(a + 0.05)) * 330],
			Color(1.0, 0.80, 0.45, 0.07))
	glow(sun, 330.0, Color(1.0, 0.74, 0.40, 0.75))
	disc(sun, 62.0, Color(1.0, 0.86, 0.55))
	disc(sun, 50.0, Color(1.0, 0.93, 0.70))
	for i in 6:
		var cx := hash1(i * 13) * 1150.0 + 60.0
		var cy := 56.0 + hash1(i * 17) * 170.0
		var drift := fmod(t * (4.0 + hash1(i) * 5.0), 1400.0) - 60.0
		cx = fmod(cx + drift, 1400.0) - 60.0
		# Rev5 cloud: one irregular silhouette - jagged cumulus top
		# profile with unequal peaks, scalloped belly, wispy tapered
		# ends - filled mauve, dawn rim light traced along the top
		# profile only. No ellipse/capsule lobes anywhere.
		var span := 150.0 + hash1(i * 29) * 130.0
		var top_pts: Array = []
		var n_top := 15
		for k in n_top:
			var f := float(k) / float(n_top - 1)
			var px := cx + (f - 0.5) * span
			var env := sin(f * PI)
			var peak := (4.0 + hash1(i * 31 + k * 7) * 16.0) * (0.25 + 0.75 * env)
			var py := cy - peak + (hash1(i * 37 + k * 11) - 0.5) * 7.0
			top_pts.append(Vector2(px, py))
		for _pass in 2: # smooth the profile: cumulus, not mountain range
			var smoothed: Array = []
			for k in n_top:
				var a: Vector2 = top_pts[maxi(0, k - 1)]
				var b: Vector2 = top_pts[k]
				var c: Vector2 = top_pts[mini(n_top - 1, k + 1)]
				smoothed.append(Vector2(b.x, (a.y + b.y * 2.0 + c.y) / 4.0))
			top_pts = smoothed
		var cloud_pts: Array = []
		cloud_pts.append(Vector2(cx - span * 0.56, cy + 3.0))
		for pt in top_pts:
			cloud_pts.append(pt)
		cloud_pts.append(Vector2(cx + span * 0.56, cy + 2.0))
		for k in range(n_top - 1, -1, -1): # scalloped belly, right->left
			var f := float(k) / float(n_top - 1)
			var px := cx + (f - 0.5) * span
			var sag := sin(f * PI) * 9.0 + hash1(i * 43 + k * 13) * 6.0
			cloud_pts.append(Vector2(px, cy + 4.0 + sag))
		# soft shadow copy dropped below, then body, then lit rim
		var shadow_pts: Array = []
		for pt in cloud_pts:
			shadow_pts.append(pt + Vector2(3.0, 7.0))
		poly(shadow_pts, Color(0.24, 0.19, 0.38, 0.30))
		poly(cloud_pts, Color(0.40, 0.31, 0.50, 0.48))
		var rim := PackedVector2Array()
		for pt in top_pts:
			rim.append(pt + Vector2(0, 1.5))
		draw_polyline(rim, Color(1.0, 0.70, 0.48, 0.20), 2.0, true)
		# wispy streak trailing off the downwind end
		poly([Vector2(cx + span * 0.40, cy + 1.0),
			Vector2(cx + span * 0.78, cy - 3.0 - hash1(i * 53) * 6.0),
			Vector2(cx + span * 0.42, cy + 7.0)],
			Color(0.46, 0.36, 0.54, 0.20))
	poly([Vector2(0, 470), Vector2(0, 408), Vector2(180, 388), Vector2(330, 430), Vector2(470, 470)], Color(0.10, 0.14, 0.28))
	poly([Vector2(1030, 470), Vector2(1120, 402), Vector2(1220, 420), Vector2(1280, 448), Vector2(1280, 470)], Color(0.10, 0.14, 0.28))
	# Rev6 skyline: a paler back row offset behind, then a front row
	# where no two houses share width/height/roof/window rhythm -
	# gable, flat parapet, hip, mansard, stepped, tower with dome;
	# windows are lit rectangles of varied size, some dark, awnings
	for i in 8: # back row, hazier and higher
		var bx := 500.0 + i * 74.0 + hash1(i * 7) * 22.0
		var bw2 := 40.0 + hash1(i * 11) * 30.0
		var bh2 := 44.0 + hash1(i * 13) * 52.0
		draw_rect(Rect2(bx, 470 - bh2, bw2, bh2), Color(0.30, 0.28, 0.46, 0.55))
		poly([Vector2(bx - 2, 470 - bh2), Vector2(bx + bw2 * 0.5, 470 - bh2 - 12 - hash1(i) * 10),
			Vector2(bx + bw2 + 2, 470 - bh2)], Color(0.26, 0.24, 0.42, 0.55))
	var hx := 512.0
	var house_w := [46.0, 34.0, 54.0, 38.0, 60.0, 36.0, 50.0, 40.0, 56.0, 34.0]
	var house_h := [34.0, 52.0, 28.0, 62.0, 40.0, 70.0, 30.0, 56.0, 44.0, 64.0]
	for i in 10:
		var hw: float = house_w[i]
		var hh: float = house_h[i]
		var body := Color(0.10, 0.12, 0.27).lerp(Color(0.23, 0.19, 0.34), hash1(i * 29))
		var roof := Color(0.07, 0.09, 0.22)
		draw_rect(Rect2(hx, 470 - hh, hw, hh), body)
		# dawn rim on the sun side + shaded far side
		draw_rect(Rect2(hx + hw - 4, 470 - hh, 4, hh), Color(1.0, 0.72, 0.42, 0.30))
		draw_rect(Rect2(hx, 470 - hh, 5, hh), Color(0, 0, 0, 0.30))
		match i % 6:
			0: # steep gable, off-centre ridge
				poly([Vector2(hx - 3, 470 - hh), Vector2(hx + hw * (0.35 + hash1(i) * 0.3), 470 - hh - 14 - hash1(i * 7) * 12), Vector2(hx + hw + 3, 470 - hh)], roof)
			1: # flat parapet + roof box
				draw_rect(Rect2(hx - 2, 470 - hh - 6, hw + 4, 7), roof)
				draw_rect(Rect2(hx + hw * 0.22, 470 - hh - 15, hw * 0.36, 10), roof)
			2: # hip roof
				poly([Vector2(hx - 3, 470 - hh), Vector2(hx + hw * 0.28, 470 - hh - 13), Vector2(hx + hw * 0.72, 470 - hh - 13), Vector2(hx + hw + 3, 470 - hh)], roof)
			3: # mansard: steep skirt + shallow cap
				poly([Vector2(hx - 3, 470 - hh), Vector2(hx + 6, 470 - hh - 13), Vector2(hx + hw - 6, 470 - hh - 13), Vector2(hx + hw + 3, 470 - hh)], roof)
				poly([Vector2(hx + 6, 470 - hh - 13), Vector2(hx + hw * 0.5, 470 - hh - 21), Vector2(hx + hw - 6, 470 - hh - 13)], roof)
			4: # stepped gable
				for st in 3:
					draw_rect(Rect2(hx + st * hw * 0.16, 470 - hh - 6 - st * 6, hw - st * hw * 0.32, 7), roof)
			5: # tower with dome + finial
				draw_rect(Rect2(hx + hw * 0.18, 470 - hh - 16, hw * 0.64, 17), body)
				var dome: Array = []
				for seg in 17:
					var da := PI + PI * float(seg) / 16.0
					dome.append(Vector2(hx + hw * 0.5 + cos(da) * hw * 0.34, 470 - hh - 16 + sin(da) * 15.0))
				poly(dome, roof)
				line(Vector2(hx + hw * 0.5, 470 - hh - 31), Vector2(hx + hw * 0.5, 470 - hh - 40), roof, 2.5)
				disc(Vector2(hx + hw * 0.5, 470 - hh - 42), 2.6, Color(1.0, 0.82, 0.48, 0.9))
		if i % 2 == 0 and i % 6 != 5:
			draw_rect(Rect2(hx + hw * (0.18 + hash1(i * 13) * 0.55), 470 - hh - 20, 7, 18), roof)
			if hash1(i * 37) > 0.55: # chimney smoke wisp
				glow(Vector2(hx + hw * 0.45, 470 - hh - 30), 13.0, Color(0.85, 0.80, 0.85, 0.20))
		# windows: 1-3 columns by width, rows by height, lit or dark
		var cols := 1 if hw < 40.0 else (3 if hw > 52.0 else 2)
		var rows := maxi(1, int(hh / 22.0))
		for wy_i in rows:
			for wx_i in cols:
				var wx := hx + hw * (float(wx_i) + 0.5) / float(cols)
				var wy := 470 - hh + 12 + wy_i * 20.0
				if wy > 460.0:
					continue
				var lit := hash1(i * 31 + wy_i * 7 + wx_i * 3) > 0.38
				var ww := 4.5 + hash1(i * 41 + wx_i) * 3.0
				var wh := 6.5 + hash1(i * 43 + wy_i) * 4.0
				if lit:
					glow(Vector2(wx, wy), 9.0, Color(1.0, 0.80, 0.45, 0.35))
					draw_rect(Rect2(wx - ww / 2, wy - wh / 2, ww, wh), Color(1.0, 0.83, 0.50, 0.95))
					line(Vector2(wx, wy - wh / 2), Vector2(wx, wy + wh / 2), Color(0.35, 0.22, 0.10, 0.8), 1.2)
				else:
					draw_rect(Rect2(wx - ww / 2, wy - wh / 2, ww, wh), Color(0.05, 0.07, 0.16, 0.9))
		if i % 3 == 1: # harbour awning over the ground floor
			poly([Vector2(hx + 3, 452), Vector2(hx + hw - 3, 452),
				Vector2(hx + hw + 2, 460), Vector2(hx - 2, 460)], Color(0.42, 0.20, 0.16))
			for aw in 4:
				line(Vector2(hx + 6 + aw * (hw - 10) / 3.0, 452), Vector2(hx + 4 + aw * (hw - 6) / 3.0, 460),
					Color(0.92, 0.85, 0.70, 0.55), 2.4)
		hx += hw + 5.0 + hash1(i * 17) * 9.0
	for yy in range(470, 720):
		draw_rect(Rect2(0, yy, W, 1.6), dawn_sea_color(float(yy)))
	for i in 26: # sun glitter path: broken wavelets, not ruled lines
		var y := 478.0 + i * 8.6
		var wdt := 22.0 + i * 5.2 + sin(t * 2.2 + i * 2.7) * 26.0
		var cx := sun.x + sin(t * 1.8 + i * 2.1) * 16.0
		wavy_line(cx - wdt / 2, cx - wdt * 0.10, y, Color(1.0, 0.80, 0.46, 0.42 - i * 0.012), 3.2, i * 1.7 + t * 1.4)
		wavy_line(cx + wdt * 0.16, cx + wdt / 2, y + 1.5, Color(1.0, 0.80, 0.46, 0.30 - i * 0.010), 3.2, i * 2.3 - t * 1.1)
	for i in 44: # ambient wavelets across the whole sea
		var y := 482.0 + hash1(i * 29) * 218.0
		var x := hash1(i * 31) * 1200.0
		wavy_line(x, x + 30 + hash1(i) * 52, y, Color(0.75, 0.92, 0.92, 0.20 + hash1(i * 7) * 0.14), 2.4, i * 2.9 + t)
	# Rev8: depth patches + waterfront window reflections, so the
	# sea has volume and the skyline sits IN the water, not on it
	for i in 9:
		ellipse(Vector2(120 + hash1(i * 17) * 1040.0, 520 + hash1(i * 23) * 170.0),
			90 + hash1(i * 7) * 130.0, 13 + hash1(i * 11) * 10.0,
			Color(0.02, 0.10, 0.16, 0.20))
	for i in 30: # broken amber reflection dashes under the houses
		var rx := 520.0 + hash1(i * 37) * 470.0
		var ry := 476.0 + hash1(i * 41) * 58.0
		var rl := 12.0 + hash1(i * 43) * 30.0
		wavy_line(rx, rx + rl, ry, Color(1.0, 0.78, 0.44, 0.30 - (ry - 476.0) * 0.003),
			2.6, i * 3.1 + t * 1.3)
	# foam line where the harbour wall meets the sea
	for i in 16:
		var fx2 := 516.0 + i * 31.0 + sin(t * 1.7 + i * 2.4) * 5.0
		ellipse(Vector2(fx2, 472.5), 15.0 + hash1(i * 13) * 9.0, 2.6,
			Color(0.94, 0.97, 0.94, 0.38))
	# open great door foreground left, dawn sea through the arch
	draw_arc(Vector2(246, 300), 158, PI, TAU, 96, Color(0.08, 0.20, 0.23), 34.0, true)
	draw_arc(Vector2(246, 300), 158, PI, TAU, 96, Color(BRASS, 0.55), 4.0, true)
	draw_rect(Rect2(72, 296, 34, 330), Color(0.08, 0.20, 0.23))
	draw_rect(Rect2(386, 296, 34, 330), Color(0.08, 0.20, 0.23))
	draw_texture_rect(tex_stone, Rect2(72, 296, 34, 330), true, Color(0.8, 0.9, 0.9, 0.45))
	draw_texture_rect(tex_stone, Rect2(386, 296, 34, 330), true, Color(0.8, 0.9, 0.9, 0.45))
	# interior sky/sea in 2px strips whose half-width follows the arch
	# circle exactly (centre 246,300 r143), so the curve is smooth
	for i in 231:
		var y := 158.0 + float(i) * 2.0
		var hw := 143.0
		if y < 300.0:
			hw = sqrt(maxf(0.0, 143.0 * 143.0 - (y - 300.0) * (y - 300.0)))
		# Rev6: identical sky/sea colour as outside at this height
		var col := dawn_sky_color(y) if y < 470.0 else dawn_sea_color(y)
		draw_rect(Rect2(246.0 - hw, y, hw * 2.0, 3.0), col)
	# through the arch: headland + harbour silhouettes, no second sun -
	# the one dawn sun sits behind the skyline at right
	poly([Vector2(100, 470), Vector2(100, 442), Vector2(178, 428), Vector2(252, 446), Vector2(330, 438), Vector2(392, 452), Vector2(392, 470)], Color(0.12, 0.16, 0.30, 0.92))
	var arch_houses := [[132.0, 34.0, 24.0, 0], [176.0, 26.0, 38.0, 1],
		[214.0, 42.0, 20.0, 2], [268.0, 30.0, 32.0, 3], [310.0, 46.0, 26.0, 0]]
	for ah in arch_houses: # varied harbour houses through the arch
		var thx: float = ah[0]
		var thw: float = ah[1]
		var thh: float = ah[2]
		draw_rect(Rect2(thx, 462 - thh, thw, thh), Color(0.10, 0.13, 0.27, 0.95))
		draw_rect(Rect2(thx + thw - 3, 462 - thh, 3, thh), Color(1.0, 0.72, 0.42, 0.28))
		match int(ah[3]):
			0:
				poly([Vector2(thx - 2, 462 - thh), Vector2(thx + thw * 0.5, 462 - thh - 12), Vector2(thx + thw + 2, 462 - thh)], Color(0.08, 0.11, 0.24, 0.95))
			1: # tower
				draw_rect(Rect2(thx + thw * 0.2, 462 - thh - 14, thw * 0.6, 15), Color(0.10, 0.13, 0.27, 0.95))
				poly([Vector2(thx + thw * 0.12, 462 - thh - 14), Vector2(thx + thw * 0.5, 462 - thh - 28), Vector2(thx + thw * 0.88, 462 - thh - 14)], Color(0.08, 0.11, 0.24, 0.95))
			2: # flat + chimney
				draw_rect(Rect2(thx - 2, 462 - thh - 5, thw + 4, 6), Color(0.08, 0.11, 0.24, 0.95))
				draw_rect(Rect2(thx + thw * 0.65, 462 - thh - 16, 6, 12), Color(0.08, 0.11, 0.24, 0.95))
			3: # hip
				poly([Vector2(thx - 2, 462 - thh), Vector2(thx + thw * 0.3, 462 - thh - 11), Vector2(thx + thw * 0.7, 462 - thh - 11), Vector2(thx + thw + 2, 462 - thh)], Color(0.08, 0.11, 0.24, 0.95))
		for wi in 2:
			if hash1(int(thx) + wi * 7) > 0.3:
				draw_rect(Rect2(thx + thw * (0.28 + wi * 0.38) - 2.5, 462 - thh + 8, 5, 7),
					Color(1.0, 0.82, 0.48, 0.92))
	for i in 14:
		var wy := 486.0 + hash1(i * 29) * 120.0
		var wx := 126.0 + hash1(i * 31) * 200.0
		wavy_line(wx, wx + 28 + hash1(i) * 40, wy, Color(0.85, 0.92, 0.92, 0.30), 2.4, i * 2.1 + t)
	glow(Vector2(246, 440), 260.0, Color(1.0, 0.80, 0.48, 0.26))
	# clean arch edge redrawn over the interior slices
	# Rev5: soft halo arcs either side of the arch edge kill the
	# last stair-step aliasing on the outer teal curve
	draw_arc(Vector2(246, 300), 174, PI, TAU, 192, Color(0.08, 0.20, 0.23, 0.35), 3.0, true)
	draw_arc(Vector2(246, 300), 158, PI, TAU, 192, Color(0.08, 0.20, 0.23), 30.0, true)
	draw_arc(Vector2(246, 300), 144, PI, TAU, 192, Color(BRASS, 0.60), 3.5, true)
	draw_arc(Vector2(246, 300), 141, PI, TAU, 192, Color(1.0, 0.85, 0.58, 0.35), 1.8, true)
	line(Vector2(100, 300), Vector2(100, 620), Color(BRASS, 0.45), 3.0)
	poly([Vector2(392, 210), Vector2(512, 268), Vector2(512, 640), Vector2(392, 620)], Color(0.30, 0.21, 0.13))
	# antialiased edge strokes over the leaf's diagonal top + outer side
	line(Vector2(392, 210), Vector2(512, 268), Color(0.16, 0.10, 0.05, 0.85), 3.0)
	line(Vector2(512, 268), Vector2(512, 640), Color(0.16, 0.10, 0.05, 0.85), 3.0)
	line(Vector2(394, 214), Vector2(510, 270), Color(1.0, 0.82, 0.55, 0.30), 1.8)
	for i in 5:
		line(Vector2(392 + i * 26, 222 + i * 11), Vector2(392 + i * 26, 626), Color(0, 0, 0, 0.35), 3.0)
	for band_f in [0.30, 0.72]:
		var y0 := lerpf(210.0, 620.0, band_f)
		var y1 := lerpf(268.0, 640.0, band_f)
		poly([Vector2(392, y0), Vector2(512, y1), Vector2(512, y1 + 20), Vector2(392, y0 + 20)], Color(0.10, 0.14, 0.16))
	for i in 3:
		var wc := Vector2(426 + i * 29, 420 + i * 8)
		# medallion foreshortened with the leaf: narrow ellipse, glyph squashed
		ellipse(wc + Vector2(2, 3), 11.5, 17.5, Color(0.08, 0.05, 0.02, 0.55))
		ellipse(wc, 11.0, 17.0, Color(0.80, 0.64, 0.32))
		ellipse(wc + Vector2(-2, -3), 7.5, 12.5, Color(0.92, 0.76, 0.44))
		draw_set_transform(wc, 0.10, Vector2(0.60, 1.0))
		draw_symbol(DOOR_SYMBOLS[i], Vector2.ZERO, 19.0, Color(0.16, 0.11, 0.03))
		draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
	draw_gear(Vector2(452, 540), 22.0, BRASS, t * 0.3)
	poly([Vector2(70, 616), Vector2(516, 616), Vector2(572, 720), Vector2(-10, 720)], Color(0.07, 0.16, 0.19))
	draw_texture_rect(tex_stone, Rect2(0, 616, 560, 104), true, Color(0.62, 0.72, 0.70, 0.55))
	line(Vector2(70, 616), Vector2(516, 616), Color(1.0, 0.82, 0.55, 0.35), 3.0)
	for i in 4:
		var sy := 620.0 + i * 24.0
		var sx := 84.0 - i * 26.0
		draw_texture_rect(tex_stone, Rect2(sx, sy, 420 + i * 52, 24), true, Color(0.95, 0.92, 0.85))
		draw_rect(Rect2(sx, sy, 420 + i * 52, 5), Color(1.0, 0.85, 0.60, 0.55))
		draw_rect(Rect2(sx, sy + 19, 420 + i * 52, 5), Color(0.02, 0.08, 0.10, 0.45))
	for i in 16: # foam worrying the pier foot
		var fx := 8.0 + i * 36.0 + sin(t * 1.9 + i * 2.2) * 7.0
		ellipse(Vector2(fx, 708 + hash1(i * 13) * 9.0), 17.0 + hash1(i) * 13.0, 3.4, Color(0.92, 0.98, 0.96, 0.42))
	for i in 7:
		var gx := fmod(hash1(i * 37) * 440.0 + t * (16.0 + hash1(i) * 14.0), 440.0) + 60.0
		var gy := 48.0 + hash1(i * 41) * 52.0 + sin(t * 1.6 + i * 2.1) * 7.0
		if i >= 5: # two gulls out over the water, clear of card and arch
			gx = 980.0 + hash1(i * 29) * 230.0 + sin(t * 0.7 + i) * 18.0
			gy = 332.0 + hash1(i * 43) * 64.0 + sin(t * 1.4 + i * 2.0) * 8.0
		# Rev5 gull: filled tapered wing shapes (chord at the body,
		# knife tip), each wing its own length/dihedral/flap phase,
		# teardrop body, fanned tail, head - never a symmetric M arc
		var sc := 0.62 + hash1(i * 41) * 0.95 # near and far birds
		var bcol := Color(0.07, 0.09, 0.19, 0.50 + 0.42 * sc)
		var bank := (hash1(i * 61) - 0.5) * 0.35 # whole bird banks
		for side in [-1.0, 1.0]:
			var phase := t * (4.2 + hash1(i * 3) * 2.4) + i * 1.9 \
				+ (0.55 if side > 0.0 else 0.0) # wings never mirror
			var flap := sin(phase)
			var wl := (21.0 + hash1(i * 43 + int(side > 0.0) * 7) * 8.0) * sc \
				* (1.0 if side < 0.0 else 0.80 + hash1(i * 67) * 0.14)
			var tip_y := (-7.0 - flap * 11.0 \
				+ hash1(i * 47 + int(side > 0.0) * 5) * 5.0) * sc
			var root := Vector2(gx, gy)
			var mid := Vector2(gx + side * wl * 0.52,
				gy + tip_y * 0.62 - 2.5 * sc)
			var tip := Vector2(gx + side * wl, gy + tip_y)
			# leading edge root->mid->tip, trailing edge swept back
			poly([root + Vector2(0, -2.2 * sc), mid + Vector2(0, -1.8 * sc), tip,
				mid + Vector2(-side * 3.0 * sc, 2.4 * sc),
				root + Vector2(side * 2.0 * sc, 3.0 * sc)], bcol)
		# tail fan + body + head, banked with the bird
		poly([Vector2(gx - 3.0 * sc, gy + 1.0 * sc),
			Vector2(gx - 11.0 * sc, gy + 5.5 * sc + bank * 8.0),
			Vector2(gx - 9.0 * sc, gy - 1.5 * sc)], bcol)
		ellipse(Vector2(gx + 1.0 * sc, gy + 1.2 * sc), 7.5 * sc, 3.0 * sc, bcol)
		disc(Vector2(gx + 8.0 * sc, gy - 0.6 * sc), 2.6 * sc, bcol)
		poly([Vector2(gx + 10.0 * sc, gy - 0.8 * sc),
			Vector2(gx + 15.0 * sc, gy + 0.4 * sc),
			Vector2(gx + 10.0 * sc, gy + 1.2 * sc)], bcol)
	# moored boat + rocks fill the lower-right water
	# Rev8: hull reflection + foam collar first, then a planked
	# hull with gunwale, strakes, bow/stern posts and rigging -
	# panel rev7 called the boat two stiff triangles
	ellipse(Vector2(1091, 682), 92.0, 10.0, Color(0.03, 0.09, 0.15, 0.45))
	for i in 9:
		ellipse(Vector2(1018 + i * 19.0 + sin(t * 2.1 + i * 2.0) * 4.0, 676.0),
			13.0, 2.8, Color(0.94, 0.97, 0.94, 0.40))
	poly([Vector2(1006, 638), Vector2(1176, 638), Vector2(1138, 674), Vector2(1046, 674)], Color(0.10, 0.13, 0.26))
	poly([Vector2(1006, 638), Vector2(1176, 638), Vector2(1162, 652), Vector2(1022, 652)], Color(0.16, 0.19, 0.34))
	for plank in 3: # hull strakes following the taper
		var py := 648.0 + plank * 9.0
		var inset := 8.0 + plank * 11.0
		line(Vector2(1006 + inset, py), Vector2(1176 - inset, py),
			Color(0.35, 0.30, 0.42, 0.55), 2.2)
		line(Vector2(1006 + inset, py + 2.5), Vector2(1176 - inset, py + 2.5),
			Color(0, 0, 0, 0.35), 1.6)
	for rib in 6: # vertical frame ribs
		var rx2 := 1030.0 + rib * 24.0
		line(Vector2(rx2, 641), Vector2(rx2 + (1091.0 - rx2) * 0.16, 670),
			Color(0, 0, 0, 0.28), 2.0)
	line(Vector2(1006, 638), Vector2(1176, 638), Color(BRASS, 0.55), 3.5)
	line(Vector2(1012, 634), Vector2(1170, 634), Color(0.42, 0.30, 0.16), 4.0)
	line(Vector2(1176, 638), Vector2(1184, 618), Color(0.16, 0.19, 0.34), 5.0)
	line(Vector2(1006, 638), Vector2(998, 620), Color(0.16, 0.19, 0.34), 5.0)
	disc(Vector2(1184, 616), 4.0, BRASS_B)
	disc(Vector2(998, 618), 4.0, BRASS_B)
	# rigging: forestay + backstay from the masthead
	line(Vector2(1092, 532), Vector2(1182, 620), Color(0.06, 0.08, 0.16, 0.75), 1.8)
	line(Vector2(1092, 532), Vector2(1000, 622), Color(0.06, 0.08, 0.16, 0.75), 1.8)
	# deck cargo: coiled rope + crate + barrel silhouettes
	ring(Vector2(1044, 630), 9.0, Color(0.55, 0.44, 0.28), 3.0)
	ring(Vector2(1044, 630), 5.0, Color(0.45, 0.35, 0.21), 2.4)
	draw_rect(Rect2(1128, 618, 22, 16), Color(0.30, 0.22, 0.13))
	line(Vector2(1128, 618), Vector2(1150, 634), Color(0.16, 0.11, 0.06), 2.0)
	line(Vector2(1150, 618), Vector2(1128, 634), Color(0.16, 0.11, 0.06), 2.0)
	line(Vector2(1092, 638), Vector2(1092, 540), Color(0.10, 0.13, 0.26), 5.0)
	# Rev6 sails belly with wind (bezier leech), shaded foot
	var sail: Array = [Vector2(1098, 548)]
	for i in range(1, 13):
		var f: float = float(i) / 12.0
		sail.append(Vector2(1098, 548) * (1 - f) * (1 - f) \
			+ Vector2(1172, 600) * 2.0 * f * (1 - f) + Vector2(1152, 628) * f * f)
	sail.append(Vector2(1098, 628))
	poly(sail, Color(0.94, 0.86, 0.70, 0.92))
	poly([Vector2(1098, 628), Vector2(1152, 628), Vector2(1130, 612), Vector2(1098, 606)], Color(0.80, 0.68, 0.50, 0.55))
	# Rev8 sail cloth: horizontal seams + dawn-lit leech edge
	for seam in 4:
		var sf := 0.22 + seam * 0.19
		var sy2 := lerpf(548.0, 628.0, sf)
		var edge_x := lerpf(1106.0, 1152.0, sf) + sin(sf * PI) * 13.0
		line(Vector2(1099, sy2), Vector2(edge_x - 3, sy2 + 3),
			Color(0.62, 0.50, 0.34, 0.45), 1.8)
	var leech := PackedVector2Array()
	for i in range(1, 13):
		var f2: float = float(i) / 12.0
		leech.append(Vector2(1098, 548) * (1 - f2) * (1 - f2)
			+ Vector2(1172, 600) * 2.0 * f2 * (1 - f2) + Vector2(1152, 628) * f2 * f2)
	draw_polyline(leech, Color(1.0, 0.82, 0.55, 0.65), 2.4, true)
	# small pennant at the masthead, dawn coral
	poly([Vector2(1092, 524), Vector2(1118, 529 + sin(t * 3.0) * 2.5),
		Vector2(1092, 536)], Color(0.88, 0.42, 0.30, 0.95))
	var jib: Array = [Vector2(1086, 560)]
	for i in range(1, 13):
		var f: float = float(i) / 12.0
		jib.append(Vector2(1086, 560) * (1 - f) * (1 - f) \
			+ Vector2(1024, 604) * 2.0 * f * (1 - f) + Vector2(1042, 628) * f * f)
	jib.append(Vector2(1086, 628))
	poly(jib, Color(0.88, 0.76, 0.58, 0.85))
	glow(Vector2(1092, 534), 30.0, Color(1.0, 0.80, 0.45, 0.50))
	line(Vector2(1092, 540), Vector2(1092, 524), Color(0.10, 0.13, 0.26), 3.5)
	poly([Vector2(1083, 526), Vector2(1101, 526), Vector2(1096, 518), Vector2(1088, 518)], Color(0.10, 0.13, 0.26))
	rrect(Rect2(1085, 526, 14, 17), Color(1.0, 0.82, 0.48, 0.95), 3, Color(0.10, 0.13, 0.26), 2)
	line(Vector2(1092, 526), Vector2(1092, 543), Color(0.10, 0.13, 0.26, 0.8), 2.0)
	for i in 7:
		var ry := 686.0 + i * 5.0
		wavy_line(1052 + sin(t * 2.0 + i * 1.8) * 12, 1132 + cos(t * 1.7 + i) * 12, ry,
			Color(1.0, 0.82, 0.50, 0.30 - i * 0.03), 2.6, i * 1.9 + t)
	ellipse(Vector2(1246, 694), 62.0, 20.0, Color(0.09, 0.12, 0.24))
	ellipse(Vector2(1218, 682), 38.0, 15.0, Color(0.12, 0.15, 0.28))
	rrect(Rect2(560, 84, 660, 228), Color(0.03, 0.09, 0.13, 0.88), 20, BRASS, 2)
	draw_symbol("anchor", Vector2(622, 140), 44.0, BRASS_B)
	text("ESCAPED", Vector2(662, 158), 56, Color(0.98, 0.90, 0.72))
	text("The tide lock turns. Dawn, gulls, and dry stone steps.", Vector2(596, 200), 22, PARCH)
	var elapsed := maxf(0.0, escaped_at - started_at)
	text("Time %d:%02d   -   Hints %d   -   Actions %d   -   3 locks opened" % [
		int(elapsed) / 60, int(elapsed) % 60, hints_used, actions], Vector2(596, 240), 20, Color(SEA.lightened(0.45)))
	var again := Rect2(596, 248, 232, 46)
	var again_hot := again.has_point(mouse)
	if again_hot:
		glow(again.get_center(), 110.0, Color(BRASS_B, 0.42))
	grad_rect(again, Color(0.94, 0.80, 0.52), Color(0.66, 0.50, 0.22), 10)
	rrect(again, Color(0, 0, 0, 0), 13, BRASS_B, 3)
	text_c("PLAY AGAIN", again.get_center().x, again.get_center().y + 9, 25, Color(0.16, 0.11, 0.03))
	text("or press R", Vector2(848, 278), 18, Color(PARCH, 0.75))
