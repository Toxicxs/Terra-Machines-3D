extends Node
class_name MachineAudio

var player: AudioStreamPlayer3D
var generator: AudioStreamGenerator
var playback: AudioStreamGeneratorPlayback
var active_mode := 0
var throttle := 0.0
var engine_on := false
var engine_gain := 0.0
var rpm := 700.0
var phase := 0.0
var turbo_phase := 0.0
var sample_clock := 0.0
var rattle_filter := 0.0
var scoop_envelope := 0.0
var dump_envelope := 0.0
var load_envelope := 0.0
var hydraulic_envelope := 0.0
var horn_envelope := 0.0
var horn_phase := 0.0
var start_envelope := 0.0
var stop_envelope := 0.0
var previous_engine_on := false
var rng := RandomNumberGenerator.new()

# Profiles: idle RPM, working RPM, firing pulses/revolution, exhaust body, mechanical rattle, turbo whine, overall gain.
const ENGINE_PROFILES := [
    [650.0, 2050.0, 2.0, 0.92, 0.24, 0.10, 0.92], # crawler dozer: slow, heavy diesel
    [720.0, 2200.0, 2.0, 0.74, 0.30, 0.22, 0.88], # excavator: diesel plus hydraulic whine
    [620.0, 2100.0, 3.0, 0.90, 0.22, 0.12, 0.96], # dump truck: six-cylinder truck diesel
    [760.0, 2300.0, 2.4, 0.72, 0.32, 0.27, 0.86], # wheel loader: responsive diesel
    [660.0, 2000.0, 3.0, 0.86, 0.18, 0.14, 0.88], # water tanker: loaded road diesel
    [700.0, 2200.0, 3.0, 0.76, 0.26, 0.18, 0.86], # grader: steady diesel
    [680.0, 1950.0, 2.0, 0.98, 0.34, 0.06, 0.90], # roller: low-frequency rumble
    [610.0, 2050.0, 3.0, 0.94, 0.24, 0.14, 0.98], # articulated hauler
    [760.0, 2300.0, 2.0, 0.70, 0.30, 0.25, 0.88]  # backhoe loader
]

func _ready() -> void:
    rng.randomize()
    generator = AudioStreamGenerator.new()
    generator.mix_rate = 44100
    generator.buffer_length = 0.18
    player = AudioStreamPlayer3D.new()
    player.stream = generator
    player.volume_db = -8.5
    player.unit_size = 9.0
    player.max_distance = 68.0
    player.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
    add_child(player)
    player.play()
    playback = player.get_stream_playback() as AudioStreamGeneratorPlayback

func set_engine_state(mode: int, throttle_value: float, world_position: Vector3, enabled: bool = true) -> void:
    active_mode = clampi(mode, 0, ENGINE_PROFILES.size() - 1)
    throttle = clampf(throttle_value, -1.0, 1.0) if enabled else 0.0
    if enabled and not engine_on:
        engine_gain = 0.0
        start_envelope = 1.0
        stop_envelope = 0.0
    elif not enabled and engine_on:
        stop_envelope = 1.0
    engine_on = enabled
    player.global_position = world_position

func play_scoop() -> void:
    scoop_envelope = 1.0

func play_dump() -> void:
    dump_envelope = 1.0

func play_load() -> void:
    load_envelope = 0.8

func play_hydraulic() -> void:
    hydraulic_envelope = maxf(hydraulic_envelope, 0.72)

func set_horn(pressed: bool) -> void:
    horn_envelope = 0.72 if pressed else 0.0

