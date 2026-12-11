extends RefCounted
## Original synthesized Foley. Modal bronze partials are intentionally inharmonic.
const RATE := 24000

static func sample(strike: bool) -> AudioStreamWAV:
	var duration := 1.48 if strike else 0.86
	var frames := roundi(RATE*duration)
	var pcm := PackedByteArray()
	pcm.resize(frames*2)
	var previous := 0.0
	var grit := 0.0
	var rng := RandomNumberGenerator.new()
	rng.seed = 671103
	for n in frames:
		var t := float(n)/RATE
		var u := float(n)/float(frames-1)
		var noise := rng.randf_range(-1.0,1.0)
		grit = lerpf(grit,noise,0.11)
		var value: float
		if strike:
			var body := 0.29*sin(TAU*139.0*t)*exp(-2.9*t)
			var metal := (0.19*sin(TAU*311.0*t) + 0.14*sin(TAU*433.0*t))*exp(-3.8*t)
			var edge := (0.11*sin(TAU*781.0*t)+0.12*(noise-previous))*exp(-27.0*t)
			value = (body+metal+edge)*minf(t/0.004,1.0)
		else:
			var pull := TAU*(66.0*t + 28.0*t*t)
			var creak := (0.18*sin(pull) + 0.12*sin(pull*2.37+0.8*sin(TAU*6.0*t)))
			var rattle := 0.21*grit*pow(0.5+0.5*sin(TAU*(9.0*t+9.0*t*t)),4.0)
			value = (creak+rattle)*smoothstep(0.0,0.70,u)
		previous = noise
		var tail := 1.0-smoothstep(0.82,1.0,u)
		pcm.encode_s16(n*2,roundi(clampf(value*tail,-0.63,0.63)*32767.0))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = RATE
	stream.data = pcm
	return stream
