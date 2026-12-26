# Gera os sons do aviso de crítico e de abates: voz sintetizada pelo Flite (Carnegie Mellon, licença livre), mudada de tom,
# com um impacto feito aqui por conta. Precisa de flite, ffmpeg (rubberband, libvorbis) e numpy. Uso: gerar-sons.py <pasta de saída>
import subprocess, sys, tempfile, wave
import numpy as np
RATE = 44100
OUT, TMP = sys.argv[1], tempfile.mkdtemp()
rng = np.random.default_rng(7)

def voice(text, speaker, pitch, tempo):
    subprocess.run(["flite", "-voice", speaker, "-t", text, "-o", f"{TMP}/v.wav"], check=True)
    raw = subprocess.run(["ffmpeg", "-v", "error", "-i", f"{TMP}/v.wav", "-af",
        f"silenceremove=start_periods=1:start_threshold=-40dB,aresample={RATE},rubberband=pitch={2 ** (pitch / 12)}:tempo={tempo}:formant=shifted",
        "-f", "f32le", "-ac", "1", "-"], check=True, capture_output=True).stdout
    data = np.frombuffer(raw, np.float32).astype(float)
    return data / (np.abs(data).max() + 1e-9)

def mix(*parts):
    size = max(int(at * RATE) + len(s) for at, s, _ in parts)
    out = np.zeros(size)
    for at, s, gain in parts:
        start = int(at * RATE)
        out[start:start + len(s)] += s * gain
    return out

def hit(low, length, noise):
    t = np.arange(int(length * RATE)) / RATE
    sweep = np.sin(2 * np.pi * (low * t + low * 3 * 0.05 * (1 - np.exp(-t / 0.05))))
    grain = rng.standard_normal(len(t))
    grain = np.convolve(grain, np.ones(6) / 6, "same") * np.exp(-t / 0.045)
    return sweep * np.exp(-t / (length / 4)) + noise * grain

def hall(s, amount, length=0.9):
    n = int(length * RATE)
    tail = rng.standard_normal(n) * np.exp(-np.arange(n) / (n / 5))
    tail = np.convolve(tail, np.ones(10) / 10, "same")
    size = len(s) + n - 1
    wet = np.fft.irfft(np.fft.rfft(s, size) * np.fft.rfft(tail, size), size)
    dry = np.pad(s, (0, n - 1))
    return dry + wet / np.abs(wet).max() * amount

def save(name, s):
    s = np.tanh(s / np.abs(s).max() * 1.25)
    loud = np.nonzero(np.abs(s) > 0.004)[0][-1]
    s = s[:loud].copy()
    fade = min(len(s), int(0.08 * RATE))
    s[-fade:] *= np.linspace(1, 0, fade)
    s *= 0.85 / np.abs(s).max()
    with wave.open(f"{TMP}/o.wav", "wb") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(RATE)
        w.writeframes((s * 32767).astype("<i2").tobytes())
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", f"{TMP}/o.wav", "-map_metadata", "-1", "-fflags", "+bitexact", "-c:a", "libvorbis",
        "-q:a", "4", f"{OUT}/{name}.ogg"], check=True)

# locutor grave; quanto maior a sequência, mais fundo e mais eco
for name, text, pitch, tempo, room in (
    ("abate", "Killing blow!", -1, 0.92, 0.05), ("double", "Double kill!", -1, 0.88, 0.06), ("triple", "Triple kill!", -1.5, 0.86, 0.07),
    ("multi", "Multi kill!", -1.5, 0.84, 0.08), ("monster", "Monster kill!", -2.5, 0.78, 0.12)):
    main, under = voice(text, "rms", pitch, tempo), voice(text, "rms", pitch - 5, tempo)
    save(name, hall(mix((0, hit(55, 0.2, 0.4), 0.5), (0.22, main, 1), (0.22, under, 0.12)), room))
# crítico: um "uhul" agudo depois do impacto, e só o impacto para quem não quer voz
shout = voice("Woo hoo!", "rms", 5, 1.0)
save("critico", hall(mix((0, hit(90, 0.12, 0.9), 0.5), (0.13, shout, 1)), 0.15, 0.4))
save("impacto", hit(90, 0.3, 1.1))
