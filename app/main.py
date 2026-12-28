import os

from fastapi import FastAPI
from fastapi.responses import HTMLResponse

app = FastAPI(title="devsecops-very-nice")

# These are baked into the image. Change COLOR/VERSION, and the running app
# visibly changes once the pipeline builds, signs and deploys the new image.
COLOR = "#2563eb"
VERSION = "v1"

# Which environment this pod runs in. Comes from the Helm values (dev/prod).
ENVIRONMENT = os.getenv("APP_ENV", "dev")


@app.get("/", response_class=HTMLResponse)
def home():
    return f"""<!doctype html>
<html>
  <body style="background:{COLOR};color:white;font-family:sans-serif;
               text-align:center;padding-top:12%">
    <h1>devsecops-very-nice</h1>
    <p>environment: {ENVIRONMENT}</p>
    <p>version: {VERSION}</p>
  </body>
</html>"""


@app.get("/healthz")
def healthz():
    return {"status": "healthy"}
