# BattleAudioController.gd - Simplified and Self-Contained
extends Node
class_name BattleAudioController

# ----------------------------------------------------------------------------
# AUDIO BUS CONFIGURATION
# ----------------------------------------------------------------------------
@export_group("Audio Bus Setup")
@export var music_bus_name: String = "Music"  # Changed from "music"
@export var weather_bus_name: String = "VFX"  # Changed from "vfx" 
@export var master_bus_name: String = "Master"

@export_group("Background Audio")
@export var background_music: AudioStream
@export var music_volume: float = 0.5
@export var auto_play: bool = true

@export_group("Weather Effects")
@export var rain_ambient: AudioStream
@export var wind_ambient: AudioStream
@export var storm_ambient: AudioStream
@export var weather_volume: float = 0.3

# ----------------------------------------------------------------------------
# SELF-CREATED AUDIO PLAYERS - No dependencies on scene structure
# ----------------------------------------------------------------------------
var music_player: AudioStreamPlayer
var weather_player: AudioStreamPlayer

# Bus indices for performance (cached on setup)
var music_bus_index: int = -1
var weather_bus_index: int = -1
var master_bus_index: int = -1

# ----------------------------------------------------------------------------
# DEPENDENCIES
# ----------------------------------------------------------------------------
var battle_events: BattleEventBus
var config: BattleMapConfig

# ----------------------------------------------------------------------------
# LIFECYCLE
# ----------------------------------------------------------------------------
func _ready() -> void:
	print("🎵 BattleAudioController: Setting up background music and weather system...")
	_create_audio_players()
	_setup_audio_buses()
	_setup_players()

func _create_audio_players() -> void:
	"""Create our own audio players instead of depending on scene structure"""
	# Create music player
	music_player = AudioStreamPlayer.new()
	music_player.name = "MusicPlayer"
	add_child(music_player)
	
	# Create weather player
	weather_player = AudioStreamPlayer.new()
	weather_player.name = "WeatherPlayer"
	add_child(weather_player)
	
	print("✅ Created self-contained audio players")

func set_services(services: Dictionary) -> void:
	"""Get config and start audio - with null safety"""
	if not services:
		print("⚠️ BattleAudioController: No services provided")
		return
	
	config = services.get("Config")
	battle_events = services.get("BattleEventBus")
	
	# Load background music from config if not set
	if not background_music and config:
		background_music = _get_music_from_config()
		if background_music:
			print("✅ Loaded background music from config")
		else:
			print("⚠️ No background music found in config")
	
	# Connect to essential battle events only
	if battle_events:
		_connect_to_essential_events()
		print("✅ Connected to essential battle events")
	else:
		print("⚠️ No BattleEventBus provided")
	
	# Start background music
	if auto_play:
		play_background_music()

func _setup_audio_buses() -> void:
	"""Setup and validate audio bus configuration"""
	print("🔊 Setting up audio buses...")
	
	# Get bus indices and validate they exist
	music_bus_index = AudioServer.get_bus_index(music_bus_name)
	weather_bus_index = AudioServer.get_bus_index(weather_bus_name)
	master_bus_index = AudioServer.get_bus_index(master_bus_name)
	
	# Validate bus setup with fallbacks
	if music_bus_index == -1:
		print("⚠️ Music bus '%s' not found! Using Master bus." % music_bus_name)
		music_bus_index = AudioServer.get_bus_index("Master")
		music_bus_name = "Master"
	else:
		print("✅ Music bus '%s' found at index %d" % [music_bus_name, music_bus_index])
	
	if weather_bus_index == -1:
		print("⚠️ Weather bus '%s' not found! Using Master bus." % weather_bus_name)
		weather_bus_index = AudioServer.get_bus_index("Master")
		weather_bus_name = "Master"
	else:
		print("✅ Weather bus '%s' found at index %d" % [weather_bus_name, weather_bus_index])
	
	if master_bus_index == -1:
		print("⚠️ Master bus '%s' not found!" % master_bus_name)
		master_bus_index = 0  # Fallback to actual Master bus
		master_bus_name = "Master"
	else:
		print("✅ Master bus '%s' found at index %d" % [master_bus_name, master_bus_index])

