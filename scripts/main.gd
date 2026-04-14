extends Control

const SAVE_PATH := "user://tiny_care_save.json"
const DATA_PATH := "res://data/game_data.json"

const NEED_DISPLAY := {
	"hunger": "hungry",
	"boredom": "bored",
	"diaper": "needs a clean diaper",
	"sleep": "sleepy",
}

const GENERIC_HINTS := [
	"Something feels off. Watch for patterns and respond with care.",
	"A little one can only say so much. Try a different caring action.",
	"Close observation helps. A need may be growing quietly.",
]

var game_data: Dictionary = {}
var STAGES: Array[Dictionary] = []
var FEEDING_MODES: Array[Dictionary] = []

var needs := {
	"hunger": 22.0,
	"boredom": 10.0,
	"diaper": 18.0,
	"sleep": 14.0,
	"stress": 8.0,
}
var care_xp := 0
var age_days := 1
var total_time := 0.0
var event_log := "Care log: Your day together begins."
var current_stage_index := 0
var active_event: Dictionary = {}
var active_event_time_left := 0.0
var next_event_timer := 9.0
var time_since_feed_hours := 0.8
var time_since_diaper_hours := 0.7
var time_awake_hours := 0.5
var time_since_play_hours := 1.0
var current_feeding_mode_index := 0
var baby_calm_texture: Texture2D
var baby_fussy_texture: Texture2D
var baby_crying_texture: Texture2D

@onready var title_label: Label = $Margin/RootColumn/HeaderPanel/HeaderPadding/HeaderRow/TitleBlock/TitleLabel
@onready var subtitle_label: Label = $Margin/RootColumn/HeaderPanel/HeaderPadding/HeaderRow/TitleBlock/SubtitleLabel
@onready var stage_badge: Label = $Margin/RootColumn/HeaderPanel/HeaderPadding/HeaderRow/StageBadge
@onready var day_label: Label = $Margin/RootColumn/HeaderPanel/HeaderPadding/HeaderRow/ClockBlock/DayLabel
@onready var clock_label: Label = $Margin/RootColumn/HeaderPanel/HeaderPadding/HeaderRow/ClockBlock/ClockLabel
@onready var baby_sprite: TextureRect = $Margin/RootColumn/BodyRow/BabyPanel/BabyPadding/BabyColumn/BabySprite
@onready var baby_face: Label = $Margin/RootColumn/BodyRow/BabyPanel/BabyPadding/BabyColumn/BabyFace
@onready var mood_label: Label = $Margin/RootColumn/BodyRow/BabyPanel/BabyPadding/BabyColumn/MoodLabel
@onready var hint_label: Label = $Margin/RootColumn/BodyRow/BabyPanel/BabyPadding/BabyColumn/HintLabel
@onready var cause_label: Label = $Margin/RootColumn/BodyRow/BabyPanel/BabyPadding/BabyColumn/CauseLabel
@onready var xp_label: Label = $Margin/RootColumn/BodyRow/StatsPanel/StatsPadding/StatsColumn/XPLabel
@onready var age_label: Label = $Margin/RootColumn/BodyRow/StatsPanel/StatsPadding/StatsColumn/AgeLabel
@onready var progress_label: Label = $Margin/RootColumn/BodyRow/StatsPanel/StatsPadding/StatsColumn/ProgressLabel
@onready var feeding_mode_label: Label = $Margin/RootColumn/BodyRow/StatsPanel/StatsPadding/StatsColumn/FeedingModeLabel
@onready var stage_progress_label: Label = $Margin/RootColumn/BodyRow/StatsPanel/StatsPadding/StatsColumn/StageProgressLabel
@onready var stage_progress_bar: ProgressBar = $Margin/RootColumn/BodyRow/StatsPanel/StatsPadding/StatsColumn/StageProgressBar
@onready var calendar_label: Label = $Margin/RootColumn/BodyRow/StatsPanel/StatsPadding/StatsColumn/CalendarLabel
@onready var log_label: Label = $Margin/RootColumn/LogPanel/LogPadding/LogLabel
@onready var feed_button: Button = $Margin/RootColumn/BodyRow/BabyPanel/BabyPadding/BabyColumn/ActionRow/FeedButton
@onready var play_button: Button = $Margin/RootColumn/BodyRow/BabyPanel/BabyPadding/BabyColumn/ActionRow/PlayButton
@onready var change_button: Button = $Margin/RootColumn/BodyRow/BabyPanel/BabyPadding/BabyColumn/ActionRow/ChangeButton
@onready var sleep_button: Button = $Margin/RootColumn/BodyRow/BabyPanel/BabyPadding/BabyColumn/ActionRow/SleepButton
@onready var soothe_button: Button = $Margin/RootColumn/BodyRow/BabyPanel/BabyPadding/BabyColumn/ActionRow/SootheButton
@onready var observe_button: Button = $Margin/RootColumn/BodyRow/BabyPanel/BabyPadding/BabyColumn/ActionRow/ObserveButton
@onready var bath_button: Button = $Margin/RootColumn/BodyRow/BabyPanel/BabyPadding/BabyColumn/ActionRow/BathButton
@onready var outing_button: Button = $Margin/RootColumn/BodyRow/BabyPanel/BabyPadding/BabyColumn/ActionRow/OutingButton
@onready var feeding_mode_button: Button = $Margin/RootColumn/BodyRow/BabyPanel/BabyPadding/BabyColumn/ActionRow/FeedingModeButton
@onready var save_button: Button = $Margin/RootColumn/FooterRow/SaveButton
@onready var load_button: Button = $Margin/RootColumn/FooterRow/LoadButton

