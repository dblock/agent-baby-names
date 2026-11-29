# Promo

[`video.mp4`](video.mp4) is a 30-second promo, "Agents Are People Too", with captions in [`captions.srt`](captions.srt).

It shows real Claude Code and GitHub Copilot CLI sessions named by the `pick` strategy, filmed on [#41](https://github.com/dblock/agent-baby-names/pull/41) at `bcb8fa5`: a bug fixer, a feature builder, and a deep researcher on a stand-in issue #26, "Choose a Redis client", in a throwaway `hello-world` repository.

## Sources

- [`script.json`](script.json) holds the narration, scenes, voice, and timing.
- [`scenes`](scenes) holds one HTML page for each scene.
- [`shots`](shots) holds the cropped terminal screenshots of the sessions, recorded with [VHS](https://github.com/charmbracelet/vhs), and the logo.
- [`music.py`](music.py) synthesizes the background music with NumPy, without samples.

## Rebuilding

The video is built with the [explain-with-video](https://github.com/dblock/dotfiles/tree/master/agents/skills/explain-with-video) skill, which needs Node.js, `ffmpeg`, and an ElevenLabs API key for the George voice.

```sh
cd promo
npm init -y && npm install playwright-core
node ~/source/dotfiles/agents/skills/explain-with-video/scripts/make.mjs . all
```

This writes `out/video.mp4` with the narration only. Generate music of the same length and mix it in at a lower level, ducked under the voice.

```sh
seconds="$(ffprobe -v error -show_entries format=duration -of csv=p=0 out/video.mp4)"
python3 music.py "$seconds" out/music.wav
ffmpeg -i out/video.mp4 -i out/music.wav -filter_complex "[0:a]asplit=2[v][sc];[1:a]volume=0.35,afade=t=out:st=$(echo "$seconds - 1.8" | bc):d=1.8[m];[m][sc]sidechaincompress=threshold=0.05:ratio=3:attack=30:release=500[md];[v][md]amix=inputs=2:duration=first:normalize=0[a]" -map 0:v -map "[a]" -c:v copy -c:a aac -b:a 160k -movflags +faststart video.mp4
```
