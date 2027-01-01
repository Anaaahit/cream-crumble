extends Control

const Shift := preload("res://orders.gd")
const Regulars := preload("res://regulars.gd")
const SaveGame := preload("res://save_game.gd")
const MusicLibrary := preload("res://music_library.gd")
const MAX_SCOOPS := 3
const STARTING_CASH := 2000
const STARTING_FLAVORS := ["Chocolate", "Vanilla", "Strawberry", "Pistachio"]
const FLAVOR_PRICES := {"Blueberry": 2500, "Mango": 3500}
const BASE_COSTS := {"Waffle cone": 500, "Cup": 300}
const SCOOP_COST := 600
const TOPPING_COST := 200
const UNDO_COST := 100
const TOPPING_TIP := 100
const FREEZER_REPAIR_COST := 800
const FREEZER_SERVICE_INTERVAL := 3
const LANGUAGE_CODES := ["en", "ru", "es"]
const LANGUAGE_NAMES := ["English", "Русский", "Español"]
const MUSIC_BUS := &"Music"
const SOUND_BUS := &"Sound"
const ORDER_PROFIT := 400
const MOOD_GRACE_SECONDS := 8.0
const MOOD_LOSS_PER_SECOND := 1.5
const MIN_WAITING_MOOD := 25
const ASK_AGAIN_MOOD_LOSS := 5
const DIALOGUE_LETTERS_PER_SECOND := 44.0
const REACTION_DURATION_MS := 3500
const HEATWAVE_REACTION_MS := 1900
const RAIN_OPENING_DELAY := 6.0
const RAIN_ARRIVAL_DELAY := 11.0
const SCHOOL_ARRIVAL_DELAY := 4.0
const SCHOOL_GROUP_SIZE := 3
const SCHOOL_STUDENTS := ["c7bcf", "c8bcm", "c12bfme", "c13bm", "c15bfari"]
const OPENING_TIME_MINUTES := 10 * 60
const CLOSING_TIME_MINUTES := 19 * 60
const SHIFT_DURATION_SECONDS := 240.0
const SHIFT_AUTOSAVE_INTERVAL_MS := 2000

enum Stage { MENU, SETTINGS, STORE, ORDER, PREP, REACTION, SUMMARY, WAITING }
enum DayEvent { NORMAL, HEATWAVE, RAIN, SCHOOL }

const DAY_EVENTS: Array[DayEvent] = [
	DayEvent.NORMAL, DayEvent.HEATWAVE, DayEvent.NORMAL, DayEvent.RAIN, DayEvent.NORMAL, DayEvent.SCHOOL,
]
const EVENT_DESCRIPTIONS := {
	DayEvent.HEATWAVE: ["Heatwave", "Customers arrive faster"],
	DayEvent.RAIN: ["Rainy day", "Fewer customers are out"],
	DayEvent.SCHOOL: ["School event", "Students are visiting in groups"],
}

@export var music_tracks: Array[AudioStream] = []

var stage: Stage = Stage.MENU
var order_index := -1
var customer_index := -1
var story_chapter := -1
var upcoming_customers: Array[int] = []
var upcoming_orders: Array[int] = []
var school_group: Array[int] = []
var cash_cents := STARTING_CASH
var displayed_cash_cents := STARTING_CASH
var paused_stage: Stage = Stage.MENU
var paused_at_ms := -1
var pause_settings_open := false
var order_open := false
var reaction_deadline_ms := 0
var order_clarified := false
var dialogue_pages: Array[String] = []
var dialogue_page := 0
var dialogue_line := ""
var customer_mood := 100
var prep_start_mood := 100
var prep_seconds := 0.0
var shift_number := 0
var shift_started_ms := 0
var next_shift_autosave_ms := 0
var shift_seconds := 0.0
var next_arrival_time := 0.0
var displayed_clock_minutes := -1
var shift_customers_served := 0
var shift_payments := 0
var shift_refunds := 0
var shift_ingredient_cost := 0
var shift_undo_fees := 0
var shift_tips := 0
var shift_rent := 0
var shift_correct_orders := 0
var shift_mood_total := 0
var shop_orders_served := 0
var shop_mood_total := 0
var music_track_index := 0
var dragging_music_position := false
var paused_music_seek := -1.0
var music_status := ""
var saved_data: Dictionary = {}
var unlocked_flavors: Array[String] = []
var unlocked_toppings: Array[String] = []
var upgrades: Dictionary = {}
var furniture: Dictionary = {}
var relationships: Dictionary = {}
var settings: Dictionary = {
	"fullscreen": false,
	"language": "en",
	"music_volume": 100,
	"sound_volume": 100,
	"music_track": 0,
	"music_paused": false,
	"custom_music": [],
}
var base := ""
var scoops: Array[String] = []
var toppings: Array[String] = []
var undo_history: Array[Dictionary] = []
var scooping := false
var portrait_animation: Tween
var dialogue_animation: Tween
var cash_animation: Tween
var scoop_animation: Tween

@onready var menu: Control = %Menu
@onready var shop: Control = %Shop
@onready var prep: Control = %Prep
@onready var portrait: TextureRect = %Portrait
@onready var portrait_home_y := portrait.position.y
@onready var waiting_students: Array[TextureRect] = [%WaitingStudentOne, %WaitingStudentTwo]
@onready var dialogue: Label = %Dialogue
@onready var dialogue_action: Button = %DialogueAction
@onready var scoop_tool: TextureRect = %ScoopTool
@onready var summary: Control = %Summary
@onready var music_player: AudioStreamPlayer = %MusicPlayer
@onready var flavor_buttons: Array[Button] = [
	%Chocolate, %Vanilla, %Blueberry, %Strawberry, %Pistachio, %Mango,
]
@onready var flavor_purchase_buttons: Dictionary[String, Button] = {
	"Blueberry": %BuyBlueberry, "Mango": %BuyMango,
}
@onready var topping_buttons: Array[Button] = [%ChocolateDrizzle, %CaramelDrizzle, %Sprinkles, %Cherry]


