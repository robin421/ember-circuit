"""Bake the arcade announcer and fighter shout cues with a cabinet-style DSP chain.

Uses `edge-tts` when installed (zero API key) with automatic offline fallback
to macOS `say`. Set `EMBER_VOICE_TMP` to redirect intermediate audio files to
an external/custom scratch folder. Masters every clip via ffmpeg into crisp,
0ms-onset, 22050Hz 16-bit mono WAV files in assets/audio/.
"""
import asyncio
import os
from pathlib import Path
import shutil
import subprocess
import sys
import tempfile
import wave

ROOT = Path(__file__).resolve().parents[1]
OUTPUT = ROOT / "assets" / "audio"
TMP_DIR = Path(os.environ.get("EMBER_VOICE_TMP", str(Path(tempfile.gettempdir()) / "ember_voice_build")))
FFMPEG = shutil.which("ffmpeg") or "/opt/homebrew/bin/ffmpeg"
RATE = 22050

# Format: (filename_stem, text, edge_voice, rate_str, pitch_str, say_voice, echo_mode)
# echo_mode: "arcade" (short punchy cabinet/arena slapback) or "stadium" (dramatic 4-tap KO echo)
ANNOUNCER_VOICE = "Reed (英语（美国）)"
VOICE_SPECS = [
    # --- 1. Arcade announcer (original lines) ---
    ("announcer-round1", "Round One! Fight!", "en-US-ChristopherNeural", "+8%", "-8Hz", ANNOUNCER_VOICE, "arcade"),
    ("announcer-round2", "Round Two! Fight!", "en-US-ChristopherNeural", "+8%", "-8Hz", ANNOUNCER_VOICE, "arcade"),
    ("announcer-final", "Final Round! Fight!", "en-US-ChristopherNeural", "+6%", "-8Hz", ANNOUNCER_VOICE, "stadium"),
    ("announcer-fight", "Ready! Fight!", "en-US-ChristopherNeural", "+10%", "-6Hz", ANNOUNCER_VOICE, "arcade"),
    ("announcer-ko", "K! O!", "en-US-ChristopherNeural", "-6%", "-10Hz", ANNOUNCER_VOICE, "stadium"),
    ("announcer-circuit-break", "Circuit Break!", "en-US-GuyNeural", "+10%", "-4Hz", ANNOUNCER_VOICE, "stadium"),
    ("announcer-perfect", "Perfect!", "en-US-GuyNeural", "+6%", "-4Hz", ANNOUNCER_VOICE, "stadium"),
    ("announcer-counter", "Counter!", "en-US-GuyNeural", "+14%", "-2Hz", ANNOUNCER_VOICE, "arcade"),
    ("announcer-timeover", "Time Over!", "en-US-ChristopherNeural", "+4%", "-8Hz", ANNOUNCER_VOICE, "stadium"),
    ("announcer-draw", "Draw Game!", "en-US-ChristopherNeural", "+4%", "-8Hz", ANNOUNCER_VOICE, "stadium"),
    ("announcer-p1win", "Player One Wins!", "en-US-GuyNeural", "+8%", "-4Hz", ANNOUNCER_VOICE, "arcade"),
    ("announcer-p2win", "Player Two Wins!", "en-US-GuyNeural", "+8%", "-4Hz", ANNOUNCER_VOICE, "arcade"),
]

# --- 2. Six fighter vocal personas x 7 generic combat shouts = 42 cues ---
PERSONA_PROFILES = [
    # (code, edge_voice, base_rate, base_pitch, say_voice, is_female)
    ("mh", "ja-JP-KeitaNeural", "+14%", "+0Hz", "Rocko (日语（日本）)", False),
    ("mb", "ja-JP-KeitaNeural", "+4%", "-14Hz", "Grandpa (日语（日本）)", False),
    ("mf", "ja-JP-KeitaNeural", "+20%", "+8Hz", "Eddy (日语（日本）)", False),
    ("md", "ja-JP-KeitaNeural", "+8%", "-9Hz", "Reed (日语（日本）)", False),
    ("ff", "ja-JP-NanamiNeural", "+14%", "-3Hz", "Kyoko", True),
    ("fs", "ja-JP-NanamiNeural", "+20%", "+8Hz", "Flo (日语（日本）)", True),
]