@onready var need_bars := {
	"hunger": $Margin/RootColumn/BodyRow/StatsPanel/StatsPadding/StatsColumn/NeedBars/HungerBar,
	"boredom": $Margin/RootColumn/BodyRow/StatsPanel/StatsPadding/StatsColumn/NeedBars/FunBar,
	"diaper": $Margin/RootColumn/BodyRow/StatsPanel/StatsPadding/StatsColumn/NeedBars/DiaperBar,
	"sleep": $Margin/RootColumn/BodyRow/StatsPanel/StatsPadding/StatsColumn/NeedBars/SleepBar,
	"stress": $Margin/RootColumn/BodyRow/StatsPanel/StatsPadding/StatsColumn/NeedBars/StressBar,
}

func _ready() -> void:
	randomize()
	_load_game_data()
	_build_baby_textures()
	_wire_buttons()
	_apply_cute_theme()
	_try_autoload_save()
	_update_stage()
	_refresh_ui()


func _process(delta: float) -> void:
	total_time += delta
	_update_age()
	_update_stage()
	_tick_needs(delta)
	_refresh_ui()


func _wire_buttons() -> void:
	feed_button.pressed.connect(func() -> void: _perform_action("feed"))
	play_button.pressed.connect(func() -> void: _perform_action("play"))
	change_button.pressed.connect(func() -> void: _perform_action("change"))
	sleep_button.pressed.connect(func() -> void: _perform_action("sleep"))
	soothe_button.pressed.connect(func() -> void: _perform_action("soothe"))
	observe_button.pressed.connect(func() -> void: _perform_action("observe"))
	bath_button.pressed.connect(func() -> void: _perform_action("bath"))
	outing_button.pressed.connect(func() -> void: _perform_action("outing"))
	feeding_mode_button.pressed.connect(_cycle_feeding_mode)
	save_button.pressed.connect(_save_game)
	load_button.pressed.connect(_load_game)