func _ready() -> void:
	get_tree().auto_accept_quit = false
	get_window().close_requested.connect(_quit_game)
	music_tracks.assign(music_tracks.filter(func(track): return track != null))
	%Play.pressed.connect(_play_from_menu)
	%SettingsButton.pressed.connect(_show_stage.bind(Stage.SETTINGS))
	%SettingsBack.pressed.connect(_close_settings)
	%ResetProgress.pressed.connect(_open_reset_confirmation)
	%CancelReset.pressed.connect(_close_reset_confirmation)
	%ConfirmReset.pressed.connect(_reset_progress)
	%Fullscreen.toggled.connect(_set_fullscreen)
	%LanguageOption.item_selected.connect(_set_language)
	%MusicVolume.value_changed.connect(_set_volume.bind("music_volume", MUSIC_BUS))
	%SoundVolume.value_changed.connect(_set_volume.bind("sound_volume", SOUND_BUS))
	%TrackOption.item_selected.connect(_set_music_track)
	%AddMusic.pressed.connect(_toggle_music_import)
	%BrowseMusic.pressed.connect(%MusicFileDialog.popup_centered)
	%AddSong.pressed.connect(_add_music_path)
	%MusicPath.text_submitted.connect(func(_path: String): _add_music_path())
	%MusicFileDialog.files_selected.connect(_import_music)
	%MusicToggle.pressed.connect(_toggle_music)
	%MusicSkip.pressed.connect(_skip_music)
	%MusicPosition.drag_started.connect(_start_music_seek)
	%MusicPosition.drag_ended.connect(_finish_music_seek)
	%MusicPosition.value_changed.connect(_seek_music)
	music_player.finished.connect(_advance_music_track)
	for language: String in LANGUAGE_NAMES:
		%LanguageOption.add_item(language)
	%StoreButton.pressed.connect(_open_store)
	%StoreBack.pressed.connect(_show_stage.bind(Stage.MENU))
	for flavor in flavor_purchase_buttons:
		flavor_purchase_buttons[flavor].pressed.connect(_purchase_flavor.bind(flavor))
	%PauseButton.pressed.connect(_toggle_pause)
	%OrderButton.pressed.connect(_toggle_order)
	%OrderClose.pressed.connect(_toggle_order)
	%PauseSettings.pressed.connect(_open_pause_settings)
	%PauseMainMenu.pressed.connect(_return_to_menu)
	dialogue_action.pressed.connect(_on_order_action)
	dialogue.gui_input.connect(_on_dialogue_input)
	%AskAgain.pressed.connect(_clarify_order)
	%NextShift.pressed.connect(_start_shift)
	%SummaryMenu.pressed.connect(_show_stage.bind(Stage.MENU))
	%Cone.pressed.connect(_choose_base.bind("Waffle cone"))
	%Cup.pressed.connect(_choose_base.bind("Cup"))
	for button in flavor_buttons:
		button.pressed.connect(_add_scoop.bind(String(button.name), button))
	for button in topping_buttons:
		button.pressed.connect(_add_topping.bind(String(button.name)))
	%Clear.pressed.connect(_clear_dessert)
	%Undo.pressed.connect(_undo_last_action)
	%Serve.pressed.connect(_serve)
	dialogue.visible_characters_behavior = TextServer.VC_CHARS_AFTER_SHAPING
	saved_data = SaveGame.load_progress()
	_load_progress()
	_update_prep()
	_update_cash_display(false)
	_show_stage(Stage.MENU)
	_play_selected_music()


func _notification(what: int) -> void:
	if not is_node_ready():
		return
	match what:
		NOTIFICATION_WM_CLOSE_REQUEST:
			_quit_game()
		NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_APPLICATION_PAUSED:
			if _in_game():
				_save_progress()


func _quit_game() -> void:
	music_player.stop()
	get_tree().quit()


func _exit_tree() -> void:
	if _in_game():
		_save_progress()


func _process(delta: float) -> void:
	if %SettingsOverlay.visible and not dragging_music_position:
		_update_music_position()
	if not _in_game() or paused_at_ms >= 0:
		return
	_update_shift_time()
	if stage in [Stage.ORDER, Stage.WAITING] and _is_closing_time():
		_show_shift_summary()
		return
	if stage == Stage.WAITING and shift_seconds >= next_arrival_time:
		_queue_next_arrival(0.0)
		return
	if stage == Stage.REACTION and Time.get_ticks_msec() >= reaction_deadline_ms:
		_finish_service()
		return
	if stage == Stage.PREP:
		prep_seconds += delta
		var waiting := maxf(prep_seconds - MOOD_GRACE_SECONDS, 0.0)
		var mood_loss := floori(waiting * MOOD_LOSS_PER_SECOND)
		_set_mood(maxi(MIN_WAITING_MOOD, prep_start_mood - mood_loss))
	if Time.get_ticks_msec() >= next_shift_autosave_ms:
		_save_progress()


func _start_shift() -> void:
	shift_number += 1
	shift_started_ms = Time.get_ticks_msec()
	shift_seconds = 0.0
	school_group.clear()
	shift_customers_served = 0
	shift_payments = 0
	shift_refunds = 0
	shift_ingredient_cost = 0
	shift_undo_fees = 0
	shift_tips = 0
	shift_rent = _daily_rent()
	shift_correct_orders = 0
	shift_mood_total = 0
	%ClockDay.text = tr("Day %d") % shift_number
	_update_clock_display()
	_queue_next_arrival(RAIN_OPENING_DELAY if _day_event() == DayEvent.RAIN else 0.0)


func _day_event() -> DayEvent:
	return DAY_EVENTS[posmod(shift_number - 1, DAY_EVENTS.size())] if shift_number > 0 else DayEvent.NORMAL


func _queue_next_arrival(delay: float) -> void:
	if delay > 0.0:
		next_arrival_time = shift_seconds + delay
		_show_stage(Stage.WAITING)
		%PauseButton.grab_focus()
	else:
		_show_next_customer()
	_save_progress()


func _available_orders(flavors: Array[String]) -> Array[int]:
	var available: Array[int] = []
	for index in Shift.RECIPES.size():
		if _can_make_order(Shift.RECIPES[index], flavors):
			available.append(index)
	return available


func _can_make_order(order: Dictionary, flavors: Array[String]) -> bool:
	return order["scoops"].all(flavors.has) and order["toppings"].all(unlocked_toppings.has)


func _show_next_customer() -> void:
	customer_index = _next_customer_index()
	story_chapter = _next_story_chapter(_customer_id())
	if story_chapter < 0:
		if shift_customers_served == 0:
			_queue_regular_visit()
		if upcoming_orders.is_empty():
			upcoming_orders = _available_orders(unlocked_flavors)
			if upcoming_orders.is_empty():
				upcoming_orders.append(0)
			upcoming_orders.shuffle()
		order_index = _take_next_shuffled(upcoming_orders, order_index)
	_show_customer()


func _next_customer_index() -> int:
	var school_event := _day_event() == DayEvent.SCHOOL
	var slot := shift_customers_served % (SCHOOL_GROUP_SIZE + 1)
	if school_event and slot > 0 and slot < school_group.size():
		return school_group[slot]
	if upcoming_customers.is_empty():
		upcoming_customers.assign(range(Shift.CUSTOMERS.size()))
		upcoming_customers.shuffle()
	if school_event and slot == 0:
		_form_school_group()
		return school_group[0]
	school_group.clear()
	return _take_next_shuffled(upcoming_customers, customer_index)


func _form_school_group() -> void:
	var students := upcoming_customers.filter(func(index): return _customer_id(index) in SCHOOL_STUDENTS)
	if students.size() < SCHOOL_GROUP_SIZE:
		var remaining: Array[int] = []
		for index in Shift.CUSTOMERS.size():
			if _customer_id(index) in SCHOOL_STUDENTS and not students.has(index):
				remaining.append(index)
		remaining.shuffle()
		students.append_array(remaining)
	school_group.assign(students.slice(0, SCHOOL_GROUP_SIZE))
	if school_group.front() == customer_index:
		school_group.push_back(school_group.pop_front())
	for student in school_group:
		upcoming_customers.erase(student)


