extends Node

## Twitch rules, and sign-in through to an event, against a stand-in Twitch.
## Start the stand-in first, then run this like test_app.gd:
##   node tests/twitch_fake.js 19400 &
##   HOME=<empty folder> godot --headless --path <copy> res://tests/test_twitch.tscn

const FAKE := "127.0.0.1:19400"

var failures := 0


func _ready() -> void:
	await get_tree().create_timer(2.0).timeout
	SaveAndLoad.load_file("res://DemoModels/PickleModel.pngRemix")
	await get_tree().create_timer(2.5).timeout
	test_rules()
	await test_sign_in_and_event()
	print("%d check(s) failed" % failures if failures else "All checks passed")
	get_tree().quit(1 if failures else 0)


func check(condition: bool, description: String, detail: Variant = "") -> void:
	if condition:
		print("  ok   ", description)
	else:
		failures += 1
		printerr("  FAIL ", description, " ", detail)


func test_rules() -> void:
	var twitch := preload("res://Scripts/Twitch/twitch.gd")
	var reward := "channel.channel_points_custom_reward_redemption.add"
	check(twitch.matches({event = "redeem", match = "hydrate"}, reward, {reward = {title = "Hydrate"}}), "a reward matches by name")
	check(not twitch.matches({event = "redeem", match = "Other"}, reward, {reward = {title = "Hydrate"}}), "and not another")
	check(twitch.matches({event = "bits", match = "100"}, "channel.cheer", {bits = 100}), "enough bits match")
	check(not twitch.matches({event = "bits", match = "100"}, "channel.cheer", {bits = 99}), "too few do not")
	check(twitch.matches({event = "sub"}, "channel.subscription.message", {}), "a resubscription counts")
	check(twitch.matches({event = "raid", match = ""}, "channel.raid", {viewers = 1}), "a blank minimum takes any raid")
	check(twitch.command({action = "throw", amount = 3}) == {event = "throw_random", amount = 3}, "a blank item throws any")


func test_sign_in_and_event() -> void:
	var twitch = WebsocketHandler.twitch
	twitch.auth_url = "http://" + FAKE
	twitch.api_url = "http://" + FAKE
	twitch.events_url = "ws://" + FAKE
	twitch.sign_out()
	Settings.theme_settings.twitch_client_id = "test-id"
	Settings.theme_settings.twitch_rules = [{event = "redeem", match = "Hydrate", action = "state", target = "2"}]
	Global.current_state = 0
	twitch.connect_to_twitch()
	for i in 100:
		if Global.current_state == 1:
			break
		await get_tree().create_timer(0.1).timeout
	check(twitch.status == "TR_TWITCH_ON", "signs in and subscribes", twitch.status)
	check(Global.current_state == 1, "a redeemed reward changes the state", Global.current_state)
	check(twitch._seen == ["m1"], "a repeated message is only seen once", twitch._seen)
	check(get_tree().current_scene.find_children("TwitchTab", "", true, false).size() == 1, "there is a Twitch tab")
	check(twitch._load_tokens().get("refresh_token") == "r", "the sign-in is remembered")
	twitch.sign_out()
	check(not FileAccess.file_exists(twitch.TOKEN_FILE), "signing out forgets it")
	await twitch.connect_to_twitch(false)
	check(twitch.status == "TR_TWITCH_FAILED" and twitch.user_code == "", "connecting by itself never asks to sign in", twitch.status)
	Settings.theme_settings.twitch_rules = []