func _apply_cute_theme() -> void:
	var title_settings := LabelSettings.new()
	title_settings.font_size = 34
	title_settings.font_color = Color("7c508f")
	title_label.label_settings = title_settings

	var subtitle_settings := LabelSettings.new()
	subtitle_settings.font_size = 16
	subtitle_settings.font_color = Color("806d8d")
	subtitle_label.label_settings = subtitle_settings

	var face_settings := LabelSettings.new()
	face_settings.font_size = 54
	face_settings.font_color = Color("8f5f7d")
	baby_face.label_settings = face_settings

	var badge_settings := LabelSettings.new()
	badge_settings.font_size = 18
	badge_settings.font_color = Color("8f5f7d")
	stage_badge.label_settings = badge_settings
	day_label.label_settings = badge_settings
	clock_label.label_settings = badge_settings

	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = Color("fffaf0")
	panel_style.corner_radius_top_left = 24
	panel_style.corner_radius_top_right = 24
	panel_style.corner_radius_bottom_right = 24
	panel_style.corner_radius_bottom_left = 24
	panel_style.border_width_left = 2
	panel_style.border_width_top = 2
	panel_style.border_width_right = 2
	panel_style.border_width_bottom = 2
	panel_style.border_color = Color("f5bfd8")
	panel_style.shadow_color = Color(0.7, 0.5, 0.7, 0.12)
	panel_style.shadow_size = 8

	for panel_path in [
		$Margin/RootColumn/HeaderPanel,
		$Margin/RootColumn/BodyRow/BabyPanel,
		$Margin/RootColumn/BodyRow/StatsPanel,
		$Margin/RootColumn/LogPanel,
	]:
		panel_path.add_theme_stylebox_override("panel", panel_style)

	var button_style := StyleBoxFlat.new()
	button_style.bg_color = Color("ffd8e8")
	button_style.corner_radius_top_left = 16
	button_style.corner_radius_top_right = 16
	button_style.corner_radius_bottom_right = 16
	button_style.corner_radius_bottom_left = 16
	button_style.border_color = Color("f59cbf")
	button_style.border_width_left = 2
	button_style.border_width_top = 2
	button_style.border_width_right = 2
	button_style.border_width_bottom = 2

	var button_hover: StyleBoxFlat = button_style.duplicate()
	button_hover.bg_color = Color("ffe8b5")

	for button in [feed_button, play_button, change_button, sleep_button, soothe_button, observe_button, bath_button, outing_button, feeding_mode_button]:
		button.add_theme_stylebox_override("normal", button_style)
		button.add_theme_stylebox_override("hover", button_hover)
		button.add_theme_color_override("font_color", Color("7b4863"))
		button.custom_minimum_size = Vector2(0, 42)

	for button in [save_button, load_button]:
		button.add_theme_stylebox_override("normal", button_style)
		button.add_theme_stylebox_override("hover", button_hover)
		button.add_theme_color_override("font_color", Color("7b4863"))
		button.custom_minimum_size = Vector2(110, 42)


func _tick_needs(delta: float) -> void:
	var stage: Dictionary = _get_current_stage()
	var routine: Dictionary = stage["routine"]
	var growth: Dictionary = stage["need_growth"]
	var feeding_mode: Dictionary = _get_current_feeding_mode()
	var hours_delta: float = _game_hours_from_delta(delta)
	var feed_interval: float = float(routine["feed_interval_hours"]) * float(feeding_mode.get("feed_interval_modifier", 1.0))

	time_since_feed_hours += hours_delta
	time_since_diaper_hours += hours_delta
	time_awake_hours += hours_delta
	time_since_play_hours += hours_delta

	needs["hunger"] = clamp((time_since_feed_hours / feed_interval) * float(growth["hunger_rate"]), 0.0, 100.0)
	needs["diaper"] = clamp((time_since_diaper_hours / float(routine["diaper_interval_hours"])) * float(growth["diaper_rate"]), 0.0, 100.0)
	needs["sleep"] = clamp((time_awake_hours / float(routine["wake_window_hours"])) * float(growth["sleep_rate"]), 0.0, 100.0)
	needs["boredom"] = clamp((time_since_play_hours / float(routine["play_interval_hours"])) * float(growth["boredom_rate"]), 0.0, 100.0)

	var stress_gain := 0.0
	for need in ["hunger", "diaper", "sleep", "boredom"]:
		var level: float = float(needs[need])
		if level > 55.0:
			var overflow := (level - 55.0) / 45.0
			stress_gain += overflow * _stress_bias_for_need(need, stage) * 7.0 * delta

	_tick_active_event(stage, delta)
	if not active_event.is_empty():
		stress_gain += float(active_event["stress_rate"]) * delta

	needs["stress"] = clamp(needs["stress"] + stress_gain, 0.0, 100.0)

	if stress_gain < 0.01 and needs["stress"] > 0.0:
		needs["stress"] = max(needs["stress"] - 0.8 * delta, 0.0)


