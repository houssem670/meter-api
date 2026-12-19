import os
from itertools import count

from fastapi import FastAPI, HTTPException
from pydantic import BaseModel, Field

app = FastAPI(title="Melko Meter API", version=os.getenv("APP_VERSION", "0.1.0"))

_ids = count(1)
_readings: dict[int, dict] = {}


class ReadingIn(BaseModel):
    meter_id: str = Field(min_length=1, max_length=64)
    kwh: float = Field(ge=0)


class Reading(ReadingIn):
    id: int


@app.get("/health", tags=["ops"])
def health():
    return {"status": "ok"}


@app.get("/ready", tags=["ops"])
def ready():
    return {"status": "ready"}


@app.get("/version", tags=["ops"])
def version():
    return {"version": app.version}


@app.post("/readings", response_model=Reading, status_code=201)
def create_reading(payload: ReadingIn):
    rid = next(_ids)
    _readings[rid] = {"id": rid, **payload.model_dump()}
    return _readings[rid]


@app.get("/readings", response_model=list[Reading])
def list_readings():
    return list(_readings.values())


@app.get("/readings/{rid}", response_model=Reading)
def get_reading(rid: int):
    if rid not in _readings:
        raise HTTPException(status_code=404, detail="Relevé introuvable")
    return _readings[rid]
