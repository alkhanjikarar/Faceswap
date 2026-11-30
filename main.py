import os, urllib.request
import replicate
from fastapi import FastAPI, UploadFile, File, HTTPException
from fastapi.responses import Response

# انسخ اسم الموديل (مع النسخة إذا طلبها) من صفحة الموديل في replicate.com
MODEL = os.getenv("SWAP_MODEL", "cdingram/face-swap")
# أسماء حقول الإدخال تختلف من موديل لآخر، راجع صفحة الموديل
FIELD_TARGET = os.getenv("FIELD_TARGET", "input_image")
FIELD_FACE = os.getenv("FIELD_FACE", "swap_image")

app = FastAPI()

@app.post("/swap")
async def swap(face: UploadFile = File(...), target: UploadFile = File(...)):
    try:
        out = replicate.run(MODEL, input={FIELD_TARGET: target.file, FIELD_FACE: face.file})
        if hasattr(out, "read"):
            data = out.read()
        else:
            data = urllib.request.urlopen(str(out)).read()
        return Response(content=data, media_type="image/png")
    except Exception as e:
        raise HTTPException(status_code=500, detail=str(e))