func _perform_action(action: String) -> void:
	match action:
		"feed":
			var feeding_mode: Dictionary = _get_current_feeding_mode()
			time_since_feed_hours = max(time_since_feed_hours - 2.8, 0.0)
			_adjust_need("hunger", -35.0)
			_adjust_need("stress", -4.0 - float(feeding_mode.get("stress_relief_bonus", 0.0)))
			_resolve_event_for_action("feed", "A good meal eased the hidden tension.")
			_gain_xp(10 + int(feeding_mode.get("xp_bonus", 0)), "You offered a warm meal right on time.")
		"play":
			time_since_play_hours = max(time_since_play_hours - 3.0, 0.0)
			time_awake_hours += 0.4
			_adjust_need("boredom", -32.0)
			_adjust_need("stress", -3.0)
			_adjust_need("sleep", 8.0)
			_resolve_event_for_action("play", "Shared play helped release bottled-up feelings.")
			_gain_xp(10, "Playtime brought out a tiny laugh.")
		"change":
			time_since_diaper_hours = 0.0
			_adjust_need("diaper", -45.0)
			_adjust_need("stress", -5.0)
			_resolve_event_for_action("change", "Cleanup fixed a discomfort your child couldn't explain.")
			_gain_xp(12, "Fresh and comfy again.")
		"sleep":
			time_awake_hours = 0.0
			_adjust_need("sleep", -45.0)
			_adjust_need("stress", -6.0)
			time_since_feed_hours += 0.8
			_adjust_need("hunger", 8.0)
			_resolve_event_for_action("sleep", "Rest made a hidden problem melt away.")
			_gain_xp(12, "A gentle nap helped your child reset.")
		"soothe":
			_adjust_need("stress", -12.0)
			_resolve_event_for_action("soothe", "Your calm reassurance helped with a deeper stress.")
			_gain_xp(8, "You stayed close and helped the mood settle.")
		"observe":
			_gain_xp(4, "You watched carefully and learned a bit more.")
			event_log = "Care log: Observation helps you read subtle signals."
		"bath":
			_adjust_need("stress", -8.0)
			_adjust_need("diaper", -10.0)
			time_awake_hours += 0.2
			_resolve_event_for_action("bath", "A warm bath helped your baby relax.")
			_gain_xp(9, "Bath time washed away some of the day's fussiness.")
		"outing":
			_adjust_need("stress", -6.0)
			_adjust_need("boredom", -18.0)
			_adjust_need("sleep", 10.0)
			time_since_play_hours = max(time_since_play_hours - 1.8, 0.0)
			time_awake_hours += 0.5
			_resolve_event_for_action("outing", "Fresh air and a short outing reset the mood.")
			_gain_xp(9, "A gentle outing brought new sights and a calmer mood.")

	_refresh_ui()


func _adjust_need(need: String, amount: float) -> void:
	needs[need] = clamp(needs[need] + amount, 0.0, 100.0)


func _gain_xp(amount: int, message: String) -> void:
	care_xp += amount
	event_log = "Care log: %s" % message


func _update_age() -> void:
	age_days = min(int(total_time / _game_day_seconds()) + 1, _target_days())


func _update_stage() -> void:
	for i in range(STAGES.size()):
		var stage: Dictionary = STAGES[i]
		if age_days >= int(stage["day_start"]) and age_days <= int(stage["day_end"]):
			current_stage_index = i
			return
	current_stage_index = max(STAGES.size() - 1, 0)


func _refresh_ui() -> void:
	var stage: Dictionary = _get_current_stage()
	stage_badge.text = "Stage: %s" % stage["name"]
	xp_label.text = "Care XP: %d" % care_xp
	age_label.text = "Age: Day %d" % age_days
	progress_label.text = _build_progress_text()
	feeding_mode_label.text = "Feeding mode: %s" % String(_get_current_feeding_mode().get("name", "Breastfeeding"))
	feeding_mode_button.text = "Feed: %s" % _build_short_feeding_mode_name()
	day_label.text = "Day %d" % age_days
	clock_label.text = _format_clock_time()
	calendar_label.text = _build_calendar_text()
	stage_progress_label.text = _build_stage_progress_label()
	stage_progress_bar.value = _get_stage_progress_percent()

	for need_name in need_bars.keys():
		var bar: ProgressBar = need_bars[need_name]
		bar.value = needs[need_name]

	mood_label.text = _build_mood_text(stage)
	hint_label.text = _build_hint_text(stage)
	cause_label.text = _build_cause_text()
	baby_face.text = _current_face()
	_update_baby_sprite()
	log_label.text = event_log
	_update_action_visibility(stage)


