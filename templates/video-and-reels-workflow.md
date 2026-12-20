# Video and reels workflow

## Tools
- ffmpeg for cutting, joining, grading (LUTs) and checks. HyperFrames CLI (`hyperframes`) for animated titles, captions and cards, rendered locally.
- Optional: faster-whisper (Python) for local subtitles. Optional: a video editor with an MCP server (for example Concat), added in `opencode.json`.
- Never load raw video or audio into the AI's context: work from file metadata (`ffprobe`), transcripts and a few sampled frames.

## Folders
- Footage: [e.g. D:\Videos\<Trip or Project>]. LUTs: [path]. Music: [path, royalty free only].
- Builds and temp files go in `video-projects/`, never next to the original footage. Never modify or delete originals.

## Camera naming
| File name pattern | Camera | Log profile? | LUT |
|---|---|---|---|
| [e.g. YYYYMMDD_HHMMSS.mp4] | [phone] | [yes/no] | [file] |
| [e.g. DJI_*.MP4] | [action cam] | [D-Log M] | [file] |

## Grading
- Apply the LUT only to Log footage, at [100]% strength.
- Unify colour tags before joining clips from different cameras: `setparams=range=tv:color_primaries=bt709:color_trc=bt709:colorspace=bt709`.

## FFmpeg rules that avoid common bugs
- Don't use `zoompan` on video (drops frames). Use `scale=...:eval=frame` + `crop`.
- Drive animations with time `t`, not frame number `n`.
- Mix audio to a separate `mix.wav` first (`amix normalize=0`, then `alimiter`), then add it to the video.
- After every render check: frames = duration x fps, audio length = video length, no surprise silences (`silencedetect`), true peak below -1 dBFS (`ebur128=peak=true`).

## Style
- Formats: Reels/TikTok 1080x1920 (9:16), feed images 1080x1350 (4:5).
- Music under talking about [20] dB below the voice. Captions: [font, colour, position].
- Work in phases and stop for my approval after each.

## HyperFrames privacy
- Render locally only: `hyperframes render`. Never use `publish`, `cloud`, `lambda` or `cloudrun` (they upload the project).
