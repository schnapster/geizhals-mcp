"""Serve geizhals-mcp over streamable HTTP from inside the container.

Upstream's ``main`` binds 127.0.0.1, which nothing outside the container can
reach. Bind every interface instead, and keep the SDK's DNS-rebinding check by
naming the public host(s) it is reached under (``MCP_ALLOWED_HOSTS``, comma
separated). 127.0.0.1 stays allowed for the healthcheck.
"""

import os

from mcp.server.transport_security import TransportSecuritySettings

from geizhals.server import mcp

hosts = [h.strip() for h in os.environ["MCP_ALLOWED_HOSTS"].split(",") if h.strip()]

mcp.run(
    "streamable-http",
    host="0.0.0.0",
    port=8000,
    streamable_http_path="/mcp",
    transport_security=TransportSecuritySettings(
        enable_dns_rebinding_protection=True,
        allowed_hosts=[*hosts, "127.0.0.1:*"],
        allowed_origins=[f"https://{h}" for h in hosts],
    ),
)