func _build_mood_text(stage: Dictionary) -> String:
	var top_need: String = _get_top_need()
	if needs["stress"] > 70.0:
		return "Your child is overwhelmed and needs comfort soon."
	if needs[top_need] < 35.0 and active_event.is_empty():
		return "Your child feels calm and cozy. Focus: %s" % String(stage["care_focus"])
	return "Your child seems %s." % NEED_DISPLAY[top_need]


func _build_hint_text(stage: Dictionary) -> String:
	var stage_name: String = String(stage["name"])
	if care_xp >= 80:
		var top_need: String = _get_top_need()
		if not active_event.is_empty():
			return "Hint: This looks like a %s." % String(active_event["hint"])
		return "Hint: Your %s may be %s." % [stage_name.to_lower(), NEED_DISPLAY[top_need]]
	if care_xp >= 30:
		return "Hint: A routine need is rising. Observe and try what fits best."
	var hint_index := int(total_time / 8.0) % GENERIC_HINTS.size()
	return "Hint: %s" % GENERIC_HINTS[hint_index]


func _build_cause_text() -> String:
	if active_event.is_empty():
		return "Cause: No hidden issue right now. Daily care is enough."
	if care_xp >= 120:
		return "Cause: %s" % String(active_event["label"])
	if care_xp >= 50:
		return "Cause: There is a hidden %s active." % String(active_event["hint"])
	return "Cause: Something extra is causing stress, but you need more experience to read it."


func _build_progress_text() -> String:
	if care_xp < 30:
		return "Next hint unlock: 30 XP"
	if care_xp < 50:
		return "Next cause clue unlock: 50 XP"
	if care_xp < 80:
		return "Next direct hint unlock: 80 XP"
	if care_xp < 120:
		return "Full cause reveal unlock: 120 XP"
	return "All hint levels unlocked"


func _build_short_feeding_mode_name() -> String:
	var mode_name: String = String(_get_current_feeding_mode().get("name", "Breastfeeding"))
	if mode_name == "Breastfeeding":
		return "Breast"
	if mode_name == "Mixed Feeding":
		return "Mixed"
	return "Formula"


func _build_stage_progress_label() -> String:
	var stage_index: int = current_stage_index
	var current_stage: Dictionary = STAGES[stage_index]
	if stage_index >= STAGES.size() - 1:
		return "100-day journey: Final stage reached"
	var next_stage: Dictionary = STAGES[stage_index + 1]
	return "100-day journey: %s -> %s" % [String(current_stage["name"]), String(next_stage["name"])]


func _get_stage_progress_percent() -> float:
	var stage_index: int = current_stage_index
	var current_stage: Dictionary = STAGES[stage_index]
	var current_day: float = float(current_stage["day_start"])
	if stage_index >= STAGES.size() - 1:
		return clamp((float(age_days) / float(_target_days())) * 100.0, 0.0, 100.0)
	var next_stage: Dictionary = STAGES[stage_index + 1]
	var target_day: float = float(next_stage["day_start"])
	if target_day <= current_day:
		return 100.0
	return clamp(((float(age_days) - current_day) / (target_day - current_day)) * 100.0, 0.0, 100.0)


func _build_calendar_text() -> String:
	var week: int = int((age_days - 1) / 7) + 1
	var weekday: int = int((age_days - 1) % 7) + 1
	return "Calendar: Week %d, Day %d of the first 100 days" % [week, weekday]


func _format_clock_time() -> String:
	var minutes_total: int = int(fmod(total_time * (1440.0 / _game_day_seconds()), 1440.0))
	var hours: int = minutes_total / 60
	var minutes: int = minutes_total % 60
	return "%02d:%02d" % [hours, minutes]


func _current_face() -> String:
	if needs["stress"] > 75.0:
		return "(;_;)"
	if needs["stress"] > 45.0:
		return "(>_<)"
	if needs["boredom"] > 65.0:
		return "(-_-)"
	return "(^-^)"


func _build_baby_textures() -> void:
	baby_calm_texture = _create_baby_texture(Color("fff7fb"), Color("ffe3a8"), Color("654c73"), Color("ffb6c9"), 0)
	baby_fussy_texture = _create_baby_texture(Color("fff7fb"), Color("ffe3a8"), Color("654c73"), Color("ffb6c9"), 1)
	baby_crying_texture = _create_baby_texture(Color("fff7fb"), Color("ffe3a8"), Color("654c73"), Color("ffb6c9"), 2)


