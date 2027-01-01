import os, tempfile, io, json
from unittest.mock import patch, AsyncMock
import pytest
from fastapi.testclient import TestClient
from PIL import Image
import main

@pytest.fixture()
def client(tmp_path,monkeypatch):
    main.rates.clear()
    monkeypatch.setenv("FEEDBACK_DB",str(tmp_path/"private.db"))
    monkeypatch.delenv("OPENAI_API_KEY",raising=False)
    with TestClient(main.app) as c:
        yield c

food=dict(name="Dal",grams=50,calories=110,protein=6,carbs=17,fat=2,confidence=.7)
def photo(c):
    buf=io.BytesIO()
    Image.new("RGB",(50,50)).save(buf,"JPEG")
    return c.post("/scan",content=buf.getvalue(),headers={"Content-Type":"image/jpeg"})

def test_limits(client):
    for _ in range(10):
        assert client.post("/report",json={"items":[]}).status_code==422
    assert client.post("/report",json={}).status_code==429

def test_inputs(client):
    assert client.post("/scan",json={}).status_code==415
    for size,status in [(100,422),(4000001,413)]:
        assert client.post("/scan",content=b"x"*size,headers={"Content-Type":"image/jpeg"}).status_code==status
    assert photo(client).status_code==503
    for bad in [dict(grams=-1),dict(name=" "),dict(secret="no"),dict(confidence=2)]:
        assert client.post("/report",json={"items":[food|bad]}).status_code==422

@pytest.mark.parametrize("status,items,code",[("non_food",[],200),("unclear",[],200),("food",[food],200),("food",[],502),("food",[food|dict(extra=1)],502)])
def test_scan(client,status,items,code):
    output=dict(type="output_text",text=json.dumps(dict(status=status,items=items)))
    with patch.object(main,"provider",AsyncMock(return_value={"output":[dict(type="message",content=[output])]})) as p:
        assert photo(client).status_code==code
        payload=p.await_args.args[2]
        assert payload["store"] is False and payload["text"]["format"]["strict"]

def test_report(client):
    with patch.object(main,"provider",AsyncMock(return_value={"choices":[{"message":{"content":"Summary"}}]})) as p:
        assert client.post("/report",json={"items":[food]}).json()["report"]=="Summary"
        assert json.loads(p.await_args.args[2]["messages"][1]["content"])[0]["protein"]==3

def test_flags(client):
    response=client.post("/feedback",json=dict(items=[food],reason="Wrong",report=""))
    with main.database() as db:
        assert db.execute("SELECT id FROM flags").fetchone()[0]==response.json()["id"]
        db.execute("UPDATE flags SET created=0")
    main.clean()
    with main.database() as db:
        assert not db.execute("SELECT * FROM flags").fetchall()