func _story_chapters(customer_id: String) -> Array:
	return Regulars.STORIES.get(customer_id, {}).get("chapters", [])


func _next_story_chapter(customer_id: String) -> int:
	var relationship: Dictionary = relationships.get(customer_id, {})
	var chapter := int(relationship.get("story_step", 0))
	var chapters := _story_chapters(customer_id)
	if chapter >= chapters.size() or int(relationship.get("last_story_day", -1)) == shift_number:
		return -1
	return chapter if _can_make_order(chapters[chapter], unlocked_flavors) else -1


func _queue_regular_visit() -> void:
	# Give a regular in the current lineup an early visit each shift.
	var eligible := upcoming_customers.filter(func(index): return _next_story_chapter(_customer_id(index)) >= 0)
	if not eligible.is_empty():
		var next_regular: int = eligible.pick_random()
		upcoming_customers.erase(next_regular)
		upcoming_customers.push_back(next_regular)


func _current_order() -> Dictionary:
	if story_chapter >= 0:
		return _story_chapters(_customer_id())[story_chapter]
	return Shift.RECIPES[order_index]


func _take_next_shuffled(queue: Array[int], previous: int) -> int:
	if queue.size() > 1 and queue.back() == previous:
		queue.push_front(queue.pop_back())
	return queue.pop_back()


func _show_customer() -> void:
	portrait.texture = Shift.CUSTOMERS[customer_index]
	order_clarified = false
	dialogue_page = 0
	_load_dialogue_pages()
	_set_mood(100)
	dialogue.remove_theme_color_override("font_color")
	_say(dialogue_pages[dialogue_page])
	_show_stage(Stage.ORDER)
	dialogue_action.grab_focus()

	if portrait_animation:
		portrait_animation.kill()
	portrait.position = Vector2(0.0, portrait_home_y + 48.0)
	portrait.modulate.a = 0.0
	portrait_animation = create_tween().set_parallel()
	portrait_animation.tween_property(portrait, "position:y", portrait_home_y, 0.28).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	portrait_animation.tween_property(portrait, "modulate:a", 1.0, 0.2)


func _say(line: String) -> void:
	if dialogue_animation:
		dialogue_animation.kill()
	dialogue_line = line
	dialogue.text = tr(line)
	dialogue.visible_characters = 0
	var letters: int = dialogue.text.length()
	var duration := minf(letters / DIALOGUE_LETTERS_PER_SECOND, 2.6)
	dialogue_animation = create_tween()
	dialogue_animation.tween_property(dialogue, "visible_characters", letters, duration)
	dialogue_animation.tween_callback(_finish_dialogue)


func _finish_dialogue() -> void:
	dialogue.visible_characters = -1


func _on_dialogue_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if dialogue_animation:
			dialogue_animation.kill()
		_finish_dialogue()


func _on_order_action() -> void:
	if stage != Stage.ORDER or paused_at_ms >= 0 or order_open:
		return
	if _has_more_dialogue():
		dialogue_page += 1
		_say(dialogue_pages[dialogue_page])
		_refresh_dialogue_buttons()
		_save_progress()
	else:
		_accept_order()


func _has_more_dialogue() -> bool:
	return dialogue_page + 1 < dialogue_pages.size()


func _refresh_dialogue_buttons() -> void:
	var taking_order := stage == Stage.ORDER
	dialogue_action.visible = taking_order
	dialogue_action.text = tr("Next") if _has_more_dialogue() else tr("OK")
	%AskAgain.visible = taking_order and not _has_more_dialogue() and not order_clarified and _current_order().has("clarification")


func _clarify_order() -> void:
	if not %AskAgain.visible:
		return
	_set_mood(maxi(MIN_WAITING_MOOD, customer_mood - ASK_AGAIN_MOOD_LOSS))
	order_clarified = true
	dialogue_page = 0
	_load_dialogue_pages()
	_say(dialogue_pages[dialogue_page])
	_refresh_dialogue_buttons()
	dialogue_action.grab_focus()
	_save_progress()


func _load_dialogue_pages() -> void:
	var order := _current_order()
	dialogue_pages.assign(order["request"])
	if order_clarified:
		dialogue_pages.assign([order["clarification"]])
		return
	if not school_group.is_empty() and school_group.front() == customer_index:
		dialogue_pages.push_front("We're here after the school event. I'll order first.")
	var customer_id := _customer_id()
	var relationship: Dictionary = relationships.get(customer_id, {})
	if story_chapter >= 0:
		if story_chapter > 0 and not relationship.get("last_story_order_correct", true):
			dialogue_pages.push_front(Regulars.RETRY_GREETING)
		return
	var greeting: String = Shift.HESITANT_GREETINGS.get(customer_id, "")
	var story: Dictionary = Regulars.STORIES.get(customer_id, {})
	if not story.is_empty() and int(relationship.get("story_step", 0)) >= story["chapters"].size():
		greeting = story["after_story"]
	if not greeting.is_empty():
		dialogue_pages.push_front(greeting)


func _order_transcript() -> String:
	var order := _current_order()
	if order_clarified:
		return tr(order["clarification"])
	var pages: Array = order["request"]
	if stage == Stage.ORDER and _has_more_dialogue():
		pages = dialogue_pages.slice(0, dialogue_page + 1)
	return "\n\n".join(pages.map(func(line): return tr(line)))


func _toggle_order() -> void:
	if (stage != Stage.ORDER and stage != Stage.PREP) or paused_at_ms >= 0:
		return
	order_open = not order_open
	if order_open:
		%OrderScroll.get_v_scroll_bar().value = 0
		%OrderDetails.text = _order_transcript()
	_refresh_overlays()
	var active_button: Button = %OrderClose if order_open else %OrderButton
	active_button.grab_focus()


func _show_stage(next: Stage) -> void:
	stage = next
	order_open = false
	menu.visible = stage == Stage.MENU or stage == Stage.SETTINGS or stage == Stage.STORE
	%Play.visible = stage == Stage.MENU
	%ContinueDay.visible = stage == Stage.MENU and shift_number > 0
	if %ContinueDay.visible:
		var shift_in_progress: bool = paused_at_ms >= 0 or not saved_data.get("shift", {}).is_empty()
		var day_to_play := shift_number if shift_in_progress else shift_number + 1
		%ContinueDay.text = tr("Continue day %d") % day_to_play
	%SettingsButton.visible = stage == Stage.MENU
	%StoreButton.visible = stage == Stage.MENU
	%StoreOverlay.visible = stage == Stage.STORE
	var at_counter := stage == Stage.ORDER or stage == Stage.REACTION
	shop.visible = at_counter or stage == Stage.WAITING
	portrait.visible = at_counter
	%OrderBubble.visible = at_counter
	%WaitingMessage.visible = stage == Stage.WAITING
	prep.visible = stage == Stage.PREP
	summary.visible = stage == Stage.SUMMARY
	_refresh_dialogue_buttons()
	%CashDisplay.visible = shop.visible or prep.visible
	%MoodDisplay.visible = at_counter or prep.visible
	%ClockDisplay.visible = shop.visible or prep.visible
	_refresh_day_event()
	_refresh_overlays()
	if stage == Stage.MENU:
		%Play.grab_focus()
	elif stage == Stage.SETTINGS:
		%SettingsBack.grab_focus()
	elif stage == Stage.STORE:
		%StoreBack.grab_focus()
	elif stage == Stage.SUMMARY:
		%NextShift.grab_focus()


