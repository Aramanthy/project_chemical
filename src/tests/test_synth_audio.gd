extends TestCase

var audio: SynthAudio

func before_each() -> void:
	audio = SynthAudio.new()
	var tree: SceneTree = Engine.get_main_loop()
	tree.root.add_child(audio)

func _cleanup() -> void:
	if audio and audio.get_parent():
		audio.get_parent().remove_child(audio)
		audio.free()

func test_synthesizes_all_sound_clips_with_non_empty_pcm() -> void:
	for sound_id in SynthAudio.SOUND_IDS:
		var clip: AudioStreamWAV = audio.get_clip(sound_id)
		assert_true(clip != null, "Missing clip: " + sound_id)
		assert_true(clip.data.size() > 100, "Clip data too small: " + sound_id)
		assert_eq(clip.mix_rate, SynthAudio.SAMPLE_RATE)
	_cleanup()

func test_play_and_mute_run_cleanly_in_headless() -> void:
	for sound_id in SynthAudio.SOUND_IDS:
		assert_true(audio.play(sound_id), "Expected play() true for " + sound_id)
	assert_false(audio.play("nonexistent_sfx"))

	audio.set_muted(true)
	assert_true(audio.muted)
	assert_true(audio.play("mine_ping"))
	audio.set_muted(false)
	assert_false(audio.muted)
	_cleanup()