func _setup_players() -> void:
	"""Setup the audio players with proper bus assignment"""
	if not music_player or not weather_player:
		push_error("❌ Audio players not created properly!")
		return
	
	# Setup music player with music bus
	music_player.volume_db = linear_to_db(music_volume)
	music_player.bus = music_bus_name
	music_player.autoplay = false
	print("✅ Music player configured on '%s' bus" % music_bus_name)
	
	# Setup weather player with VFX bus
	weather_player.volume_db = linear_to_db(weather_volume)
	weather_player.bus = weather_bus_name
	weather_player.autoplay = false
	print("✅ Weather player configured on '%s' bus" % weather_bus_name)

func _get_music_from_config() -> AudioStream:
	"""Get music from BattleMapConfig"""
	if not config:
		return null
	
	var possible_names = ["battle_music", "background_music", "music", "bgm"]
	for prop_name in possible_names:
		if config.has_method("get"):
			var value = config.get(prop_name)
			if value is AudioStream:
				print("🎵 Found background music in config.%s" % prop_name)
				return value
	return null

# ----------------------------------------------------------------------------
# ESSENTIAL BATTLE EVENT INTEGRATION - Only lifecycle and cleanup
# ----------------------------------------------------------------------------

func _connect_to_essential_events() -> void:
	"""Connect only to essential battle events for cleanup"""
	if not battle_events:
		return
	
	# Battle lifecycle events for cleanup only
	if battle_events.has_signal("battle_ended"):
		battle_events.battle_ended.connect(_on_battle_ended)
	if battle_events.has_signal("battle_canceled"):
		battle_events.battle_canceled.connect(_on_battle_canceled)
	
	print("🎵 Connected to essential battle events (cleanup only)")

func _on_battle_ended(_result: Variant, _surviving_units: Array, _trigger_source: String) -> void:
	"""Clean up audio when battle ends"""
	print("🎵 Battle ended - cleaning up audio")
	fade_out_music(2.0)  # Smooth fade out
	stop_weather()

func _on_battle_canceled() -> void:
	"""Clean up audio when battle is canceled"""
	print("🎵 Battle canceled - cleaning up audio")
	stop_background_music()
	stop_weather()

# ----------------------------------------------------------------------------
# BACKGROUND MUSIC CONTROLS - Simple and consistent
# ----------------------------------------------------------------------------

func play_background_music() -> void:
	"""Start background music with null safety"""
	if not music_player:
		print("⚠️ No music player available")
		return
	
	if not background_music:
		print("⚠️ No background music assigned")
		return
	
	if music_player.playing:
		print("🎵 Background music already playing")
		return
	
	print("🎵 Playing background music on '%s' bus" % music_bus_name)
	music_player.stream = background_music
	music_player.play()
	
	# Verify it started playing
	await get_tree().process_frame
	if not music_player.playing:
		print("❌ Failed to start background music")

func stop_background_music() -> void:
	"""Stop background music with null safety"""
	if not music_player:
		print("⚠️ No music player available")
		return
	
	if music_player.playing:
		print("🔇 Stopping background music")
		music_player.stop()
	else:
		print("🔇 Background music not playing")

func set_music_volume(volume: float) -> void:
	"""Set background music volume with validation"""
	volume = clamp(volume, 0.0, 1.0)
	music_volume = volume
	
	if music_player:
		music_player.volume_db = linear_to_db(music_volume)
		print("🔊 Music volume set to %s (%s dB)" % [music_volume, music_player.volume_db])

func fade_out_music(duration: float = 2.0) -> void:
	"""Fade out background music over time"""
	if not music_player or not music_player.playing:
		print("⚠️ Cannot fade out music - not playing")
		return
	
	var current_volume = db_to_linear(music_player.volume_db)
	
	var tween = create_tween()
	tween.tween_method(
		func(vol): music_player.volume_db = linear_to_db(vol),
		current_volume,
		0.0,
		duration
	)
	tween.tween_callback(stop_background_music)
	
	print("🎵 Fading out background music over %s seconds" % duration)

# ----------------------------------------------------------------------------
# WEATHER EFFECTS - Simple ambient sounds
# ----------------------------------------------------------------------------