func _create_baby_texture(bg: Color, face: Color, line: Color, blush: Color, mood: int) -> Texture2D:
	var image: Image = Image.create(220, 220, false, Image.FORMAT_RGBA8)
	image.fill(bg)

	_fill_circle(image, Vector2i(110, 115), 74, face)
	_fill_circle(image, Vector2i(61, 132), 12, blush)
	_fill_circle(image, Vector2i(159, 132), 12, blush)
	_draw_arc_line(image, Vector2i(110, 68), 46, 3.5, 5.8, Color("ff9cbc"), 5)

	match mood:
		0:
			_fill_circle(image, Vector2i(78, 103), 10, line)
			_fill_circle(image, Vector2i(142, 103), 10, line)
			_draw_arc_line(image, Vector2i(110, 140), 30, 0.2, 2.9, line, 4)
		1:
			_fill_circle(image, Vector2i(78, 103), 9, line)
			_fill_circle(image, Vector2i(142, 103), 9, line)
			_draw_line(image, Vector2i(68, 90), Vector2i(92, 98), line, 4)
			_draw_line(image, Vector2i(128, 98), Vector2i(152, 90), line, 4)
			_draw_arc_line(image, Vector2i(110, 166), 24, 3.4, 6.0, line, 4)
		2:
			_draw_arc_line(image, Vector2i(78, 108), 12, 3.2, 6.2, line, 4)
			_draw_arc_line(image, Vector2i(142, 108), 12, 3.2, 6.2, line, 4)
			_draw_arc_line(image, Vector2i(110, 170), 27, 3.4, 6.0, line, 4)
			_draw_line(image, Vector2i(69, 114), Vector2i(64, 158), Color("7ec8ff"), 5)
			_draw_line(image, Vector2i(151, 114), Vector2i(156, 158), Color("7ec8ff"), 5)

	return ImageTexture.create_from_image(image)


func _fill_circle(image: Image, center: Vector2i, radius: int, color: Color) -> void:
	for y in range(center.y - radius, center.y + radius + 1):
		for x in range(center.x - radius, center.x + radius + 1):
			if x < 0 or y < 0 or x >= image.get_width() or y >= image.get_height():
				continue
			var dx: int = x - center.x
			var dy: int = y - center.y
			if dx * dx + dy * dy <= radius * radius:
				image.set_pixel(x, y, color)


func _draw_line(image: Image, from: Vector2i, to: Vector2i, color: Color, thickness: int) -> void:
	var steps: int = maxi(absi(to.x - from.x), absi(to.y - from.y))
	if steps <= 0:
		_fill_circle(image, from, thickness, color)
		return
	for i in range(steps + 1):
		var t: float = float(i) / float(steps)
		var px: int = int(round(lerpf(float(from.x), float(to.x), t)))
		var py: int = int(round(lerpf(float(from.y), float(to.y), t)))
		_fill_circle(image, Vector2i(px, py), thickness, color)


func _draw_arc_line(image: Image, center: Vector2i, radius: int, start_angle: float, end_angle: float, color: Color, thickness: int) -> void:
	var prev_point := Vector2i(
		int(round(center.x + cos(start_angle) * radius)),
		int(round(center.y + sin(start_angle) * radius))
	)
	var segments := 48
	for i in range(1, segments + 1):
		var t: float = float(i) / float(segments)
		var angle: float = lerpf(start_angle, end_angle, t)
		var point := Vector2i(
			int(round(center.x + cos(angle) * radius)),
			int(round(center.y + sin(angle) * radius))
		)
		_draw_line(image, prev_point, point, color, thickness)
		prev_point = point


func _update_baby_sprite() -> void:
	var stress: float = needs["stress"]
	var texture: Texture2D = baby_calm_texture
	if stress > 70.0:
		texture = baby_crying_texture
	elif stress > 35.0 or needs["boredom"] > 60.0:
		texture = baby_fussy_texture

	baby_sprite.texture = texture

	var bob: float = sin(total_time * 2.2) * 8.0
	var squeeze: float = 1.0 + sin(total_time * 3.4) * 0.03
	baby_sprite.position.y = bob
	baby_sprite.scale = Vector2(squeeze, 1.0 / max(squeeze, 0.85))
	if not active_event.is_empty():
		baby_sprite.rotation = sin(total_time * 5.0) * 0.03
	else:
		baby_sprite.rotation = sin(total_time * 1.5) * 0.01


