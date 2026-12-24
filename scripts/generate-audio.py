#!/usr/bin/env python3
"""Generate the BLOCK EXPRESS test audio assets (WAV) and their manifest.

Every cue from src/shared/Game/AudioDefs.luau has a short synthetic tone WAV in
assets/BLOCK_EXPRESS/audio/. These files are ready to upload to Roblox before phase 8; in game
the client plays built-in rbxasset test sounds until the uploaded ids replace them.

Usage: python3 scripts/generate-audio.py
"""

import json
import math
import os
import random
import struct
import wave

SAMPLE_RATE = 22050
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT_DIR = os.path.join(ROOT, "assets", "BLOCK_EXPRESS", "audio")

# cue: (duration, tones, style, category, description)
CUES = {
    "ui_click": (0.08, [880.0], "blip", "ui", "Clic d'interface"),
    "ui_open": (0.12, [520.0, 660.0], "rise", "ui", "Ouverture de panneau"),
    "quest_complete": (0.40, [523.25, 659.25, 783.99], "arp", "ui", "Quete terminee"),
    "quest_claim": (0.35, [659.25, 880.0], "arp", "ui", "Recompense reclamee"),
    "harvest": (0.12, [180.0], "thud", "world", "Coup de maillet"),
    "chest": (0.35, [392.0, 523.25, 659.25], "arp", "world", "Ouverture de coffre"),
    "totem": (0.30, [440.0, 554.37], "chime", "world", "Totem active"),
    "secret_solved": (0.60, [392.0, 493.88, 587.33, 783.99], "chord", "world", "Secret resolu"),
    "event_warning": (0.40, [330.0], "pulse", "ambience", "Alerte evenement"),
    "event_active": (0.50, [440.0, 660.0], "rise", "ambience", "Debut Pluie de spores"),
    "event_ending": (0.40, [660.0, 330.0], "fall", "ambience", "Fin Pluie de spores"),
    "echo_discovered": (0.25, [784.0], "chime", "echo", "Espece decouverte"),
    "echo_curious": (0.30, [600.0, 800.0], "rise", "echo", "Echo curieux"),
    "echo_leave": (0.25, [500.0, 300.0], "fall", "echo", "Echo qui repart"),
    "echo_tame": (0.60, [523.25, 659.25, 783.99, 1046.5], "arp", "echo", "Apprivoisement reussi"),
    "echo_cry_common": (0.25, [440.0], "cry", "echo", "Cri commun"),
    "echo_cry_rare": (0.35, [660.0, 880.0], "cry", "echo", "Cri rare"),
    "echo_cry_epic": (0.50, [700.0, 900.0, 1100.0], "shimmer", "echo", "Cri epique"),
    "echo_cry_legendary": (0.80, [220.0, 330.0, 440.0, 660.0], "chord", "echo", "Cri legendaire"),
    "train_whistle": (0.70, [600.0, 720.0], "whistle", "train", "Sifflet du convoi"),
    "ambience_foret": (2.00, [220.0, 330.0, 440.0], "ambience", "ambience", "Ambiance Foret"),
    "ambience_desert": (2.00, [196.0, 293.66, 392.0], "ambience", "ambience", "Ambiance Desert"),
    "ambience_glace": (2.00, [261.63, 392.0, 523.25], "ambience", "ambience", "Ambiance Royaume glace"),
    "ambience_celestes": (2.00, [329.63, 493.88, 659.25], "ambience", "ambience", "Ambiance Iles celestes"),
    "ambience_volcan": (2.00, [146.83, 220.0, 293.66], "ambience", "ambience", "Ambiance Monde volcanique"),
}


