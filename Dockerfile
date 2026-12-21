# syntax=docker/dockerfile:1
FROM python:3.12-slim

# --- Create a non-root user (CIS / Trivy / Checkov best practice) ---
RUN groupadd --gid 10001 appuser \
 && useradd --uid 10001 --gid appuser --shell /usr/sbin/nologin --no-create-home appuser

WORKDIR /app

COPY app/requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt

COPY app/ .

USER 10001

EXPOSE 8080

# The task runs with a read-only root filesystem as a non-root user, so redirect
# temp writes to the /dev/shm tmpfs (stays writable under a read-only rootfs).
# Covers both gunicorn's worker heartbeat (--worker-tmp-dir) and Python tempfile (TMPDIR).
ENV TMPDIR=/dev/shm

HEALTHCHECK --interval=30s --timeout=3s --retries=3 \
  CMD python -c "import urllib.request; urllib.request.urlopen('http://127.0.0.1:8080/health')" || exit 1

CMD ["gunicorn", "--bind", "0.0.0.0:8080", "--workers", "2", "--timeout", "30", "--worker-tmp-dir", "/dev/shm", "app:app"]