func _refresh_day_event() -> void:
	var event := _day_event()
	var student_position := school_group.find(customer_index)
	var serving_group := student_position >= 0 and stage in [Stage.ORDER, Stage.PREP, Stage.REACTION]
	%DayEventDisplay.visible = _in_game() and event != DayEvent.NORMAL
	if %DayEventDisplay.visible:
		var description: Array = EVENT_DESCRIPTIONS[event]
		%DayEventTitle.text = tr(description[0])
		%DayEventDetail.text = tr("Student %d of %d") % [student_position + 1, school_group.size()] if serving_group else tr(description[1])
	for slot in waiting_students.size():
		var waiting_student := waiting_students[slot]
		var member := student_position + slot + 1
		waiting_student.visible = serving_group and shop.visible and member < school_group.size()
		if waiting_student.visible:
			waiting_student.texture = Shift.CUSTOMERS[school_group[member]]


func _close_settings() -> void:
	if pause_settings_open:
		pause_settings_open = false
		_refresh_overlays()
		%PauseSettings.grab_focus()
		return
	_show_stage(Stage.MENU)
	%SettingsButton.grab_focus()


func _unhandled_key_input(event: InputEvent) -> void:
	if not event.is_action_pressed("ui_cancel"):
		return
	if %ResetOverlay.visible:
		_close_reset_confirmation()
	elif stage == Stage.SETTINGS or pause_settings_open:
		_close_settings()
	elif order_open:
		_toggle_order()
	elif _in_game():
		_toggle_pause()
	elif stage == Stage.STORE:
		_show_stage(Stage.MENU)
	else:
		return
	get_viewport().set_input_as_handled()


func _in_game() -> bool:
	return stage in [Stage.ORDER, Stage.PREP, Stage.REACTION, Stage.WAITING]


func _play_from_menu() -> void:
	if paused_at_ms >= 0:
		_resume_day()
	elif saved_data.get("shift", {}).is_empty():
		_start_shift()
	else:
		_restore_shift(saved_data["shift"])


func _return_to_menu() -> void:
	_save_progress()
	_show_stage(Stage.MENU)


func _load_shop_progress() -> void:
	shift_number = int(saved_data.get("day", 0))
	cash_cents = int(saved_data.get("cash_cents", STARTING_CASH))
	customer_index = int(saved_data.get("customer_index", -1))
	order_index = int(saved_data.get("last_order_index", -1))
	story_chapter = -1
	school_group.clear()
	upcoming_customers.assign(saved_data.get("upcoming_customers", []))
	upcoming_orders.assign(saved_data.get("upcoming_orders", []))
	shop_orders_served = int(saved_data.get("orders_served", 0))
	shop_mood_total = int(saved_data.get("total_mood", 0))
	unlocked_flavors.assign(saved_data.get("unlocked_flavors", STARTING_FLAVORS))
	unlocked_toppings.assign(saved_data.get("unlocked_toppings", topping_buttons.map(func(button): return String(button.name))))
	var available := _available_orders(unlocked_flavors)
	upcoming_orders.assign(upcoming_orders.filter(available.has))
	upgrades = saved_data.get("upgrades", {}).duplicate(true)
	furniture = saved_data.get("furniture", {}).duplicate(true)
	relationships = saved_data.get("relationships", {}).duplicate(true)


func _load_progress() -> void:
	_load_shop_progress()
	settings.merge(saved_data.get("settings", {}), true)
	for track: Dictionary in settings["custom_music"]:
		var stream := MusicLibrary.restore_track(track)
		if stream != null:
			music_tracks.append(stream)
	music_track_index = clampi(int(settings["music_track"]), 0, maxi(0, music_tracks.size() - 1))
	for index in music_tracks.size():
		if _music_id(music_tracks[index]) == settings.get("music_track_id", ""):
			music_track_index = index
			break
	var language_index := LANGUAGE_CODES.find(settings["language"])
	if language_index < 0:
		language_index = 0
	settings["language"] = LANGUAGE_CODES[language_index]
	%LanguageOption.select(language_index)
	_apply_language()
	%MusicVolume.set_value_no_signal(settings["music_volume"])
	%SoundVolume.set_value_no_signal(settings["sound_volume"])
	_apply_volume(%MusicVolume.value, MUSIC_BUS)
	_apply_volume(%SoundVolume.value, SOUND_BUS)
	var fullscreen := bool(settings["fullscreen"])
	%Fullscreen.set_pressed_no_signal(fullscreen)
	if fullscreen:
		get_window().mode = Window.MODE_FULLSCREEN


func _open_reset_confirmation() -> void:
	%ResetError.hide()
	%SettingsOverlay.process_mode = Node.PROCESS_MODE_DISABLED
	%ResetOverlay.show()
	%CancelReset.grab_focus()


func _close_reset_confirmation() -> void:
	%ResetOverlay.hide()
	%SettingsOverlay.process_mode = Node.PROCESS_MODE_INHERIT
	%ResetProgress.grab_focus()


func _reset_progress() -> void:
	if not _write_progress({"settings": settings}):
		%ResetError.show()
		return
	for animation: Tween in [portrait_animation, dialogue_animation, scoop_animation, cash_animation]:
		if animation:
			animation.kill()
	paused_at_ms = -1
	pause_settings_open = false
	scooping = false
	scoop_tool.hide()
	undo_history.clear()
	dialogue_line = ""
	_load_shop_progress()
	_reset_dessert()
	_update_cash_display(false)
	_close_reset_confirmation()
	_show_stage(Stage.MENU)


func _set_fullscreen(enabled: bool) -> void:
	settings["fullscreen"] = enabled
	get_window().mode = Window.MODE_FULLSCREEN if enabled else Window.MODE_MAXIMIZED
	_save_settings()


func _set_language(index: int) -> void:
	settings["language"] = LANGUAGE_CODES[index]
	_apply_language()
	_refresh_overlays()
	_save_settings()


func _apply_language() -> void:
	TranslationServer.set_locale(settings["language"])
	var translated_art: bool = settings["language"] != "en"
	%LocalizedPlay.visible = translated_art
	%LocalizedShop.visible = translated_art
	%LocalizedSettings.visible = translated_art
	%LocalizedOrderTitle.visible = translated_art
	%ClockDay.text = tr("Day %d") % shift_number
	displayed_clock_minutes = -1
	_update_clock_display()
	_refresh_day_event()
	_render_cash(displayed_cash_cents)
	_render_mood()
	_refresh_dialogue_buttons()
	_refresh_music_tracks()
	_set_music_status(music_status)
	if not dialogue_line.is_empty():
		if dialogue_animation:
			dialogue_animation.kill()
		dialogue.text = tr(dialogue_line)
		_finish_dialogue()


