extends Control
## Main Menu screen (Chơi mới / Tiếp tục / Thoát) using the project's Normal BG layers.

@onready var continue_btn: Button = $CenterBox/VBox/ContinueButton
@onready var new_game_btn: Button = $CenterBox/VBox/NewGameButton
@onready var quit_btn: Button = $CenterBox/VBox/QuitButton
@onready var save_info_label: Label = $CenterBox/VBox/SaveInfoLabel
@onready var fade_rect: ColorRect = $FadeRect

var _loading: bool = false


func _ready() -> void:
	get_tree().paused = false
	Engine.time_scale = 1.0
	GameState.is_paused = false
	GameState.is_shop_open = false
	GameState.is_transitioning = false

	var has_save: bool = GameState.has_save()
	continue_btn.disabled = not has_save
	save_info_label.text = "Da tim thay ban luu — san sang tiep tuc!" if has_save else "Chua co ban luu nao."

	continue_btn.pressed.connect(_on_continue_pressed)
	new_game_btn.pressed.connect(_on_new_game_pressed)
	quit_btn.pressed.connect(_on_quit_pressed)

	fade_rect.color.a = 1.0
	var tw: Tween = create_tween()
	tw.tween_property(fade_rect, "color:a", 0.0, 0.35)


func _on_continue_pressed() -> void:
	if _loading:
		return
	if GameState.load_game():
		_loading = true
		_fade_to_scene(GameState.current_scene)


func _on_new_game_pressed() -> void:
	if _loading:
		return
	_loading = true
	GameState.reset_new_game()
	_fade_to_scene(GameState.DEFAULT_MAP_SCENE)


func _on_quit_pressed() -> void:
	get_tree().quit()


func _fade_to_scene(path: String) -> void:
	var tw: Tween = create_tween()
	tw.tween_property(fade_rect, "color:a", 1.0, 0.28)
	tw.tween_callback(func(): get_tree().change_scene_to_file(path))
