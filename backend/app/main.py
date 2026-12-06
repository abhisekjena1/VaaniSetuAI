import os
import base64
from pathlib import Path

from dotenv import load_dotenv
from fastapi import FastAPI, HTTPException, WebSocket, WebSocketDisconnect
from pydantic import BaseModel
from google import genai
from google.genai import types

from .gemini_live import GeminiLiveSession

ENV_FILE = Path(__file__).resolve().parents[1] / ".env"
load_dotenv(ENV_FILE)

app = FastAPI(title="VaaniSetu AI Backend")
api_key = os.getenv("GEMINI_API_KEY")
client = genai.Client(api_key=api_key) if api_key else None
MODEL = "gemini-3.8-flash"

class TestRequest(BaseModel):
    message: str = "Introduce yourself as VaaniSetu, a helpful business assistant."


class BillScanRequest(BaseModel):
    image_base64: str
    mime_type: str = "image/jpeg"

@app.post("/bill-scan")
async def bill_scan(request: BillScanRequest):
    if client is None:
        raise HTTPException(
            status_code=500,
            detail="Gemini API key is not configured."
        )

    try:
        image_bytes = base64.b64decode(
            request.image_base64,
            validate=True
        )

        if len(image_bytes) > 10 * 1024 * 1024:
            raise HTTPException(
                status_code=413,
                detail="Image must be 10 MB or smaller."
            )

        print(
            f"[BILL-SCAN] Received image: "
            f"{len(image_bytes)} bytes, MIME: {request.mime_type}"
        )

        prompt = (
            "Read this bill or receipt image. Extract only visible information. "
            "Return a concise structured summary with merchant, bill date, "
            "invoice number, line items, subtotal, tax shown, and total. "
            "Use 'Not visible' for missing fields. Do not invent values. "
            "This is an extraction preview, not a tax validation or ledger entry."
        )

        response = client.models.generate_content(
            model=MODEL,
            contents=[
                prompt,
                types.Part.from_bytes(
                    data=image_bytes,
                    mime_type=request.mime_type
                ),
            ],
        )

        extraction = response.text

        print(
            f"[BILL-SCAN] Gemini response received. "
            f"Text length: {len(extraction or '')}"
        )

        if not extraction or not extraction.strip():
            print("[BILL-SCAN] WARNING: Gemini returned empty text.")

        return {
            "success": True,
            "extraction": extraction or "No readable text found."
        }

    except HTTPException:
        raise

    except Exception as exc:
        message = str(exc).replace(api_key or "", "[REDACTED]")
        print(
            f"[BILL-SCAN] ERROR: "
            f"{type(exc).__name__}: {message[:400]}"
        )
        raise HTTPException(
            status_code=502,
            detail="Bill scan failed. Check backend logs."
        )

@app.get("/health")
async def health():
    return {"status": "ok", "service": "VaaniSetu Backend", "gemini_key_loaded": bool(api_key)}

@app.post("/gemini-test")
async def gemini_test(request: TestRequest):
    if client is None:
        raise HTTPException(status_code=500, detail="Gemini API key is not configured. Check backend/.env")
    try:
        response = client.models.generate_content(model=MODEL, contents=request.message)
        return {"success": True, "model": MODEL, "reply": response.text}
    except Exception as exc:
        error_message = str(exc)
        if api_key:
            error_message = error_message.replace(api_key, "[REDACTED]")
        print(f"Gemini API error: {type(exc).__name__}: {error_message[:500]}")
        raise HTTPException(status_code=502, detail="Gemini request failed. Check backend terminal logs.")

@app.websocket("/ws/live")
async def live_websocket(websocket: WebSocket):
    await websocket.accept()
    if not api_key:
        await websocket.send_json({"type": "error", "message": "Gemini API key is not configured on the backend."})
        await websocket.close(code=1011)
        return
    try:
        await GeminiLiveSession(api_key).run(websocket)
    except WebSocketDisconnect:
        print("VaaniSetu client disconnected.")
    except Exception as exc:
        message = str(exc).replace(api_key, "[REDACTED]") if api_key else str(exc)
        print(f"Gemini Live error: {type(exc).__name__}: {message[:500]}")
        try:
            await websocket.send_json({"type": "error", "message": f"Gemini Live connection failed: {type(exc).__name__}"})
            await websocket.close(code=1011)
        except Exception:
            pass