func _get_top_need() -> String:
	var stage_needs: Array = ["hunger", "diaper", "sleep", "boredom"]
	var top_need: String = String(stage_needs[0])
	var top_value: float = float(needs[top_need])
	for need in stage_needs:
		if float(needs[need]) > top_value:
			top_need = need
			top_value = float(needs[need])
	return top_need


func _update_action_visibility(stage: Dictionary) -> void:
	var routine: Dictionary = stage["routine"]
	play_button.disabled = float(routine["play_interval_hours"]) >= 7.0 and age_days <= 30
	change_button.disabled = false
	bath_button.disabled = age_days < 7
	outing_button.disabled = age_days < 30


func _get_current_stage() -> Dictionary:
	if STAGES.is_empty():
		return {
			"name": "Loading",
			"care_focus": "Preparing data.",
			"routine": {"play_interval_hours": 8.0},
			"need_growth": {},
			"events": []
		}
	return STAGES[current_stage_index]


func _tick_active_event(stage: Dictionary, delta: float) -> void:
	if not active_event.is_empty():
		active_event_time_left -= delta
		if active_event_time_left <= 0.0:
			event_log = "Care log: A hidden stress passed with time, but it was a rough moment."
			active_event = {}
			active_event_time_left = 0.0
			next_event_timer = randf_range(10.0, 18.0)
		return

	next_event_timer -= delta
	if next_event_timer > 0.0:
		return

	var event_pool: Array = Array(stage["events"])
	if event_pool.is_empty():
		next_event_timer = randf_range(10.0, 18.0)
		return

	active_event = _pick_weighted_event(event_pool)
	active_event_time_left = _seconds_from_hours(float(active_event["duration_hours"]))
	next_event_timer = randf_range(16.0, 24.0)
	event_log = "Care log: Your child picked up a new hidden stress."


func _resolve_event_for_action(action: String, success_message: String) -> void:
	if active_event.is_empty():
		return
	if String(active_event["action"]) != action:
		return

	_adjust_need("stress", -10.0)
	care_xp += 14
	event_log = "Care log: %s" % success_message
	active_event = {}
	active_event_time_left = 0.0
	next_event_timer = randf_range(14.0, 22.0)


func _stress_bias_for_need(need: String, stage: Dictionary) -> float:
	var routine: Dictionary = stage["routine"]
	match need:
		"hunger":
			return 1.15
		"diaper":
			return 1.2
		"sleep":
			return 1.25
		"boredom":
			if float(routine["play_interval_hours"]) >= 7.0:
				return 0.3
			return 0.8
	return 1.0


func _load_game_data() -> void:
	var file: FileAccess = FileAccess.open(DATA_PATH, FileAccess.READ)
	if file == null:
		push_error("Could not open game data at %s" % DATA_PATH)
		return
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	file.close()
	if typeof(parsed) != TYPE_DICTIONARY:
		push_error("Game data is invalid.")
		return
	game_data = parsed
	STAGES.clear()
	var raw_stages: Array = Array(game_data.get("stages", []))
	for stage_data in raw_stages:
		if typeof(stage_data) == TYPE_DICTIONARY:
			STAGES.append(Dictionary(stage_data))
	FEEDING_MODES.clear()
	var raw_feeding_modes: Array = Array(game_data.get("feeding_modes", []))
	for feeding_mode in raw_feeding_modes:
		if typeof(feeding_mode) == TYPE_DICTIONARY:
			FEEDING_MODES.append(Dictionary(feeding_mode))


func _pick_weighted_event(event_pool: Array) -> Dictionary:
	var total_weight := 0
	for event_data in event_pool:
		total_weight += int(event_data.get("weight", 1))
	if total_weight <= 0:
		return Dictionary(event_pool[0]).duplicate()

	var roll: int = randi() % total_weight
	var cursor := 0
	for event_data in event_pool:
		cursor += int(event_data.get("weight", 1))
		if roll < cursor:
			return Dictionary(event_data).duplicate()
	return Dictionary(event_pool[0]).duplicate()