func _set_volume(percent: float, setting: String, bus: StringName) -> void:
	settings[setting] = roundi(percent)
	_apply_volume(percent, bus)
	_save_settings()


func _apply_volume(percent: float, bus: StringName) -> void:
	var index := AudioServer.get_bus_index(bus)
	AudioServer.set_bus_mute(index, percent == 0.0)
	AudioServer.set_bus_volume_db(index, linear_to_db(maxf(percent / 100.0, 0.0001)))
	var label: Label = %MusicValue if bus == MUSIC_BUS else %SoundValue
	label.text = "%d%%" % roundi(percent)


func _refresh_music_tracks() -> void:
	%TrackOption.clear()
	%TrackOption.disabled = music_tracks.is_empty()
	if music_tracks.is_empty():
		%TrackOption.add_item(tr("No tracks yet"))
	else:
		for index in music_tracks.size():
			%TrackOption.add_item(_music_title(index))
			%TrackOption.get_popup().set_item_auto_translate_mode(index, Node.AUTO_TRANSLATE_MODE_DISABLED)
		%TrackOption.select(music_track_index)
	_refresh_music_display()


func _music_title(index: int) -> String:
	var track := music_tracks[index]
	if not track.resource_name.is_empty():
		return track.resource_name
	var filename := track.resource_path.get_file().get_basename().replace("_", " ")
	return filename if not filename.is_empty() else tr("Track %d") % (index + 1)


func _music_id(track: AudioStream) -> String:
	return track.get_meta(&"library_path", track.resource_path)


func _set_music_track(index: int) -> void:
	if index < 0 or index >= music_tracks.size():
		return
	settings["music_track"] = index
	settings["music_track_id"] = _music_id(music_tracks[index])
	music_track_index = index
	%TrackOption.select(index)
	_play_selected_music()
	_save_settings()


func _advance_music_track() -> void:
	if music_tracks.is_empty():
		return
	music_track_index = (music_track_index + 1) % music_tracks.size()
	%TrackOption.select(music_track_index)
	_play_selected_music()


func _play_selected_music() -> void:
	if music_tracks.is_empty():
		return
	var track := music_tracks[music_track_index]
	if music_player.stream != track:
		music_player.stream = track
		paused_music_seek = -1.0
	if not music_player.has_stream_playback():
		music_player.play()
	music_player.stream_paused = settings["music_paused"]
	if not music_player.stream_paused and paused_music_seek >= 0.0:
		music_player.seek(paused_music_seek)
		paused_music_seek = -1.0
	_refresh_music_display()


func _import_music(paths: PackedStringArray) -> void:
	var first_new_track := music_tracks.size()
	var failed := false
	for path in paths:
		var imported := MusicLibrary.import_track(path)
		if imported.is_empty():
			failed = true
			continue
		music_tracks.append(imported["stream"])
		settings["custom_music"].append(imported["track"])
	if music_tracks.size() > first_new_track:
		settings["music_paused"] = false
		_refresh_music_tracks()
		_set_music_track(first_new_track)
		%MusicPath.clear()
	_set_music_status("Some audio files could not be added." if failed else "")


func _toggle_music() -> void:
	if music_tracks.is_empty():
		return
	settings["music_paused"] = music_player.has_stream_playback() and not music_player.stream_paused
	_set_music_track(music_track_index)


func _skip_music() -> void:
	if music_tracks.size() > 1:
		_set_music_track((music_track_index + 1) % music_tracks.size())


func _refresh_music_display() -> void:
	var track := music_player.stream
	var has_track := track != null
	%NowPlaying.text = tr("Now playing: %s") % _music_title(music_track_index) if has_track else tr("No tracks yet")
	%MusicToggle.disabled = not has_track
	%MusicToggle.text = "Play"
	if music_player.has_stream_playback():
		%MusicToggle.text = "Resume music" if music_player.stream_paused else "Pause"
	%MusicSkip.disabled = music_tracks.size() <= 1
	%MusicPosition.editable = has_track and track.get_length() > 0.0
	%MusicPosition.set_block_signals(true)
	%MusicPosition.max_value = track.get_length() if has_track else 0.0
	%MusicPosition.set_block_signals(false)
	_update_music_position()


func _update_music_position() -> void:
	var position := paused_music_seek if paused_music_seek >= 0.0 else music_player.get_playback_position()
	%MusicPosition.set_value_no_signal(position)
	_update_music_time(%MusicPosition.value)


func _update_music_time(position: float) -> void:
	%MusicTime.text = "%s / %s" % [_format_music_time(position), _format_music_time(%MusicPosition.max_value)]


func _format_music_time(seconds: float) -> String:
	var whole_seconds := floori(seconds)
	return "%d:%02d" % [floori(seconds / 60.0), whole_seconds % 60]


func _start_music_seek() -> void:
	dragging_music_position = true


func _finish_music_seek(changed: bool) -> void:
	dragging_music_position = false
	if changed:
		_seek_music(%MusicPosition.value)


func _seek_music(position: float) -> void:
	if dragging_music_position:
		_update_music_time(position)
	elif music_player.stream_paused:
		paused_music_seek = position
	elif music_player.has_stream_playback():
		music_player.seek(position)


func _toggle_music_import() -> void:
	%MusicImport.visible = not %MusicImport.visible
	if %MusicImport.visible:
		_set_music_status("")
		%MusicPath.grab_focus()


func _add_music_path() -> void:
	var path: String = %MusicPath.text.strip_edges()
	if path.begins_with("file:///"):
		path = path.trim_prefix("file://").uri_decode()
		if OS.get_name() == "Windows" and path.length() > 2 and path[2] == ":":
			path = path.substr(1)
	if not path.is_absolute_path() or path.contains("://") or path.begins_with("//") or path.begins_with("\\\\"):
		_set_music_status("Choose an MP3, OGG, or WAV file saved on your device.")
		return
	_import_music(PackedStringArray([path]))


func _set_music_status(message: String) -> void:
	music_status = message
	%MusicStatus.text = tr(message) if not message.is_empty() else ""


func _save_settings() -> void:
	if _in_game() or paused_at_ms >= 0:
		_save_progress()
	else:
		_write_progress(saved_data.merged({"settings": settings}, true))