func _process(delta: float) -> void:
    if playback == null:
        return
    var frames := playback.get_frames_available()
    if frames <= 0:
        return
    var profile: Array = ENGINE_PROFILES[active_mode]
    var idle_rpm: float = profile[0]
    var working_rpm: float = profile[1]
    var firing_factor: float = profile[2]
    var exhaust_gain: float = profile[3]
    var rattle_gain: float = profile[4]
    var turbo_gain: float = profile[5]
    var profile_gain: float = profile[6]
    var speed_ratio := absf(throttle)
    var load_ratio := clampf(speed_ratio * 0.72 + hydraulic_envelope * 0.28, 0.0, 1.0)
    var target_rpm := idle_rpm + speed_ratio * (working_rpm - idle_rpm)
    if engine_on:
        rpm = move_toward(rpm, target_rpm, delta * (520.0 + load_ratio * 880.0))
        engine_gain = move_toward(engine_gain, 1.0, delta * 1.8)
    else:
        rpm = move_toward(rpm, 0.0, delta * 850.0)
        engine_gain = move_toward(engine_gain, 0.0, delta * 1.25)
    var firing_frequency := maxf(0.0, rpm / 60.0 * firing_factor)
    var buffer := PackedVector2Array()
    buffer.resize(frames)
    for i in range(frames):
        var t := sample_clock
        var combustion := 0.0
        var exhaust := 0.0
        var mechanical := 0.0
        var turbo := 0.0
        if engine_gain > 0.001:
            var pulse_phase := phase
            combustion = sin(pulse_phase) * 0.58 + sin(pulse_phase * 2.0 + 0.18) * 0.24 + sin(pulse_phase * 3.0 + 0.42) * 0.12
            exhaust = sin(pulse_phase * 0.5) * 0.45 + sin(pulse_phase * 1.5) * 0.16
            var irregular_idle := 0.91 + 0.055 * sin(t * 5.7) + 0.035 * sin(t * 8.9 + 0.8)
            var raw_noise := rng.randf_range(-1.0, 1.0)
            rattle_filter = lerpf(rattle_filter, raw_noise, 0.19)
            mechanical = (raw_noise - rattle_filter) * rattle_gain
            var turbo_frequency := 38.0 + rpm * 0.42
            turbo = sin(turbo_phase) * turbo_gain * (0.12 + load_ratio * 0.48)
            var exhaust_pulse := 0.72 + 0.28 * sin(t * (3.0 + speed_ratio * 2.0) + sin(t * 0.31))
            var body := (combustion * 0.58 + exhaust * exhaust_gain * 0.72 + mechanical * 0.13) * irregular_idle * exhaust_pulse
            var engine_sample := body * (0.105 + load_ratio * 0.055) * profile_gain
            engine_sample += mechanical * (0.012 + load_ratio * 0.012)
            engine_sample += turbo * 0.025
            combustion = engine_sample
            turbo_phase = fposmod(turbo_phase + TAU * turbo_frequency / generator.mix_rate, TAU)
        var transient := 0.0
        if horn_envelope > 0.001:
            var horn_tone := sin(horn_phase) * 0.58 + sin(horn_phase * 1.26 + 0.2) * 0.42
            transient += horn_tone * horn_envelope * 0.19
            horn_phase = fposmod(horn_phase + TAU * 392.0 / generator.mix_rate, TAU)
        if start_envelope > 0.001:
            var start_sweep := sin(t * (72.0 + (1.0 - start_envelope) * 210.0))
            transient += (start_sweep * 0.62 + rng.randf_range(-1.0, 1.0) * 0.38) * start_envelope * 0.16
            start_envelope = maxf(0.0, start_envelope - 1.0 / (generator.mix_rate * 1.35))
        if stop_envelope > 0.001:
            transient += (sin(t * (48.0 + stop_envelope * 35.0)) * 0.7 + rng.randf_range(-1.0, 1.0) * 0.3) * stop_envelope * 0.12
            stop_envelope = maxf(0.0, stop_envelope - 1.0 / (generator.mix_rate * 0.85))
        if scoop_envelope > 0.001:
            transient += (rng.randf_range(-1.0, 1.0) * 0.55 + sin(t * 145.0) * 0.45) * scoop_envelope * 0.10
            scoop_envelope = maxf(0.0, scoop_envelope - 1.0 / (generator.mix_rate * 0.42))
        if dump_envelope > 0.001:
            transient += (rng.randf_range(-1.0, 1.0) * 0.68 + sin(t * 82.0) * 0.32) * dump_envelope * 0.14
            dump_envelope = maxf(0.0, dump_envelope - 1.0 / (generator.mix_rate * 0.9))
        if load_envelope > 0.001:
            transient += (sin(t * 260.0) * 0.7 + rng.randf_range(-1.0, 1.0) * 0.3) * load_envelope * 0.055
            load_envelope = maxf(0.0, load_envelope - 1.0 / (generator.mix_rate * 0.22))
        if hydraulic_envelope > 0.001:
            transient += sin(t * (92.0 + load_ratio * 64.0)) * hydraulic_envelope * 0.018
            hydraulic_envelope = maxf(0.0, hydraulic_envelope - 1.0 / (generator.mix_rate * 1.1))
        var sample := clampf(combustion * engine_gain + transient, -0.78, 0.78)
        buffer[i] = Vector2(sample, sample)
        phase = fposmod(phase + TAU * firing_frequency / generator.mix_rate, TAU)
        sample_clock += 1.0 / generator.mix_rate
    playback.push_buffer(buffer)