func _get_current_feeding_mode() -> Dictionary:
	if FEEDING_MODES.is_empty():
		return {"name": "Breastfeeding", "feed_interval_modifier": 1.0, "stress_relief_bonus": 0.0, "xp_bonus": 0}
	current_feeding_mode_index = clamp(current_feeding_mode_index, 0, FEEDING_MODES.size() - 1)
	return FEEDING_MODES[current_feeding_mode_index]


func _cycle_feeding_mode() -> void:
	if FEEDING_MODES.is_empty():
		return
	current_feeding_mode_index = (current_feeding_mode_index + 1) % FEEDING_MODES.size()
	event_log = "Care log: Feeding mode changed to %s." % String(_get_current_feeding_mode().get("name", "Breastfeeding"))
	_refresh_ui()


func _game_day_seconds() -> float:
	var simulation: Dictionary = game_data.get("simulation", {})
	return float(simulation.get("game_day_seconds", 45.0))


func _target_days() -> int:
	var simulation: Dictionary = game_data.get("simulation", {})
	return int(simulation.get("target_days", 100))


func _game_hours_from_delta(delta: float) -> float:
	return delta * (24.0 / _game_day_seconds())


func _seconds_from_hours(hours: float) -> float:
	return hours * (_game_day_seconds() / 24.0)


func _save_game() -> void:
	var save_data := {
		"needs": needs,
		"care_xp": care_xp,
		"age_days": age_days,
		"total_time": total_time,
		"event_log": event_log,
		"current_stage_index": current_stage_index,
		"active_event": active_event,
		"active_event_time_left": active_event_time_left,
		"next_event_timer": next_event_timer,
		"current_feeding_mode_index": current_feeding_mode_index,
		"time_since_feed_hours": time_since_feed_hours,
		"time_since_diaper_hours": time_since_diaper_hours,
		"time_awake_hours": time_awake_hours,
		"time_since_play_hours": time_since_play_hours,
	}
	var file: FileAccess = FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file == null:
		event_log = "Care log: Save failed."
		return
	file.store_string(JSON.stringify(save_data))
	file.close()
	event_log = "Care log: Progress saved safely."
	_refresh_ui()


func _load_game() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		event_log = "Care log: No saved data yet."
		_refresh_ui()
		return

	var file: FileAccess = FileAccess.open(SAVE_PATH, FileAccess.READ)
	if file == null:
		event_log = "Care log: Save file could not be opened."
		_refresh_ui()
		return

	var parsed: Variant = JSON.parse_string(file.get_as_text())
	file.close()
	if typeof(parsed) != TYPE_DICTIONARY:
		event_log = "Care log: Save data was damaged."
		_refresh_ui()
		return

	var save_data: Dictionary = parsed
	if save_data.has("needs"):
		needs = save_data["needs"]
	if save_data.has("care_xp"):
		care_xp = int(save_data["care_xp"])
	if save_data.has("age_days"):
		age_days = int(save_data["age_days"])
	if save_data.has("total_time"):
		total_time = float(save_data["total_time"])
	if save_data.has("event_log"):
		event_log = String(save_data["event_log"])
	if save_data.has("current_stage_index"):
		current_stage_index = int(save_data["current_stage_index"])
	if save_data.has("active_event"):
		active_event = save_data["active_event"]
	if save_data.has("active_event_time_left"):
		active_event_time_left = float(save_data["active_event_time_left"])
	if save_data.has("next_event_timer"):
		next_event_timer = float(save_data["next_event_timer"])
	if save_data.has("current_feeding_mode_index"):
		current_feeding_mode_index = int(save_data["current_feeding_mode_index"])
	if save_data.has("time_since_feed_hours"):
		time_since_feed_hours = float(save_data["time_since_feed_hours"])
	if save_data.has("time_since_diaper_hours"):
		time_since_diaper_hours = float(save_data["time_since_diaper_hours"])
	if save_data.has("time_awake_hours"):
		time_awake_hours = float(save_data["time_awake_hours"])
	if save_data.has("time_since_play_hours"):
		time_since_play_hours = float(save_data["time_since_play_hours"])

	_update_stage()
	event_log = "Care log: Saved progress loaded."
	_refresh_ui()


func _try_autoload_save() -> void:
	if FileAccess.file_exists(SAVE_PATH):
		_load_game()
