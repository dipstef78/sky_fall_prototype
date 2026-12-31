extends CanvasLayer
class_name DialogueBox

const TYPING_BEEP_SOUND = preload("res://assets/audio/sfx/terminal_script_bip.ogg")
const TYPING_BEEP_INTERVAL := 0.20

signal dialogue_started
signal dialogue_finished
signal line_advanced

@export var characters_per_second: float = 30.0

var _lines: Array[DialogueLine] = []
var _current_line_index := 0
var _is_typing := false
var _current_tween: Tween
var _typing_beep_timer := 0.0
var _typing_audio: AudioStreamPlayer

@onready var _panel: PanelContainer = $PanelContainer
@onready var _speaker_label: Label = $PanelContainer/MarginContainer/VBoxContainer/SpeakerLabel
@onready var _text_label: RichTextLabel = $PanelContainer/MarginContainer/VBoxContainer/TextLabel
@onready var _continue_label: Label = $PanelContainer/MarginContainer/VBoxContainer/ContinueLabel

var is_open: bool:
	get:
		return _panel.visible

func _ready() -> void:
	_panel.visible = false
	_typing_audio = AudioStreamPlayer.new()
	_typing_audio.name = "TerminalTypingAudio"
	_typing_audio.stream = TYPING_BEEP_SOUND
	_typing_audio.volume_db = -8.0
	add_child(_typing_audio)

func _process(delta: float) -> void:
	if not _is_typing:
		return
	_typing_beep_timer -= delta
	if _typing_beep_timer <= 0.0:
		_typing_audio.play()
		_typing_beep_timer = TYPING_BEEP_INTERVAL

func start_dialogue(lines: Array[DialogueLine]) -> void:
	if lines.is_empty():
		return

	_lines = lines.duplicate_deep()
	_current_line_index = 0
	_panel.visible = true
	dialogue_started.emit()
	_show_current_line()

func advance() -> void:
	if not _panel.visible:
		return
	if _is_typing:
		_skip_typing()
	else:
		_advance_line()

func _show_current_line() -> void:
	var line: DialogueLine = _lines[_current_line_index]
	_speaker_label.text = line.speaker_name
	_speaker_label.visible = not line.speaker_name.is_empty()
	_text_label.text = line.text
	_text_label.visible_ratio = 0.0
	_continue_label.text = "E / INVIO · MOSTRA"
	_start_typing()

func _start_typing() -> void:
	_is_typing = true
	_typing_beep_timer = 0.0
	var char_count := _text_label.get_total_character_count()
	var speed := maxf(characters_per_second, 1.0)
	var duration := maxf(float(char_count) / speed, 0.05)
	if _current_tween and _current_tween.is_valid():
		_current_tween.kill()
	_current_tween = create_tween()
	_current_tween.tween_property(_text_label, "visible_ratio", 1.0, duration)
	_current_tween.finished.connect(_on_typing_finished)

func _skip_typing() -> void:
	if _current_tween and _current_tween.is_valid():
		_current_tween.kill()
	_typing_audio.stop()
	_text_label.visible_ratio = 1.0
	_is_typing = false
	_continue_label.text = "E / INVIO · CONTINUA"

func _on_typing_finished() -> void:
	_is_typing = false
	_typing_audio.stop()
	_continue_label.text = "E / INVIO · CONTINUA"

func _advance_line() -> void:
	_current_line_index += 1
	line_advanced.emit()
	if _current_line_index >= _lines.size():
		_close()
	else:
		_show_current_line()

func _close() -> void:
	if _current_tween and _current_tween.is_valid():
		_current_tween.kill()
	_typing_audio.stop()
	_panel.visible = false
	_lines.clear()
	_current_line_index = 0
	dialogue_finished.emit()