func play_weather(weather_type: String) -> void:
	"""Play weather ambient sound on VFX bus with null safety"""
	if not weather_player:
		print("⚠️ No weather player available")
		return
	
	if weather_type.is_empty():
		print("⚠️ Empty weather type provided")
		return
	
	var weather_stream: AudioStream = null
	
	match weather_type:
		"rain":
			weather_stream = rain_ambient
		"wind":
			weather_stream = wind_ambient
		"storm":
			weather_stream = storm_ambient
		_:
			print("⚠️ Unknown weather type: %s" % weather_type)
			return
	
	if not weather_stream:
		print("⚠️ No %s weather sound configured" % weather_type)
		return
	
	# Stop current weather first
	if weather_player.playing:
		weather_player.stop()
	
	print("🌧️ Playing %s weather on '%s' bus" % [weather_type, weather_bus_name])
	weather_player.stream = weather_stream
	weather_player.play()

func stop_weather() -> void:
	"""Stop weather effects with null safety"""
	if not weather_player:
		print("⚠️ No weather player available")
		return
	
	if weather_player.playing:
		print("☀️ Stopping weather effects")
		weather_player.stop()
	else:
		print("☀️ No weather effects playing")

func set_weather_volume(volume: float) -> void:
	"""Set weather effects volume with validation"""
	volume = clamp(volume, 0.0, 1.0)
	weather_volume = volume
	
	if weather_player:
		weather_player.volume_db = linear_to_db(weather_volume)
		print("🔊 Weather volume set to %s (%s dB)" % [weather_volume, weather_player.volume_db])

# ----------------------------------------------------------------------------
# PUBLIC API - Simple interface for BattleMap
# ----------------------------------------------------------------------------
func play_effect_sound(audio_stream: AudioStream, volume: float = 1.0) -> void:
	"""Play a one-shot effect sound on VFX bus"""
	if not audio_stream:
		print("⚠️ No audio stream provided for effect sound")
		return
	
	# Create temporary audio player for the effect
	var effect_player = AudioStreamPlayer2D.new()
	add_child(effect_player)
	
	# Configure for VFX bus
	effect_player.bus = weather_bus_name  # Reuse VFX bus
	effect_player.stream = audio_stream
	effect_player.volume_db = linear_to_db(clamp(volume, 0.0, 1.0))
	
	# Play and clean up
	effect_player.play()
	effect_player.finished.connect(func(): effect_player.queue_free())
	
	print("🔊 Playing effect sound on '%s' bus" % weather_bus_name)
func start_battle_audio(battle_config: Dictionary = {}) -> void:
	"""Start battle audio - background music and optional weather"""
	print("🎵 Starting battle audio...")
	
	# Start background music
	if not is_playing_music():
		play_background_music()
	
	# Handle weather from config
	if "weather" in battle_config:
		var weather_type = battle_config.weather
		if weather_type and weather_type != "":
			play_weather(weather_type)

func stop_battle_audio() -> void:
	"""Stop all battle audio"""
	print("🎵 Stopping battle audio...")
	stop_background_music()
	stop_weather()

func is_playing_music() -> bool:
	"""Check if background music is playing"""
	return music_player != null and music_player.playing

func is_playing_weather() -> bool:
	"""Check if weather effects are playing"""
	return weather_player != null and weather_player.playing

# ----------------------------------------------------------------------------
# DEBUG & VALIDATION
# ----------------------------------------------------------------------------

func debug_audio() -> void:
	"""Simple debug info focused on background music and weather"""
	print("=== BATTLE AUDIO DEBUG ===")
	
	print("Audio Players:")
	print("  Music player: %s" % (music_player != null))
	print("  Weather player: %s" % (weather_player != null))
	
	print("Background Music:")
	print("  - Stream assigned: %s" % (background_music != null))
	print("  - Currently playing: %s" % is_playing_music())
	print("  - Volume: %s" % music_volume)
	
	print("Weather Effects:")
	print("  - Currently playing: %s" % is_playing_weather())
	print("  - Volume: %s" % weather_volume)
	
	print("Configuration:")
	print("  - Auto play: %s" % auto_play)
	print("  - Config: %s" % (config != null))
	print("  - Events: %s" % (battle_events != null))
	print("=========================")

func get_audio_status() -> Dictionary:
	"""Get simple audio status"""
	return {
		"background_music": {
			"assigned": background_music != null,
			"playing": is_playing_music(),
			"volume": music_volume
		},
		"weather": {
			"playing": is_playing_weather(),
			"volume": weather_volume,
			"streams_available": {
				"rain": rain_ambient != null,
				"wind": wind_ambient != null,
				"storm": storm_ambient != null
			}
		},
		"players_created": {
			"music": music_player != null,
			"weather": weather_player != null
		}
	}
