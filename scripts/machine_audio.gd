extends Node
class_name MachineAudio

var player: AudioStreamPlayer3D
var generator: AudioStreamGenerator
var playback: AudioStreamGeneratorPlayback
var active_mode := 0
var throttle := 0.0
var phase := 0.0
var sample_clock := 0.0
var scoop_envelope := 0.0
var dump_envelope := 0.0
var load_envelope := 0.0
var rng := RandomNumberGenerator.new()

func _ready() -> void:
    rng.randomize()
    generator = AudioStreamGenerator.new()
    generator.mix_rate = 22050
    generator.buffer_length = 0.22
    player = AudioStreamPlayer3D.new()
    player.stream = generator
    player.volume_db = -11.0
    player.unit_size = 8.0
    player.max_distance = 55.0
    player.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
    add_child(player)
    player.play()
    playback = player.get_stream_playback() as AudioStreamGeneratorPlayback

func set_engine_state(mode: int, throttle_value: float, world_position: Vector3) -> void:
    active_mode = clampi(mode, 0, 2)
    throttle = clampf(throttle_value, -1.0, 1.0)
    player.global_position = world_position

func play_scoop() -> void:
    scoop_envelope = 1.0

func play_dump() -> void:
    dump_envelope = 1.0

func play_load() -> void:
    load_envelope = 0.8

func _process(delta: float) -> void:
    if playback == null:
        return
    var frames := playback.get_frames_available()
    if frames <= 0:
        return
    var buffer := PackedVector2Array()
    buffer.resize(frames)
    var base_frequency := [43.0, 37.0, 52.0][active_mode]
    var speed_ratio := absf(throttle)
    var frequency := base_frequency + speed_ratio * [31.0, 17.0, 25.0][active_mode]
    var amplitude := 0.055 + speed_ratio * 0.035
    for i in range(frames):
        var t := sample_clock
        var engine := sin(phase) * 0.72 + sin(phase * 2.01) * 0.2 + sin(phase * 3.97) * 0.08
        var pulse := 0.82 + 0.18 * sin(t * (5.0 + speed_ratio * 7.0))
        var transient := 0.0
        if scoop_envelope > 0.001:
            transient += (rng.randf_range(-1.0, 1.0) * 0.55 + sin(t * 145.0) * 0.45) * scoop_envelope * 0.11
            scoop_envelope = maxf(0.0, scoop_envelope - 1.0 / (generator.mix_rate * 0.42))
        if dump_envelope > 0.001:
            transient += (rng.randf_range(-1.0, 1.0) * 0.7 + sin(t * 82.0) * 0.3) * dump_envelope * 0.16
            dump_envelope = maxf(0.0, dump_envelope - 1.0 / (generator.mix_rate * 0.9))
        if load_envelope > 0.001:
            transient += sin(t * 260.0) * load_envelope * 0.07
            load_envelope = maxf(0.0, load_envelope - 1.0 / (generator.mix_rate * 0.22))
        var sample := clampf(engine * amplitude * pulse + transient, -0.85, 0.85)
        buffer[i] = Vector2(sample, sample)
        phase = fposmod(phase + TAU * frequency / generator.mix_rate, TAU)
        sample_clock += 1.0 / generator.mix_rate
    playback.push_buffer(buffer)
