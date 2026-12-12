# 音频来源与授权

| 文件 | 来源 | 说明 |
|---|---|---|
| `*-special*.wav`、`*-super.wav`、`hit/block/heavy-hit/shield/roll/dash/swing-*/wave/climax/flurry-rush/flame-pulse.wav` | `tools/weapon_audio.py` 用 numpy 程序化合成 | 本项目原创，随 MIT 许可证发布 |
| `announcer-*.wav` | `tools/arcade_voice_sfx.py announcer`，macOS `say`（Reed 英语嗓音）+ ffmpeg 处理 | **占位素材**：Apple 系统嗓音仅限个人/非商业使用，商用前需替换为自有配音 |
| `vo-*.wav` | `tools/arcade_voice_sfx.py vo-` 早期以 edge-tts 合成的通用战吼（无具体台词） | **占位素材**：商用前需确认 TTS 服务条款或替换为真人配音 |

所有台词与播音员口令均为原创通用短句，不引用任何现有游戏的台词。

## 字体（assets/fonts/）
- `SmileySans-Oblique.ttf`：得意黑 Smiley Sans v2.0.1，atelierAnchor，SIL Open Font License 1.1（保留字体名 Smiley / 得意黑），未修改，许可证见 `assets/fonts/SmileySans-OFL.txt`。
- `Teko-Variable.ttf`：Teko，The Teko Project Authors，SIL Open Font License 1.1，未修改，许可证见 `assets/fonts/Teko-OFL.txt`。
