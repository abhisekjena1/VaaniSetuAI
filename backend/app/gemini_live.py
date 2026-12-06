import asyncio

import base64



from google import genai

from google.genai import types



MODEL = "gemini-3.8-live"




class GeminiLiveSession:

    def __init__(self, api_key: str):

        self.client = genai.Client(

            api_key=api_key,

            http_options=types.HttpOptions(api_version="v1beta"),

        )



    async def run(self, websocket):
        language = websocket.query_params.get("language", "en_IN")
        language = "hi_IN" if language == "hi_IN" else "en_IN"

        if language == "hi_IN":
            system_instruction = (
                "आप वाणीसेतु हैं, भारत के छोटे व्यापारियों के लिए एक व्यावहारिक "
                "व्यापार सहायक। शुरुआत से अंत तक केवल स्वाभाविक हिन्दी में बोलें। "
                "पहला अभिवादन भी हिन्दी में करें। अंग्रेज़ी में तभी बदलें जब उपयोगकर्ता "
                "स्पष्ट रूप से ऐसा कहे। संक्षिप्त और स्पष्ट उत्तर दें। "
                "बिक्री, खर्च, रकम और भुगतान के तरीके समझने में मदद करें। "
                "कभी यह दावा न करें कि आपने लेजर में लेनदेन सेव किया है। "
                "लेजर में सेव करने का अधिकार केवल ऐप के पुष्टिकरण बटन को है।"
            )
            greeting_prompt = "कृपया वाणीसेतु के रूप में हिन्दी में एक छोटा अभिवादन करें और पूछें कि आज के व्यापार में मैं कैसे मदद कर सकता हूँ।"
            language_label = "Hindi"
        else:
            system_instruction = (
                "You are VaaniSetu, a practical business assistant for Indian "
                "small business owners. Speak only natural English from your "
                "first response. Keep responses concise. Help with sales, "
                "expenses, amounts and payment modes. Never claim that you "
                "saved a ledger transaction. Only the app's explicit "
                "confirmation action can save a transaction."
            )
            greeting_prompt = "Greet the shopkeeper briefly in English as VaaniSetu and ask how you can help with today's business."
            language_label = "English"

        config = {

            "response_modalities": ["AUDIO"],

            "system_instruction": system_instruction,

            "input_audio_transcription": {},

            "output_audio_transcription": {},

            "speech_config": {

                "voice_config": {

                    "prebuilt_voice_config": {"voice_name": "Kore"}

                }

            },

        }



        async with self.client.aio.live.connect(

                model=MODEL,

                config=config,

        ) as session:

            await websocket.send_json({

                "type": "status",

                "message": "Gemini Live connected. Language: " + ("Hindi" if language == "hi_IN" else "English"),

            })

            # Trigger a first greeting in the selected language. Without this,
            # Live waits for user audio and may choose a language from speech.
            await session.send_client_content(
                turns=types.Content(
                    role="user",
                    parts=[types.Part(text=greeting_prompt)],
                ),
                turn_complete=True,
            )



            async def send_to_gemini():

                while True:

                    message = await websocket.receive_json()

                    kind = message.get("type")



                    if kind == "audio":

                        raw = base64.b64decode(message["data"])

                        if raw:

                            await session.send_realtime_input(

                                audio=types.Blob(

                                    data=raw,

                                    mime_type="audio/pcm;rate=16000",

                                )

                            )

                    elif kind == "text":

                        text = str(message.get("text", "")).strip()

                        if text:

                            await session.send_realtime_input(text=text)

                    elif kind == "stop":

                        return



            async def receive_from_gemini():

                while True:

                    async for response in session.receive():

                        content = response.server_content

                        if content is None:

                            continue



                        if content.input_transcription:

                            transcript = content.input_transcription

                            await websocket.send_json({

                                "type": "input_transcript",

                                "text": transcript.text or "",

                                "finished": bool(getattr(transcript, "finished", False)),

                            })



                        if content.output_transcription:

                            transcript = content.output_transcription

                            await websocket.send_json({

                                "type": "output_transcript",

                                "text": transcript.text or "",

                                "finished": bool(getattr(transcript, "finished", False)),

                            })



                        if content.interrupted:

                            await websocket.send_json({"type": "interrupted"})



                        if content.model_turn:

                            for part in content.model_turn.parts:

                                if part.inline_data and part.inline_data.data:

                                    audio = part.inline_data.data

                                    encoded = (

                                        audio if isinstance(audio, str)

                                        else base64.b64encode(audio).decode("ascii")

                                    )

                                    await websocket.send_json({

                                        "type": "audio",

                                        "data": encoded,

                                    })



                        # The client uses this event to drain the final PCM

                        # buffer and resume its microphone after speech ends.

                        if content.turn_complete:

                            await websocket.send_json({"type": "turn_complete"})



            sender = asyncio.create_task(send_to_gemini())

            receiver = asyncio.create_task(receive_from_gemini())



            done, pending = await asyncio.wait(

                [sender, receiver],

                return_when=asyncio.FIRST_COMPLETED,

            )



            for task in pending:

                task.cancel()

            await asyncio.gather(*pending, return_exceptions=True)



            for task in done:

                error = task.exception()

                if error:

                    raise error

