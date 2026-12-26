<div align="center">
    <img src="src/melodius/public/logo2.png"><br>
</div>

---

* Focus on transcribing accurate melodies from provided media and produce clear and accurate MIDIs
* Powered by SheetSage2

## Requirements

- [uv](https://docs.astral.sh/uv/)
- `ffmpeg`

## Run

Run directly with `uvx`:
```bash
uvx --from git+https://github.com/mathakim29/melodius melodius
```

Then open `http://127.0.0.1:8115` in your browser.

### Environment Variables

- `HOST`: Bind address (default: `127.0.0.1`)
- `PORT`: Server port (default: `8115`)

### Transcribe a URL

```bash
curl -X POST http://127.0.0.1:8115/transcribe \
  -F "url=https://example.com/audio-or-video"
```

The response includes a job identifier and a URL for the generated MIDI file.