func _save_progress() -> void:
	var now_ms := Time.get_ticks_msec()
	next_shift_autosave_ms = now_ms + SHIFT_AUTOSAVE_INTERVAL_MS
	var active_stage := paused_stage if paused_at_ms >= 0 else stage
	var shift_data: Dictionary = {}
	if active_stage in [Stage.ORDER, Stage.PREP, Stage.REACTION, Stage.WAITING]:
		var clock_ms := paused_at_ms if paused_at_ms >= 0 else now_ms
		var phase := "order"
		if active_stage == Stage.PREP:
			phase = "prep"
		elif active_stage == Stage.REACTION:
			phase = "served"
		elif active_stage == Stage.WAITING:
			phase = "waiting"
		shift_data = {
			"phase": phase,
			"elapsed_ms": clock_ms - shift_started_ms,
			"order_index": order_index,
			"story_chapter": story_chapter,
			"school_group": school_group,
			"next_arrival_time": next_arrival_time,
			"order_clarified": order_clarified,
			"dialogue_page": dialogue_page,
			"customer_mood": customer_mood,
			"prep_start_mood": prep_start_mood,
			"prep_seconds": prep_seconds,
			"customers_served": shift_customers_served,
			"payments": shift_payments,
			"refunds": shift_refunds,
			"ingredients": shift_ingredient_cost,
			"undo_fees": shift_undo_fees,
			"tips": shift_tips,
			"rent": shift_rent,
			"correct_orders": shift_correct_orders,
			"total_mood": shift_mood_total,
			"dessert": _dessert_snapshot(),
			"undo_history": undo_history,
		}
	_write_progress({
		"day": shift_number,
		"cash_cents": cash_cents,
		"unlocked_flavors": unlocked_flavors,
		"unlocked_toppings": unlocked_toppings,
		"upgrades": upgrades,
		"furniture": furniture,
		"relationships": relationships,
		"settings": settings,
		"customer_index": customer_index,
		"last_order_index": order_index,
		"upcoming_customers": upcoming_customers,
		"upcoming_orders": upcoming_orders,
		"orders_served": shop_orders_served,
		"total_mood": shop_mood_total,
		"shift": shift_data,
	})


func _write_progress(data: Dictionary) -> bool:
	data["version"] = SaveGame.VERSION
	if not SaveGame.write_progress(data):
		return false
	saved_data = data.duplicate(true)
	return true


func _restore_shift(data: Dictionary) -> void:
	shift_started_ms = Time.get_ticks_msec() - int(data.get("elapsed_ms", 0))
	customer_index = posmod(maxi(customer_index, 0), Shift.CUSTOMERS.size())
	school_group.assign(data.get("school_group", []))
	next_arrival_time = float(data.get("next_arrival_time", 0.0))
	var saved_chapter := int(data.get("story_chapter", -1))
	story_chapter = saved_chapter if saved_chapter < _story_chapters(_customer_id()).size() and saved_chapter >= 0 else -1
	order_index = int(data.get("order_index", 0))
	if story_chapter < 0:
		order_index = posmod(order_index, Shift.RECIPES.size())
	order_clarified = bool(data.get("order_clarified", false))
	_set_mood(int(data.get("customer_mood", 100)))
	prep_start_mood = int(data.get("prep_start_mood", customer_mood))
	prep_seconds = float(data.get("prep_seconds", 0.0))
	shift_customers_served = int(data.get("customers_served", 0))
	shift_payments = int(data.get("payments", 0))
	shift_refunds = int(data.get("refunds", 0))
	shift_ingredient_cost = int(data.get("ingredients", 0))
	shift_undo_fees = int(data.get("undo_fees", 0))
	shift_tips = int(data.get("tips", 0))
	shift_rent = int(data.get("rent", _daily_rent()))
	shift_correct_orders = int(data.get("correct_orders", 0))
	shift_mood_total = int(data.get("total_mood", 0))
	%ClockDay.text = tr("Day %d") % shift_number
	_update_shift_time()
	var phase: String = data.get("phase", "order")
	if phase == "served":
		_finish_service()
		return
	if phase == "waiting":
		if _is_closing_time():
			_show_shift_summary()
		else:
			_show_stage(Stage.WAITING)
			%PauseButton.grab_focus()
		return
	portrait.texture = Shift.CUSTOMERS[customer_index]
	_load_dialogue_pages()
	dialogue_page = clampi(int(data.get("dialogue_page", 0)), 0, dialogue_pages.size() - 1)
	dialogue_line = dialogue_pages[dialogue_page]
	dialogue.text = tr(dialogue_line)
	_finish_dialogue()
	if phase == "prep":
		undo_history.assign(data.get("undo_history", []))
		_apply_dessert(data.get("dessert", _dessert_snapshot()))
		_update_prep()
		_show_stage(Stage.PREP)
		%PauseButton.grab_focus()
	elif _is_closing_time():
		_show_shift_summary()
	else:
		_show_stage(Stage.ORDER)
		dialogue_action.grab_focus()


func _toggle_pause() -> void:
	if paused_at_ms >= 0:
		_resume_day()
		return
	paused_stage = stage
	paused_at_ms = Time.get_ticks_msec()
	order_open = false
	_set_tweens_paused(true)
	_refresh_overlays()
	_save_progress()
	%PauseSettings.grab_focus()


func _resume_day() -> void:
	var paused_duration := Time.get_ticks_msec() - paused_at_ms
	shift_started_ms += paused_duration
	if paused_stage == Stage.REACTION:
		reaction_deadline_ms += paused_duration
	paused_at_ms = -1
	pause_settings_open = false
	_set_tweens_paused(false)
	_show_stage(paused_stage)
	if stage == Stage.ORDER:
		dialogue_action.grab_focus()
	else:
		%PauseButton.grab_focus()


func _set_tweens_paused(paused: bool) -> void:
	for animation: Tween in [portrait_animation, dialogue_animation, scoop_animation, cash_animation]:
		if not animation or not animation.is_valid():
			continue
		if paused:
			animation.pause()
		else:
			animation.play()


func _open_pause_settings() -> void:
	pause_settings_open = true
	_refresh_overlays()
	%SettingsBack.grab_focus()


func _refresh_overlays() -> void:
	var in_game := _in_game()
	var paused := in_game and paused_at_ms >= 0
	%OrderButton.visible = (stage == Stage.ORDER or stage == Stage.PREP) and not paused
	%OrderOverlay.visible = order_open
	%PauseButton.visible = in_game and not pause_settings_open
	%PauseButton.tooltip_text = tr("Resume") if paused else tr("Pause")
	%PauseButton.accessibility_name = %PauseButton.tooltip_text
	%PauseOverlay.visible = paused and not pause_settings_open
	%SettingsOverlay.visible = stage == Stage.SETTINGS or pause_settings_open
	if not %SettingsOverlay.visible:
		%MusicImport.hide()
	var input_mode := Node.PROCESS_MODE_DISABLED if paused or order_open else Node.PROCESS_MODE_INHERIT
	shop.process_mode = input_mode
	prep.process_mode = input_mode


func _open_store() -> void:
	var active_shift: Dictionary = saved_data.get("shift", {})
	var in_progress := paused_at_ms >= 0 or not active_shift.is_empty()
	var today := shift_number if in_progress else shift_number + 1
	var service_day := today + posmod(-today, FREEZER_SERVICE_INTERVAL)
	%StoreRating.text = "%d%%" % _shop_rating() if shop_orders_served > 0 else tr("New shop")
	var rent := int(active_shift.get("rent", shift_rent)) if in_progress else _daily_rent()
	%StoreRent.text = tr("%s / day") % _format_money(rent)
	%StoreRepairs.text = tr("%s on Day %d") % [_format_money(FREEZER_REPAIR_COST), service_day]
	%StorePurchaseError.hide()
	_update_store_flavors()
	_show_stage(Stage.STORE)


