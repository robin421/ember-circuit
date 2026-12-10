"""Bake hot-blooded arcade announcer & fighter voice lines with NeoGeo/CPS2 DSP.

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
VOICE_SPECS = [
    # --- 1. Booming English Arcade Announcer (9 cues) ---
    ("announcer-round1", "Round One! Ready, Fight!", "en-US-ChristopherNeural", "+8%", "-8Hz", "Reed (英语（美国）)", "arcade"),
    ("announcer-fight", "Ready! Fight!", "en-US-ChristopherNeural", "+10%", "-6Hz", "Reed (英语（美国）)", "arcade"),
    ("announcer-ko", "K! O!", "en-US-ChristopherNeural", "-6%", "-10Hz", "Rocko (英语（美国）)", "stadium"),
    ("announcer-super-finish", "Super Combo Finish!", "en-US-GuyNeural", "+10%", "-4Hz", "Reed (英语（美国）)", "stadium"),
    ("announcer-perfect", "Perfect!", "en-US-GuyNeural", "+6%", "-4Hz", "Reed (英语（美国）)", "stadium"),
    ("announcer-counter", "Counter!", "en-US-GuyNeural", "+14%", "-2Hz", "Reed (英语（美国）)", "arcade"),
    ("announcer-timeover", "Time Over!", "en-US-ChristopherNeural", "+4%", "-8Hz", "Rocko (英语（美国）)", "stadium"),
    ("announcer-p1win", "Player One Wins!", "en-US-GuyNeural", "+8%", "-4Hz", "Reed (英语（美国）)", "arcade"),
    ("announcer-p2win", "Player Two Wins!", "en-US-GuyNeural", "+8%", "-4Hz", "Reed (英语（美国）)", "arcade"),

    # --- 2. Iconic Japanese KOF / SF Cheat & Dash Move Callouts (Male & Female, 20 cues) ---
    ("vo-tatsumaki-m", "竜巻旋風脚！", "ja-JP-KeitaNeural", "+14%", "+2Hz", "Rocko (日语（日本）)", "arcade"),
    ("vo-tatsumaki-f", "竜巻旋風脚！", "ja-JP-NanamiNeural", "+14%", "+4Hz", "Kyoko", "arcade"),
    ("vo-genei-m", "幻影脚！おりゃおりゃおりゃぁ！", "ja-JP-KeitaNeural", "+22%", "+4Hz", "Rocko (日语（日本）)", "arcade"),
    ("vo-genei-f", "幻影脚！おりゃおりゃおりゃぁ！", "ja-JP-NanamiNeural", "+22%", "+6Hz", "Kyoko", "arcade"),
    ("vo-hien-m", "飛燕龍神脚！", "ja-JP-KeitaNeural", "+12%", "+4Hz", "Rocko (日语（日本）)", "stadium"),
    ("vo-hien-f", "飛燕龍神脚！", "ja-JP-NanamiNeural", "+12%", "+6Hz", "Kyoko", "stadium"),

    ("vo-aragami-m", "ボディが甘いぜ！くらえぇ！", "ja-JP-KeitaNeural", "+12%", "-2Hz", "Rocko (日语（日本）)", "arcade"),
    ("vo-aragami-f", "ボディが甘いぜ！くらえぇ！", "ja-JP-NanamiNeural", "+12%", "+2Hz", "Kyoko", "arcade"),
    ("vo-orochinagi-m", "燃え尽きろ！大蛇薙！", "ja-JP-KeitaNeural", "+8%", "-4Hz", "Rocko (日语（日本）)", "stadium"),
    ("vo-orochinagi-f", "燃え尽きろ！大蛇薙！", "ja-JP-NanamiNeural", "+8%", "+4Hz", "Kyoko", "stadium"),

    ("vo-yaotome1-m", "遊びは終わりだ！", "ja-JP-KeitaNeural", "+10%", "-8Hz", "Reed (日语（日本）)", "arcade"),
    ("vo-yaotome1-f", "遊びは終わりだ！", "ja-JP-NanamiNeural", "+10%", "-2Hz", "Kyoko", "arcade"),
    ("vo-yaotome2-m", "泣け！叫べ！", "ja-JP-KeitaNeural", "+14%", "-6Hz", "Reed (日语（日本）)", "arcade"),
    ("vo-yaotome2-f", "泣け！叫べ！", "ja-JP-NanamiNeural", "+14%", "+2Hz", "Kyoko", "arcade"),
    ("vo-yaotome3-m", "そして、死ねぇ！", "ja-JP-KeitaNeural", "+6%", "-10Hz", "Reed (日语（日本）)", "stadium"),
    ("vo-yaotome3-f", "そして、死ねぇ！", "ja-JP-NanamiNeural", "+6%", "-2Hz", "Kyoko", "stadium"),

    ("vo-rush-fist-m", "逃がさん！喰らえ！", "ja-JP-KeitaNeural", "+18%", "+0Hz", "Rocko (日语（日本）)", "arcade"),
    ("vo-rush-fist-f", "逃がさん！喰らえ！", "ja-JP-NanamiNeural", "+18%", "+4Hz", "Kyoko", "arcade"),
    ("vo-rush-kick-m", "いくぜ！旋風脚！", "ja-JP-KeitaNeural", "+18%", "+2Hz", "Rocko (日语（日本）)", "arcade"),
    ("vo-rush-kick-f", "いくぜ！旋風脚！", "ja-JP-NanamiNeural", "+18%", "+5Hz", "Kyoko", "arcade"),
]

# --- 3. 6 Fighter Vocal Personas x 7 Combat Lines = 42 Cues ---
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
    results = await asyncio.gather(*(synth_one(sem, spec, edge_tts) for spec in VOICE_SPECS))
    edge_count = sum(1 for _, src in results if src == "edge-tts")
    say_count = sum(1 for _, src in results if src == "say-fallback")

    # Verify every output WAV is valid 22050Hz mono PCM and non-empty
    for stem, _, _, _, _, _, _ in VOICE_SPECS:
        path = OUTPUT / f"{stem}.wav"
        with wave.open(str(path), "rb") as w:
            assert w.getframerate() == RATE and w.getnchannels() == 1 and w.getnframes() > 800, f"Invalid wav: {path}"
    print(f"BAKED {len(results)} arcade voice cues (edge-tts={edge_count}, say-fallback={say_count})")


if __name__ == "__main__":
    asyncio.run(run_all())
