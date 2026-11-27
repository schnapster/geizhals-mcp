"""Exit 0 while the server answers HTTP at all. A bare GET on /mcp is refused
with a 4xx (no session, wrong Accept), which still proves it is up; only a
refused connection or a timeout is unhealthy."""

import sys
import urllib.error
import urllib.request

try:
    urllib.request.urlopen("http://127.0.0.1:8000/mcp", timeout=2)
except urllib.error.HTTPError:
    pass
except OSError:
    sys.exit(1)
