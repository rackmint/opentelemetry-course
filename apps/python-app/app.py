"""checkout: a tiny Flask service. It has NO OpenTelemetry code: the agent is attached at startup by
`opentelemetry-instrument python app.py` (zero-code instrumentation, guide 06)."""
import logging
import os

import requests
from flask import Flask

INVENTORY_URL = os.environ.get("INVENTORY_URL", "http://inventory:3000")
logging.basicConfig(level=logging.INFO)
log = logging.getLogger("checkout")
app = Flask(__name__)


@app.route("/")
def index():
    stock = requests.get(f"{INVENTORY_URL}/stock", timeout=5).json()
    log.info("checkout ok, stock=%s", stock)
    return {"status": "ok", "stock": stock}


@app.route("/slow")
def slow():
    stock = requests.get(f"{INVENTORY_URL}/slow", timeout=10).json()
    log.warning("slow checkout")
    return {"status": "slow", "stock": stock}


@app.route("/error")
def error():
    log.error("simulated checkout failure")
    return {"status": "error"}, 500


if __name__ == "__main__":
    app.run(host="0.0.0.0", port=8080)
