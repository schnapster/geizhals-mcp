# Container image (fork only)

`deploy` is upstream `main` plus what it takes to run geizhals-mcp as a hash-pinned container on harbinger.
The deployment itself (Traefik, basic auth, watchtower) lives in the infra repo's `geizhals-mcp` role.

- `requirements.txt`: every dependency pinned with hashes. Only the **Relock dependencies** workflow writes it, on
  GitHub's runner, and pushes the result to the `relock` branch: review the diff, then fast-forward `deploy` onto it.
- `../Dockerfile`: base image pinned by digest, installs only hash-checked wheels, runs as an unprivileged user.
- `serve.py`: binds `0.0.0.0` (upstream binds `127.0.0.1`) and keeps the SDK's DNS-rebinding check for the hosts in
  `MCP_ALLOWED_HOSTS`.
- `smoke-test.sh`: runs the image as harbinger does and opens a real MCP session with a live search. **Publish to GHCR**
  runs it on every push to `deploy` before pushing the image, which watchtower then picks up.

Taking upstream changes: `git merge upstream/main` into `deploy`, read the diff, relock if `pyproject.toml` changed.
