import argparse
import base64
import json
import os
import shutil
import subprocess
import sys
import urllib.error
import urllib.request
import wave
from io import BytesIO
from pathlib import Path, PurePosixPath


MODEL = "gemini-3.8-flash-tts"
API_URL = "https://generativelanguage.googleapis.com/v1beta/interactions"
MANIFEST_PATH = Path(__file__).with_name("nimroo_Manifest.txt")
OUTPUT_DIR = Path(__file__).with_name("test")


def audio_data_from_response(response: dict) -> bytes:
    output_audio = response.get("output_audio")
    if isinstance(output_audio, dict) and output_audio.get("data"):
        return base64.b64decode(output_audio["data"], validate=True)

    for step in response.get("steps", []):
        if step.get("type") != "model_output":
            continue
        for item in step.get("content", []):
            if item.get("type") == "audio" and item.get("data"):
                return base64.b64decode(item["data"], validate=True)

    raise ValueError("The Gemini response did not contain audio data")


def output_path_for(resource_path: str) -> Path:
    parts = PurePosixPath(resource_path.removeprefix("res://")).parts
    if len(parts) < 3 or parts[0] != "Audio":
        raise ValueError(f"Unexpected recording resource path: {resource_path}")
    return OUTPUT_DIR.joinpath(*parts[1:])


def request_response(api_key: str, text: str, style: str, voice: str) -> dict:
    body = {
        "model": MODEL,
        "input": [
            {
                "type": "user_input",
                "content": [
                    {
                        "type": "text",
                        "text": text,
                        "annotations": [
                            {
                                "type": "speech_metadata",
                                "style": style,
                            }
                        ],
                    }
                ],
            }
        ],
        "response_format": {"type": "audio"},
        "generation_config": {
            "speech_config": [{"voice": voice}],
        },
    }
    request = urllib.request.Request(
        API_URL,
        data=json.dumps(body, ensure_ascii=False).encode("utf-8"),
        headers={
            "Content-Type": "application/json",
            "x-goog-api-key": api_key,
        },
        method="POST",
    )
    try:
        with urllib.request.urlopen(request, timeout=180) as result:
            response = json.loads(result.read().decode("utf-8"))
    except urllib.error.HTTPError as error:
        detail = error.read().decode("utf-8", errors="replace")
        raise RuntimeError(
            f"Gemini API returned HTTP {error.code}: {detail}"
        ) from error
    return response


def validate_wav(audio: bytes) -> None:
    with wave.open(BytesIO(audio), "rb") as wav_file:
        if (
            wav_file.getnchannels() != 1
            or wav_file.getsampwidth() != 2
            or wav_file.getframerate() != 24000
        ):
            raise ValueError("Expected Gemini's 24 kHz, mono, 16-bit PCM WAV output")


def convert_to_mp3(audio: bytes, destination: Path, ffmpeg: str) -> None:
    temporary_path = destination.with_name(destination.stem + ".tmp.mp3")
    command = [
        ffmpeg,
        "-hide_banner",
        "-loglevel",
        "error",
        "-y",
        "-i",
        "pipe:0",
        "-codec:a",
        "libmp3lame",
        "-b:a",
        "128k",
        "-f",
        "mp3",
        str(temporary_path),
    ]
    try:
        subprocess.run(
            command,
            input=audio,
            stdout=subprocess.PIPE,
            stderr=subprocess.PIPE,
            check=True,
        )
        temporary_path.replace(destination)
    except subprocess.CalledProcessError as error:
        temporary_path.unlink(missing_ok=True)
        details = error.stderr.decode("utf-8", errors="replace").strip()
        raise RuntimeError(f"ffmpeg could not encode {destination.name}: {details}") from error


def save_response(response: dict, destination: Path) -> None:
    temporary_path = destination.with_name(destination.name + ".tmp")
    temporary_path.write_text(
        json.dumps(response, ensure_ascii=False, indent=2),
        encoding="utf-8",
    )
    temporary_path.replace(destination)