func _update_store_flavors() -> void:
	%StoreCash.text = _format_money(cash_cents)
	for flavor in flavor_purchase_buttons:
		var button := flavor_purchase_buttons[flavor]
		var price: int = FLAVOR_PRICES[flavor]
		var unlocked := unlocked_flavors.has(flavor)
		button.text = tr("Unlocked") if unlocked else tr("Unlock for %s") % _format_money(price)
		button.disabled = unlocked or cash_cents < price
		button.accessibility_name = "%s: %s" % [tr(flavor), button.text]


func _purchase_flavor(flavor: String) -> void:
	var price: int = FLAVOR_PRICES[flavor]
	if stage != Stage.STORE or unlocked_flavors.has(flavor) or cash_cents < price:
		return
	var new_flavors := unlocked_flavors.duplicate()
	new_flavors.append(flavor)
	var previously_available := _available_orders(unlocked_flavors)
	var new_orders := upcoming_orders.duplicate()
	for index in _available_orders(new_flavors):
		if not previously_available.has(index):
			new_orders.append(index)
	new_orders.shuffle()
	var remaining_cash := cash_cents - price
	if not _write_progress(saved_data.merged({
		"cash_cents": remaining_cash,
		"unlocked_flavors": new_flavors,
		"upcoming_orders": new_orders,
	}, true)):
		%StorePurchaseError.show()
		return
	cash_cents = remaining_cash
	unlocked_flavors = new_flavors
	upcoming_orders = new_orders
	%StorePurchaseError.hide()
	_update_store_flavors()
	_update_cash_display(false)
	_update_prep()


func _accept_order() -> void:
	if stage != Stage.ORDER or paused_at_ms >= 0 or order_open or _has_more_dialogue():
		return
	_update_shift_time()
	if _is_closing_time():
		_show_shift_summary()
		return
	var order := _current_order()
	var payment := _order_price(order)
	cash_cents += payment
	shift_payments += payment
	prep_start_mood = customer_mood
	prep_seconds = 0.0
	_update_cash_display()
	_show_stage(Stage.PREP)
	undo_history.clear()
	_reset_dessert()
	%Cone.grab_focus()
	_save_progress()


func _choose_base(chosen: String) -> void:
	if chosen != base:
		_remember_dessert()
		base = chosen
		_charge_ingredient(BASE_COSTS[chosen])
		_save_progress()
	_update_prep()


func _add_scoop(flavor: String, button: Button) -> void:
	if base.is_empty() or scoops.size() >= MAX_SCOOPS or scooping or not unlocked_flavors.has(flavor):
		return
	scooping = true
	_update_prep()
	var tool_center := Vector2(59, 80)
	scoop_tool.position = button.get_rect().get_center() - tool_center
	scoop_tool.show()
	var landing: Vector2 = %Dessert.get_landing_point(base, scoops.size()) - tool_center
	scoop_animation = create_tween().set_trans(Tween.TRANS_SINE)
	scoop_animation.tween_property(scoop_tool, "position", landing + Vector2(0, -60), 0.17).set_ease(Tween.EASE_OUT)
	scoop_animation.tween_property(scoop_tool, "position", landing, 0.13).set_ease(Tween.EASE_IN)
	scoop_animation.tween_callback(_complete_scoop.bind(flavor))


func _complete_scoop(flavor: String) -> void:
	scoop_tool.hide()
	_remember_dessert()
	scoops.append(flavor)
	_charge_ingredient(SCOOP_COST)
	scooping = false
	_update_prep()
	%Dessert.animate_landing()
	_save_progress()


func _add_topping(topping: String) -> void:
	if not toppings.has(topping):
		_remember_dessert()
		toppings.append(topping)
		_charge_ingredient(TOPPING_COST)
		_save_progress()
	_update_prep()


func _clear_dessert() -> void:
	_remember_dessert()
	_reset_dessert()
	_save_progress()


func _reset_dessert() -> void:
	base = ""
	scoops.clear()
	toppings.clear()
	_update_prep()


func _remember_dessert() -> void:
	undo_history.append(_dessert_snapshot())


func _dessert_snapshot() -> Dictionary:
	return {"base": base, "scoops": scoops.duplicate(), "toppings": toppings.duplicate()}


func _apply_dessert(previous: Dictionary) -> void:
	base = previous["base"]
	scoops.assign(previous["scoops"])
	toppings.assign(previous["toppings"])


func _undo_last_action() -> void:
	if undo_history.is_empty() or scooping:
		return
	_apply_dessert(undo_history.pop_back())
	cash_cents -= UNDO_COST
	shift_undo_fees += UNDO_COST
	_update_cash_display()
	_update_prep()
	_save_progress()


func _charge_ingredient(cost: int) -> void:
	cash_cents -= cost
	shift_ingredient_cost += cost
	_update_cash_display()


func _update_cash_display(animate := true) -> void:
	if cash_animation:
		cash_animation.kill()
	if not animate or displayed_cash_cents == cash_cents:
		_render_cash(cash_cents)
		return
	cash_animation = create_tween()
	cash_animation.tween_method(_render_cash, float(displayed_cash_cents), float(cash_cents), 0.24).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


func _render_cash(cents: float) -> void:
	displayed_cash_cents = roundi(cents)
	%Cash.text = tr("Cash %s") % _format_money(displayed_cash_cents)


func _format_money(cents: int) -> String:
	var sign := "-" if cents < 0 else ""
	return sign + ("$%.2f" % (absi(cents) / 100.0))


func _signed_money(cents: int) -> String:
	return ("+" if cents > 0 else "") + _format_money(cents)


func _is_closing_time() -> bool:
	return shift_seconds >= SHIFT_DURATION_SECONDS


func _update_shift_time() -> void:
	# A monotonic clock also counts time spent with the game unfocused.
	var elapsed := (Time.get_ticks_msec() - shift_started_ms) / 1000.0
	shift_seconds = minf(SHIFT_DURATION_SECONDS, elapsed)
	_update_clock_display()


func _update_clock_display() -> void:
	var progress := shift_seconds / SHIFT_DURATION_SECONDS
	var minutes := OPENING_TIME_MINUTES + floori(progress * (CLOSING_TIME_MINUTES - OPENING_TIME_MINUTES))
	if minutes == displayed_clock_minutes:
		return
	displayed_clock_minutes = minutes
	var hour := floori(minutes / 60.0)
	if settings["language"] != "en":
		%ClockTime.text = "%02d:%02d" % [hour, minutes % 60]
		return
	var hour_on_clock := (hour + 11) % 12 + 1
	var period := "PM" if hour >= 12 else "AM"
	%ClockTime.text = "%d:%02d %s" % [hour_on_clock, minutes % 60, period]


func _set_mood(value: int) -> void:
	if customer_mood == value:
		return
	customer_mood = value
	_render_mood()
	%MoodMeter.value = customer_mood


func _render_mood() -> void:
	%MoodText.text = tr("Mood %d%%") % customer_mood


func _tip_for_order(order: Dictionary) -> int:
	var tip := 0
	if customer_mood >= 95:
		tip = 300
	elif customer_mood >= 80:
		tip = 200
	elif customer_mood >= 60:
		tip = 100
	if tip > 0:
		tip += order["toppings"].size() * TOPPING_TIP
	return tip


