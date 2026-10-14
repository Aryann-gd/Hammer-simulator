import math
import wave
import struct
import random

SAMPLE_RATE = 44100

def create_wav(filename, samples, sample_rate=SAMPLE_RATE, channels=1):
    with wave.open(filename, 'w') as wf:
        wf.setnchannels(channels)
        wf.setsampwidth(2) # 16-bit
        wf.setframerate(sample_rate)
        
        # Normalize and convert to 16-bit integers
        max_val = max(abs(s) for s in samples) if samples else 1.0
        if max_val == 0:
            max_val = 1.0
        gain = 0.85 / max_val
        
        raw_bytes = bytearray()
        for s in samples:
            val = int(max(-32767, min(32767, s * gain * 32767)))
            raw_bytes += struct.pack('<h', val)
        wf.writeframes(raw_bytes)
    print(f"Generated {filename} ({len(samples)} samples, {len(samples)/sample_rate:.2f}s)")

# 1. Swing whoosh (smooth air rush)
def generate_swing():
    duration = 0.22
    total_samples = int(SAMPLE_RATE * duration)
    samples = []
    for i in range(total_samples):
        t = i / SAMPLE_RATE
        # Envelope: quick attack, fast decay
        env = math.sin(math.pi * (i / total_samples)) ** 2
        # Pitch sweep from 350 Hz down to 100 Hz
        freq = 350 - (250 * (i / total_samples))
        noise = (random.random() * 2 - 1) * 0.4
        tone = math.sin(2 * math.pi * freq * t) * 0.6
        samples.append((tone + noise) * env)
    return samples

# 2. Wall hit impact (punchy solid thud + subtle resonance)
def generate_hit():
    duration = 0.28
    total_samples = int(SAMPLE_RATE * duration)
    samples = []
    for i in range(total_samples):
        t = i / SAMPLE_RATE
        env = math.exp(-18 * t)
        # Thud frequency drop
        freq = 160 * math.exp(-25 * t) + 70
        thud = math.sin(2 * math.pi * freq * t)
        # Click / snap
        snap_env = math.exp(-70 * t)
        snap = (random.random() * 2 - 1) * snap_env
        samples.append((thud * 0.8 + snap * 0.5) * env)
    return samples

# 3. Wall break sound (crisp rock shatter & crunch)
def generate_break():
    duration = 0.55
    total_samples = int(SAMPLE_RATE * duration)
    samples = []
    for i in range(total_samples):
        t = i / SAMPLE_RATE
        env = math.exp(-7 * t)
        # Low rumble
        rumble = math.sin(2 * math.pi * (65 - 30 * t) * t) * 0.6
        # Crunch noise bursts
        noise = (random.random() * 2 - 1) * (0.8 + 0.2 * math.sin(40 * math.pi * t))
        samples.append((rumble + noise) * env)
    return samples

# 4. Win victory fanfare (relaxing warm marimba/chime arpeggio: C5, E5, G5, B5, C6)
def generate_win():
    duration = 2.4
    total_samples = int(SAMPLE_RATE * duration)
    samples = [0.0] * total_samples
    notes = [523.25, 659.25, 783.99, 987.77, 1046.50] # C5, E5, G5, B5, C6
    offsets = [0.0, 0.16, 0.32, 0.48, 0.64]
    
    for note, start_t in zip(notes, offsets):
        start_idx = int(start_t * SAMPLE_RATE)
        note_len = int(1.4 * SAMPLE_RATE)
        for i in range(note_len):
            idx = start_idx + i
            if idx >= total_samples:
                break
            t = i / SAMPLE_RATE
            env = math.exp(-3.5 * t)
            # Marimba/chime harmonics
            harmonic1 = math.sin(2 * math.pi * note * t)
            harmonic2 = 0.35 * math.sin(2 * math.pi * (note * 2.0) * t)
            harmonic3 = 0.15 * math.sin(2 * math.pi * (note * 3.0) * t)
            samples[idx] += (harmonic1 + harmonic2 + harmonic3) * env
    return samples

# 5. Cool relaxing ambient background music (chill warm chords, seamlessly looping, 8 seconds)
def generate_ambient():
    duration = 8.0
    total_samples = int(SAMPLE_RATE * duration)
    samples = [0.0] * total_samples
    # Chords: Cmaj7 (C4, E4, G4, B4) -> Fmaj7 (F3, A3, C4, E4)
    # 0s to 4s: Cmaj7
    chord1 = [261.63, 329.63, 392.00, 493.88]
    # 4s to 8s: Fmaj7
    chord2 = [174.61, 220.00, 261.63, 329.63]
    
    for i in range(total_samples):
        t = i / SAMPLE_RATE
        # Chord morph
        blend = 0.5 + 0.5 * math.sin(2 * math.pi * t / duration - math.pi / 2)
        # Tone from chord 1
        val1 = sum(math.sin(2 * math.pi * f * t) * (1.0 / (idx + 1)) for idx, f in enumerate(chord1))
        # Tone from chord 2
        val2 = sum(math.sin(2 * math.pi * f * t) * (1.0 / (idx + 1)) for idx, f in enumerate(chord2))
        
        # Soft warmth LFO
        lfo = 0.8 + 0.2 * math.sin(2 * math.pi * 0.5 * t)
        s = ((1.0 - blend) * val1 + blend * val2) * lfo
        samples[i] = s
        
    return samples

if __name__ == "__main__":
    import os
    out_dir = r"d:/ONGOING PROJECTS/robloxcopy/new-game-project/assets/sounds"
    os.makedirs(out_dir, exist_ok=True)
    
    create_wav(os.path.join(out_dir, "swing.wav"), generate_swing())
    create_wav(os.path.join(out_dir, "hit.wav"), generate_hit())
    create_wav(os.path.join(out_dir, "break.wav"), generate_break())
    create_wav(os.path.join(out_dir, "win.wav"), generate_win())
    create_wav(os.path.join(out_dir, "relaxing_ambient.wav"), generate_ambient())
