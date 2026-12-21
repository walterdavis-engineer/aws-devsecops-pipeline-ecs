import os
import logging

from flask import Flask, jsonify

logging.basicConfig(level=logging.INFO)

app = Flask(__name__)

APP_VERSION = os.environ.get("APP_VERSION", "1.0.0")
# Injected by ECS from Secrets Manager at runtime (never baked into the image).
HAS_SECRET = bool(os.environ.get("SECRET_API_KEY"))


@app.route("/")
def index():
    app.logger.info("index requested")
    return jsonify(
        service="copious-devsecops-demo",
        status="ok",
        version=APP_VERSION,
        secret_loaded=HAS_SECRET,
    )


@app.route("/health")
def health():
    return jsonify(status="healthy"), 200


if __name__ == "__main__":
    # Binding to all interfaces is required inside a container. Not a finding here.
    port = int(os.environ.get("PORT", "8080"))
    # Bind-all is required inside a container; the production image serves via gunicorn, not this dev server.
    app.run(host="0.0.0.0", port=port)  # nosec B104  # nosemgrep: python.flask.security.audit.app-run-param-config.avoid_app_run_with_bad_host