func _shop_rating() -> int:
	if shop_orders_served == 0:
		return 0
	return roundi(float(shop_mood_total) / shop_orders_served)


func _daily_rent() -> int:
	var rating := _shop_rating()
	if rating >= 80:
		return 1500
	if rating >= 50:
		return 1000
	return 500


func _order_price(order: Dictionary) -> int:
	# When the customer leaves the base up to the player, either base should earn a profit.
	var base_cost: int = BASE_COSTS.get(order["base"], BASE_COSTS.values().max())
	var toppings_cost: int = order["toppings"].size() * TOPPING_COST
	return base_cost + order["scoops"].size() * SCOOP_COST + toppings_cost + ORDER_PROFIT


func _update_prep() -> void:
	var has_scoops := not scoops.is_empty()
	var can_scoop := not base.is_empty() and scoops.size() < MAX_SCOOPS and not scooping
	%Cone.set_pressed_no_signal(base == "Waffle cone")
	%Cup.set_pressed_no_signal(base == "Cup")
	%Cone.disabled = scooping
	%Cup.disabled = scooping
	for button in flavor_buttons:
		var unlocked := unlocked_flavors.has(String(button.name))
		button.visible = unlocked
		button.disabled = not can_scoop or not unlocked
	%BlueberryLid.visible = not %Blueberry.visible
	%MangoLid.visible = not %Mango.visible
	for button in topping_buttons:
		button.disabled = not has_scoops or scooping or not unlocked_toppings.has(String(button.name))
		button.set_pressed_no_signal(toppings.has(String(button.name)))
	%Clear.disabled = base.is_empty() or scooping
	%Undo.disabled = undo_history.is_empty() or scooping
	%Serve.disabled = not has_scoops or scooping
	%Dessert.set_dessert(base, scoops, toppings)


func _serve() -> void:
	if stage != Stage.PREP or paused_at_ms >= 0 or order_open or scoops.is_empty() or scooping:
		return
	var order := _current_order()
	var price := _order_price(order)
	var base_matches: bool = order["base"] == "" or base == order["base"]
	var matches: bool = base_matches and _scoops_match(order) and _toppings_match(order["toppings"])
	if matches:
		var tip := _tip_for_order(order)
		cash_cents += tip
		shift_tips += tip
		shift_correct_orders += 1
		_say(order["reaction"])
	else:
		_set_mood(0)
		dialogue.add_theme_color_override("font_color", Color("#9d362b"))
		_say(Shift.WRONG_ORDER_REACTIONS[customer_index % Shift.WRONG_ORDER_REACTIONS.size()])
		cash_cents -= price
		shift_refunds += price
	shift_mood_total += customer_mood
	shift_customers_served += 1
	var customer_id := _customer_id()
	var relationship: Dictionary = relationships.get(customer_id, {"visits": 0, "total_mood": 0})
	relationship["visits"] += 1
	relationship["total_mood"] += customer_mood
	if story_chapter >= 0:
		relationship["story_step"] = story_chapter + 1
		relationship["last_story_day"] = shift_number
		relationship["last_story_order_correct"] = matches
	relationships[customer_id] = relationship
	_update_cash_display(matches)
	var reaction_length := HEATWAVE_REACTION_MS if _day_event() == DayEvent.HEATWAVE else REACTION_DURATION_MS
	reaction_deadline_ms = Time.get_ticks_msec() + reaction_length
	_show_stage(Stage.REACTION)
	_animate_reaction(matches)
	_save_progress()


func _customer_id(index := -1) -> String:
	return Shift.CUSTOMERS[index if index >= 0 else customer_index].resource_path.get_file().get_basename()


func _finish_service() -> void:
	_update_shift_time()
	if _is_closing_time():
		_show_shift_summary()
		return
	var delay := 0.0
	match _day_event():
		DayEvent.RAIN:
			delay = RAIN_ARRIVAL_DELAY
		DayEvent.SCHOOL:
			var next_student := school_group.find(customer_index) + 1
			if school_group.is_empty() or next_student >= school_group.size():
				delay = SCHOOL_ARRIVAL_DELAY
	_queue_next_arrival(delay)


func _scoops_match(order: Dictionary) -> bool:
	var requested: Array = order["scoops"]
	if not order.get("any_scoop_order", false):
		return scoops == requested
	var actual := scoops.duplicate()
	var expected := requested.duplicate()
	actual.sort()
	expected.sort()
	return actual == expected


func _toppings_match(requested: Array) -> bool:
	if toppings.size() != requested.size():
		return false
	for topping in requested:
		if not toppings.has(topping):
			return false
	return true


func _animate_reaction(pleased: bool) -> void:
	if portrait_animation:
		portrait_animation.kill()
	portrait.modulate.a = 1.0
	portrait.position = Vector2(0.0, portrait_home_y)
	portrait_animation = create_tween().set_trans(Tween.TRANS_SINE)
	if pleased:
		portrait_animation.tween_property(portrait, "position:y", portrait_home_y - 12.0, 0.12)
		portrait_animation.tween_property(portrait, "position:y", portrait_home_y, 0.18)
	else:
		portrait_animation.tween_property(portrait, "position:x", -14.0, 0.08)
		portrait_animation.tween_property(portrait, "position:x", 14.0, 0.1)
		portrait_animation.tween_property(portrait, "position:x", -8.0, 0.1)
		portrait_animation.tween_property(portrait, "position:x", 0.0, 0.1)


func _show_shift_summary() -> void:
	if stage == Stage.SUMMARY:
		return
	var repair := FREEZER_REPAIR_COST if shift_number % FREEZER_SERVICE_INTERVAL == 0 else 0
	cash_cents -= shift_rent + repair
	shop_orders_served += shift_customers_served
	shop_mood_total += shift_mood_total
	_update_cash_display(false)
	var operating_cost := shift_ingredient_cost + shift_undo_fees + shift_rent + repair
	var net := shift_payments + shift_tips - shift_refunds - operating_cost
	%ShiftTitle.text = tr("Day %d complete") % shift_number
	if shift_customers_served == 0:
		%ShiftStats.text = tr("No orders served")
	else:
		var average_mood := roundi(float(shift_mood_total) / shift_customers_served)
		%ShiftStats.text = tr("%d of %d orders correct   ·   Average mood %d%%") % [shift_correct_orders, shift_customers_served, average_mood]
	%ShiftPayments.text = _format_money(shift_payments)
	%ShiftRefunds.text = _signed_money(-shift_refunds)
	%ShiftIngredients.text = _signed_money(-shift_ingredient_cost)
	%ShiftUndo.text = _signed_money(-shift_undo_fees)
	%ShiftTips.text = _signed_money(shift_tips)
	%ShiftRent.text = _signed_money(-shift_rent)
	%ShiftRepair.text = _signed_money(-repair)
	%ShiftNet.text = _signed_money(net)
	%ShiftCash.text = _format_money(cash_cents)
	_show_stage(Stage.SUMMARY)
	_save_progress()