for pcode, evoice, rate_s, pitch_s, svoice, is_fem in PERSONA_PROFILES:
    VOICE_SPECS.extend([
        (f"vo-{pcode}-light", "ハッ！" if not is_fem else "ヤッ！", evoice, "+26%", pitch_s, svoice, "arcade"),
        (f"vo-{pcode}-heavy", "オラァ！" if not is_fem else "セイッ！", evoice, rate_s, pitch_s, svoice, "arcade"),
        (f"vo-{pcode}-special", "必殺！破ァ！" if not is_fem else "いくわよ！破ァ！", evoice, rate_s, pitch_s, svoice, "arcade"),
        (f"vo-{pcode}-super", "覚悟しろ！超必殺！" if not is_fem else "逃がさない！超必殺！", evoice, rate_s, pitch_s, svoice, "arcade"),
        (f"vo-{pcode}-climax", "これで終わりだ！奥義解放！" if not is_fem else "決めるわ！奥義解放！", evoice, rate_s, pitch_s, svoice, "stadium"),
        (f"vo-{pcode}-hit", "ぐっ！" if not is_fem else "きゃっ！", evoice, "+22%", pitch_s, svoice, "arcade"),
        (f"vo-{pcode}-ko", "うわぁぁぁぁっ！" if not is_fem else "きゃぁぁぁぁっ！", evoice, "-10%", pitch_s, svoice, "stadium"),
    ])


def master_to_wav(raw_path: Path, out_wav: Path, echo_mode: str) -> None:
    if echo_mode == "stadium":
        af = (
            "silenceremove=start_periods=1:start_duration=0:start_threshold=-38dB:detection=peak,"
            "areverse,silenceremove=start_periods=1:start_duration=0:start_threshold=-42dB:detection=peak,areverse,"
            "highpass=f=110,equalizer=f=2200:t=q:w=1.1:g=5.5,"
            "acompressor=threshold=-18dB:ratio=5:attack=3:release=60:makeup=5,"
            "apad=pad_dur=0.65,"
            "aecho=0.82:0.72:145|290|435|580:0.48|0.28|0.15|0.08,"
            "alimiter=limit=0.95"
        )
    else:
        af = (
            "silenceremove=start_periods=1:start_duration=0:start_threshold=-38dB:detection=peak,"
            "areverse,silenceremove=start_periods=1:start_duration=0:start_threshold=-42dB:detection=peak,areverse,"
            "highpass=f=110,equalizer=f=2100:t=q:w=1.2:g=5.0,"
            "acompressor=threshold=-16dB:ratio=4.5:attack=4:release=55:makeup=4,"
            "apad=pad_dur=0.14,"
            "aecho=0.88:0.75:42|88:0.20|0.10,"
            "alimiter=limit=0.94"
        )
    subprocess.run(
        [FFMPEG, "-y", "-loglevel", "error", "-i", str(raw_path), "-af", af, "-ar", str(RATE), "-ac", "1", "-c:a", "pcm_s16le", str(out_wav)],
        check=True,
    )


def fallback_say(stem: str, text: str, say_voice: str, out_wav: Path, echo_mode: str) -> None:
    raw_aiff = TMP_DIR / f"{stem}_say.aiff"
    subprocess.run(["say", "-v", say_voice, "-r", "215", "-o", str(raw_aiff), text], check=True)
    master_to_wav(raw_aiff, out_wav, echo_mode)