def synth(duration, tones, style):
    total = int(round(duration * SAMPLE_RATE))
    samples = []
    rng = random.Random(hash((style, tuple(tones), duration)) & 0xFFFFFFFF)
    for index in range(total):
        t = index / SAMPLE_RATE
        progress = t / max(duration, 1e-6)
        envelope = min(1.0, progress * 12.0) * max(0.0, 1.0 - progress) ** 1.3
        if style == "ambience":
            envelope = min(1.0, progress * 4.0) * min(1.0, (1.0 - progress) * 4.0) * 0.55
            value = 0.0
            for voice, freq in enumerate(tones):
                value += math.sin(2 * math.pi * freq * t + voice) * (0.25 / (voice + 1))
            value += (rng.random() * 2 - 1) * 0.06
        elif style == "whistle":
            vibrato = math.sin(2 * math.pi * 5.0 * t) * 12.0
            value = sum(math.sin(2 * math.pi * (freq + vibrato) * t) for freq in tones) / len(tones)
        elif style == "chord":
            value = sum(math.sin(2 * math.pi * freq * t) for freq in tones) / len(tones)
        elif style == "arp":
            step = int(progress * len(tones))
            step = min(len(tones) - 1, step)
            freq = tones[step]
            local = (progress * len(tones)) % 1.0
            value = math.sin(2 * math.pi * freq * t) * (1.0 - local * 0.6)
        elif style == "rise":
            freq = tones[0] + (tones[-1] - tones[0]) * progress
            value = math.sin(2 * math.pi * freq * t)
        elif style == "fall":
            freq = tones[0] + (tones[-1] - tones[0]) * progress
            value = math.sin(2 * math.pi * freq * t)
        elif style == "pulse":
            value = math.sin(2 * math.pi * tones[0] * t) * (0.5 + 0.5 * math.sin(2 * math.pi * 6 * t))
        elif style == "thud":
            value = math.sin(2 * math.pi * tones[0] * t) * 0.7 + (rng.random() * 2 - 1) * 0.3 * (1 - progress)
        elif style == "shimmer":
            value = 0.0
            for voice, freq in enumerate(tones):
                value += math.sin(2 * math.pi * freq * t + math.sin(2 * math.pi * 4 * t + voice)) * (
                    0.5 / (voice + 1)
                )
            value /= len(tones)
        elif style == "cry":
            freq = tones[0] + (tones[-1] - tones[0]) * (progress ** 0.6)
            value = math.sin(2 * math.pi * freq * t) + 0.25 * math.sin(2 * math.pi * freq * 2 * t)
            value /= 1.25
        elif style == "chime":
            value = sum(math.sin(2 * math.pi * freq * t) for freq in tones) / len(tones)
            value *= 0.6 + 0.4 * math.cos(2 * math.pi * 8 * t)
        else:
            freq = tones[0]
            value = math.sin(2 * math.pi * freq * t)
        sample = max(-1.0, min(1.0, value * envelope * 0.72))
        samples.append(int(round(sample * 32767)))
    return samples


def write_wav(path, samples):
    with wave.open(path, "wb") as handle:
        handle.setnchannels(1)
        handle.setsampwidth(2)
        handle.setframerate(SAMPLE_RATE)
        handle.writeframes(b"".join(struct.pack("<h", s) for s in samples))


def main():
    os.makedirs(OUT_DIR, exist_ok=True)
    manifest = {"sampleRate": SAMPLE_RATE, "channels": 1, "bits": 16, "cues": []}
    for cue, (duration, tones, style, category, description) in CUES.items():
        samples = synth(duration, tones, style)
        filename = cue + ".wav"
        write_wav(os.path.join(OUT_DIR, filename), samples)
        peak = max(1, max(abs(s) for s in samples))
        manifest["cues"].append(
            {
                "cue": cue,
                "file": filename,
                "duration": duration,
                "sampleRate": SAMPLE_RATE,
                "channels": 1,
                "bits": 16,
                "peak": round(peak / 32767, 4),
                "category": category,
                "description": description,
            }
        )
    manifest_path = os.path.join(OUT_DIR, "audio-manifest.json")
    with open(manifest_path, "w", encoding="utf-8") as handle:
        json.dump(manifest, handle, indent=2, ensure_ascii=False)
        handle.write("\n")
    print(f"Generated {len(CUES)} audio cues in {OUT_DIR}")


if __name__ == "__main__":
    main()
