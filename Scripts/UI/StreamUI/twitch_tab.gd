extends VBoxContainer

## The Twitch tab: sign-in and the list of what each event does.

const EVENTS := ["redeem", "bits", "sub", "follow", "raid"]
const ACTIONS := ["state", "toggle", "show", "hide", "throw"]
const HELP_URL := "https://dev.twitch.tv/console/apps/create"

var status := Label.new()
var connect_button := Button.new()
var rules := VBoxContainer.new()


func _ready() -> void:
	await get_tree().current_scene.ready
	var twitch = WebsocketHandler.twitch

	_label("TR_TWITCH_HELP")
	add_child(_button("TR_TWITCH_REGISTER", func(): OS.shell_open(HELP_URL)))
	var client_id := LineEdit.new()
	client_id.placeholder_text = "Client ID"
	client_id.text = Settings.theme_settings.twitch_client_id
	client_id.text_changed.connect(func(text):
		Settings.theme_settings.twitch_client_id = text.strip_edges()
		Settings.save())
	add_child(client_id)

	var auto := CheckBox.new()
	auto.text = "TR_TWITCH_AUTO"
	auto.button_pressed = Settings.theme_settings.twitch_auto_connect
	auto.toggled.connect(func(on):
		Settings.theme_settings.twitch_auto_connect = on
		Settings.save())
	add_child(auto)

	connect_button = _button("", func():
		if twitch.is_active():
			twitch.disconnect_from_twitch()
		else:
			twitch.connect_to_twitch())
	add_child(connect_button)
	add_child(_button("TR_TWITCH_SIGN_OUT", twitch.sign_out))
	status = _label("")

	add_child(HSeparator.new())
	_label("TR_TWITCH_RULES")
	add_child(rules)
	add_child(_button("TR_TWITCH_ADD", func():
		Settings.theme_settings.twitch_rules.append({event = "redeem", match = "", action = "state", target = "", amount = 1})
		Settings.save()
		_show_rules()))

	twitch.changed.connect(_refresh)
	_show_rules()
	_refresh()


func _refresh() -> void:
	var twitch = WebsocketHandler.twitch
	connect_button.text = "TR_TWITCH_DISCONNECT" if twitch.is_active() else "TR_TWITCH_CONNECT"
	status.text = tr(twitch.status) + ("\n" + twitch.user_code if twitch.user_code else "")


func _show_rules() -> void:
	for child in rules.get_children():
		child.queue_free()
	for rule in Settings.theme_settings.twitch_rules:
		var box := VBoxContainer.new()
		_choice(box, rule, "event", EVENTS, "TR_TWITCH_EVENT_")
		_field(box, rule, "match", "TR_TWITCH_MATCH")
		_choice(box, rule, "action", ACTIONS, "TR_TWITCH_ACTION_")
		_field(box, rule, "target", "TR_TWITCH_TARGET")
		var amount := SpinBox.new()
		amount.prefix = "x"
		amount.min_value = 1
		amount.max_value = 50
		amount.value = rule.get("amount", 1)
		amount.value_changed.connect(func(value):
			rule.amount = int(value)
			Settings.save())
		box.add_child(amount)
		var row := HBoxContainer.new()
		row.add_child(_button("TR_TWITCH_TEST", func(): WebsocketHandler.twitch.run_rule(rule)))
		row.add_child(_button("TR_TWITCH_REMOVE", func():
			Settings.theme_settings.twitch_rules.erase(rule)
			Settings.save()
			_show_rules()))
		box.add_child(row)
		box.add_child(HSeparator.new())
		rules.add_child(box)


func _choice(box: Control, rule: Dictionary, key: String, values: Array, prefix: String) -> void:
	var choice := OptionButton.new()
	for value in values:
		choice.add_item(prefix + value.to_upper())
	choice.select(maxi(values.find(rule.get(key)), 0))
	choice.item_selected.connect(func(i):
		rule[key] = values[i]
		Settings.save())
	box.add_child(choice)


func _field(box: Control, rule: Dictionary, key: String, hint: String) -> void:
	var field := LineEdit.new()
	field.placeholder_text = hint
	field.text = str(rule.get(key, ""))
	field.text_changed.connect(func(text):
		rule[key] = text
		Settings.save())
	box.add_child(field)


func _label(text: String) -> Label:
	var label := Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(label)
	return label


func _button(text: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.focus_mode = Control.FOCUS_NONE
	button.pressed.connect(action)
	return button
