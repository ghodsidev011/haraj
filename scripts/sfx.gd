extends Node
## پخش افکت‌ها و موسیقی پس‌زمینهٔ بازی (autoload «Sfx»).
## صداها در assets/sfx و موسیقی در assets/music هستند.

const SOUND_NAMES := ["tap", "click", "bid", "pass", "tick", "pop", "open", "win", "rare", "lose", "coin", "bad", "levelup"]
const MUSIC_TRACKS := {"menu": "res://assets/music/menu.ogg", "auction": "res://assets/music/auction.ogg"}
const VOICES := 6
const MUSIC_VOLUME_DB := -5.0

var _streams: Dictionary = {}
var _music_streams: Dictionary = {}
var _players: Array[AudioStreamPlayer] = []
var _music_player: AudioStreamPlayer
var _next := 0
var _current_music := ""


func _ready() -> void:
	for sound_name in SOUND_NAMES:
		var path := "res://assets/sfx/%s.wav" % sound_name
		if ResourceLoader.exists(path):
			_streams[sound_name] = load(path)
	for track in MUSIC_TRACKS:
		var music_path: String = MUSIC_TRACKS[track]
		if ResourceLoader.exists(music_path):
			var stream: AudioStream = load(music_path)
			if stream is AudioStreamOggVorbis:
				(stream as AudioStreamOggVorbis).loop = true
			_music_streams[track] = stream
	for i in VOICES:
		var player := AudioStreamPlayer.new()
		add_child(player)
		_players.append(player)
	_music_player = AudioStreamPlayer.new()
	_music_player.volume_db = MUSIC_VOLUME_DB
	add_child(_music_player)
	if GameState.has_signal("settings_changed"):
		GameState.settings_changed.connect(_on_settings_changed)
	# صدای تماس/لمس: هر دکمه‌ای که ساخته شود، لحظهٔ فشردن یک «تاک» آرام می‌دهد.
	get_tree().node_added.connect(_on_node_added)
	_hook_tree(get_tree().root)


func _on_node_added(node: Node) -> void:
	if node is BaseButton:
		_hook_button(node as BaseButton)
	elif not (node is Window):
		_hook_tree(node)


func _hook_tree(node: Node) -> void:
	for child in node.get_children():
		_on_node_added(child)


func _hook_button(button: BaseButton) -> void:
	if button.has_meta("sfx_tap_hooked"):
		return
	button.set_meta("sfx_tap_hooked", true)
	button.button_down.connect(_play_tap)


func _play_tap() -> void:
	play("tap", 0.0)


## افکت را پخش می‌کند. اگر صدا خاموش باشد یا فایل نبود، بی‌صدا رد می‌شود.
## بلندی هر افکت از قبل در tools/gen_sfx.py متعادل شده؛ پس پیش‌فرض صفر است.
func play(sound_name: String, volume_db: float = 0.0) -> void:
	if not bool(GameState.settings.get("sfx", true)):
		return
	if not _streams.has(sound_name) or _players.is_empty():
		return
	var player := _players[_next]
	_next = (_next + 1) % _players.size()
	player.stream = _streams[sound_name]
	player.volume_db = volume_db
	player.play()


## موسیقی یک صحنه را عوض می‌کند: "menu" یا "auction" یا "" برای خاموشی.
func play_music(track: String) -> void:
	_current_music = track
	if not bool(GameState.settings.get("music", true)):
		_music_player.stop()
		return
	if track == "" or not _music_streams.has(track):
		_music_player.stop()
		return
	if _music_player.playing and _music_player.stream == _music_streams[track]:
		return
	_music_player.stream = _music_streams[track]
	_music_player.play()


func _on_settings_changed() -> void:
	if bool(GameState.settings.get("music", true)):
		if _current_music != "" and not _music_player.playing:
			play_music(_current_music)
	else:
		_music_player.stop()


## لرزش کوتاه روی گوشی (اگر در تنظیمات روشن باشد).
func vibrate(ms: int = 25) -> void:
	if not bool(GameState.settings.get("vibrate", true)):
		return
	if OS.has_feature("mobile") or OS.has_feature("android") or OS.has_feature("ios"):
		Input.vibrate_handheld(ms)