def main() -> int:
    parser = argparse.ArgumentParser(
        description="Generate the nimroo manifest recordings into a separate test folder."
    )
    parser.add_argument("--voice", default="Fola", help="Gemini TTS voice (default: Fola)")
    parser.add_argument(
        "--dry-run",
        action="store_true",
        help="List manifest recordings without making API calls",
    )
    parser.add_argument(
        "--overwrite",
        action="store_true",
        help="Regenerate existing response JSON and MP3 files",
    )
    parser.add_argument(
        "--from-responses",
        action="store_true",
        help="Create MP3s from saved response JSON without making API calls",
    )
    parser.add_argument(
        "--responses-only",
        action="store_true",
        help="Save API response JSON without creating MP3 files",
    )
    parser.add_argument(
        "--ffmpeg",
        help="Path to ffmpeg.exe or its containing folder (default: search PATH)",
    )
    args = parser.parse_args()
    if args.from_responses and args.responses_only:
        parser.error("--from-responses and --responses-only cannot be combined")

    with MANIFEST_PATH.open("r", encoding="utf-8") as manifest_file:
        manifest = json.load(manifest_file)
    recordings = manifest["Voices"]["Recordings"]
    jobs = []
    for resource_path, recording in recordings.items():
        text = recording.get("Text", "").strip()
        style = recording.get("Style", "").strip()
        if not text or not style:
            raise ValueError(f"Recording needs non-empty Text and Style: {resource_path}")
        jobs.append((resource_path, text, style, output_path_for(resource_path)))

    if args.dry_run:
        for resource_path, _, _, destination in jobs:
            print(
                f"{resource_path} -> "
                f"{destination.with_suffix('.response.json').relative_to(OUTPUT_DIR)} "
                f"+ {destination.relative_to(OUTPUT_DIR)}"
            )
        print(f"Dry run: {len(jobs)} recordings; no API calls made.")
        return 0

    api_key = None
    if not args.from_responses:
        api_key = os.environ.get("GEMINI_API_KEY")
        if not api_key:
            raise RuntimeError(
                "GEMINI_API_KEY is not available in this process. Set a fresh key "
                "in the process environment before making API requests."
            )

    ffmpeg = None
    if not args.responses_only:
        ffmpeg = shutil.which("ffmpeg")
        if args.ffmpeg:
            ffmpeg_path = Path(args.ffmpeg)
            if ffmpeg_path.is_dir():
                ffmpeg_path /= "ffmpeg.exe" if os.name == "nt" else "ffmpeg"
            if not ffmpeg_path.is_file():
                raise RuntimeError(f"ffmpeg executable not found: {ffmpeg_path}")
            ffmpeg = str(ffmpeg_path)
        if not ffmpeg:
            raise RuntimeError(
                "ffmpeg was not found on PATH. Install FFmpeg or pass --ffmpeg."
            )

    OUTPUT_DIR.mkdir(exist_ok=True)
    for index, (resource_path, text, style, destination) in enumerate(jobs, 1):
        destination.parent.mkdir(parents=True, exist_ok=True)
        response_path = destination.with_suffix(".response.json")
        if args.responses_only:
            if response_path.is_file() and not args.overwrite:
                print(f"[{index}/{len(jobs)}] Skipping existing {response_path.name}")
                continue
            print(f"[{index}/{len(jobs)}] Requesting {resource_path}")
            response = request_response(api_key, text, style, args.voice)
            save_response(response, response_path)
            print(f"Saved {response_path}")
            continue

        if args.from_responses:
            if not response_path.is_file():
                raise FileNotFoundError(f"Saved API response not found: {response_path}")
            with response_path.open("r", encoding="utf-8") as response_file:
                response = json.load(response_file)
            print(f"[{index}/{len(jobs)}] Decoding {response_path.name}")
        elif (
            destination.is_file()
            and response_path.is_file()
            and not args.overwrite
        ):
            print(f"[{index}/{len(jobs)}] Skipping complete {destination.name}")
            continue
        elif response_path.is_file() and not args.overwrite:
            with response_path.open("r", encoding="utf-8") as response_file:
                response = json.load(response_file)
            print(f"[{index}/{len(jobs)}] Reusing saved response for {resource_path}")
        else:
            print(f"[{index}/{len(jobs)}] Requesting {resource_path}")
            response = request_response(api_key, text, style, args.voice)
            save_response(response, response_path)

        audio = audio_data_from_response(response)
        validate_wav(audio)
        convert_to_mp3(audio, destination, ffmpeg)
        print(f"Saved {destination}")

    print(f"Finished. Test recordings are in: {OUTPUT_DIR}")
    return 0


if __name__ == "__main__":
    try:
        sys.exit(main())
    except (OSError, ValueError, RuntimeError, KeyError) as error:
        print(f"Error: {error}", file=sys.stderr)
        sys.exit(1)
