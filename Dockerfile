# Fork only: the image the infra repo's geizhals-mcp role runs, built by .github/workflows/ghcr.yml. See deploy/README.md.

# Base pinned by digest; bump it together with the lock (same Python minor as deploy/requirements.txt).
FROM docker.io/library/python:3.13-slim@sha256:7249d5587b78209a006dc4a3b5340678f84ea729239193aa559962cd8c1fce50 AS build

COPY deploy/requirements.txt /tmp/requirements.txt
# Wheels only, every one checked against its locked hash: no sdist build hook runs, a swapped upload fails the build.
# The project itself is not pip-installed (that would need an unpinned build backend), its package is copied below.
RUN python -m venv /venv \
    && /venv/bin/pip install --no-cache-dir --require-hashes --only-binary :all: --no-deps -r /tmp/requirements.txt


FROM docker.io/library/python:3.13-slim@sha256:7249d5587b78209a006dc4a3b5340678f84ea729239193aa559962cd8c1fce50

COPY --from=build /venv /venv
COPY geizhals /app/geizhals
COPY deploy/serve.py deploy/healthcheck.py /app/

ENV PATH=/venv/bin:$PATH \
    PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1

# Unprivileged, so a compromised dependency can't act as root in the container.
RUN useradd --system --no-create-home --shell /usr/sbin/nologin app
USER app

EXPOSE 8000
HEALTHCHECK --interval=30s --timeout=3s --start-period=10s --retries=3 CMD ["python", "/app/healthcheck.py"]

ENTRYPOINT ["python", "/app/serve.py"]
