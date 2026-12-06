
import asyncio
import os
from pathlib import Path

from dotenv import load_dotenv
from google import genai
from google.genai import types

ENV_FILE = Path(__file__).resolve().parents[1] / ".env"
load_dotenv(ENV_FILE)

client = genai.Client(
    api_key=os.getenv("GEMINI_API_KEY"),
    http_options=types.HttpOptions(api_version="v1beta"),
)

MODEL = "gemini-3.8-live"


async def main():
    config = types.LiveConnectConfig(
        response_modalities=[types.Modality.AUDIO],
        output_audio_transcription=types.AudioTranscriptionConfig(),
        system_instruction=types.Content(
            parts=[
                types.Part(
                    text=(
                        "You are VaaniSetu, a friendly AI business "
                        "assistant for Indian small merchants. "
                        "Understand Hindi and English. "
                        "Keep responses short and natural."
                    )
                )
            ]
        ),
    )

    print(f"Connecting to {MODEL}...")

    async with client.aio.live.connect(
            model=MODEL,
            config=config,
    ) as session:

        print("Gemini Live connected successfully!")

        await session.send_client_content(
            turns=types.Content(
                role="user",
                parts=[
                    types.Part(
                        text="Namaste! Introduce yourself as VaaniSetu "
                             "in one short sentence."
                    )
                ],
            )
        )

        print("Waiting for audio response...")

        async for response in session.receive():

            server_content = response.server_content

            if server_content:
                transcription = server_content.output_transcription

                if transcription and transcription.text:
                    print("VaaniSetu:", transcription.text)

                model_turn = server_content.model_turn

                if model_turn:
                    for part in model_turn.parts:
                        if part.inline_data and part.inline_data.data:
                            print(
                                "Audio received:",
                                len(part.inline_data.data),
                                "bytes"
                            )

                if server_content.turn_complete:
                    break

    print("Gemini Live test completed.")


if __name__ == "__main__":
    asyncio.run(main())