async def synth_one(sem: asyncio.Semaphore, spec: tuple, edge_tts_mod) -> tuple:
    stem, text, evoice, rate_s, pitch_s, svoice, echo_mode = spec
    out_wav = OUTPUT / f"{stem}.wav"
    raw_mp3 = TMP_DIR / f"{stem}.mp3"
    async with sem:
        if edge_tts_mod is not None:
            for attempt in range(2):
                try:
                    comm = edge_tts_mod.Communicate(text, evoice, rate=rate_s, pitch=pitch_s)
                    await comm.save(str(raw_mp3))
                    if raw_mp3.exists() and raw_mp3.stat().st_size > 200:
                        await asyncio.to_thread(master_to_wav, raw_mp3, out_wav, echo_mode)
                        return stem, "edge-tts"
                except Exception:
                    if attempt == 0:
                        await asyncio.sleep(0.4)
        await asyncio.to_thread(fallback_say, stem, text, svoice, out_wav, echo_mode)
        return stem, "say-fallback"


async def run_all() -> None:
    TMP_DIR.mkdir(parents=True, exist_ok=True)
    OUTPUT.mkdir(parents=True, exist_ok=True)
    try:
        import edge_tts  # type: ignore
    except ImportError:
        edge_tts = None
    sem = asyncio.Semaphore(6)
    # `python3 tools/arcade_voice_sfx.py announcer` re-bakes only the announcer cues.
    prefix = sys.argv[1] if len(sys.argv) > 1 else ""
    specs = [spec for spec in VOICE_SPECS if spec[0].startswith(prefix)]
    results = await asyncio.gather(*(synth_one(sem, spec, edge_tts) for spec in specs))
    edge_count = sum(1 for _, src in results if src == "edge-tts")
    say_count = sum(1 for _, src in results if src == "say-fallback")

    # Verify every output WAV is valid 22050Hz mono PCM and non-empty
    for stem, _, _, _, _, _, _ in specs:
        path = OUTPUT / f"{stem}.wav"
        with wave.open(str(path), "rb") as w:
            assert w.getframerate() == RATE and w.getnchannels() == 1 and w.getnframes() > 800, f"Invalid wav: {path}"
    print(f"BAKED {len(results)} arcade voice cues (edge-tts={edge_count}, say-fallback={say_count})")


# Shout length budget (seconds) and tempo: voices must not talk over the next exchange.
SHOUT_BUDGET = {
    "light": (0.9, 1.0), "heavy": (1.0, 1.0), "hit": (0.9, 1.0), "special": (1.3, 1.15),
    "super": (1.8, 1.2), "climax": (2.4, 1.3), "ko": (1.9, 1.0),
}


def tighten(prefix: str) -> None:
    """Re-master existing shout WAVs in place: speed up long lines and fade the echo tail."""
    count = 0
    for path in sorted(OUTPUT.glob(f"{prefix}*.wav")):
        kind = path.stem.rsplit("-", 1)[-1]
        if kind not in SHOUT_BUDGET:
            continue
        limit, tempo = SHOUT_BUDGET[kind]
        with wave.open(str(path), "rb") as w:
            seconds = w.getnframes() / w.getframerate()
        if seconds <= limit:
            continue
        fade = 0.25
        af = f"atempo={tempo},atrim=0:{limit},afade=t=out:st={limit - fade}:d={fade}"
        tmp = path.with_suffix(".tight.wav")
        subprocess.run([FFMPEG, "-y", "-loglevel", "error", "-i", str(path), "-af", af, "-ar", str(RATE), "-ac", "1", "-c:a", "pcm_s16le", str(tmp)], check=True)
        tmp.replace(path)
        count += 1
    print(f"TIGHTENED {count} shout cues")


if __name__ == "__main__":
    if "--tighten" in sys.argv:
        tighten(sys.argv[sys.argv.index("--tighten") + 1] if len(sys.argv) > sys.argv.index("--tighten") + 1 else "vo-")
    else:
        asyncio.run(run_all())
