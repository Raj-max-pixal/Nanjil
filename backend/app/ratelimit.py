"""Small in-process sliding-window rate limiter.

State lives in this process only, so each API instance counts separately. That
is adequate for a single Render instance; move the counters to Redis (already in
the architecture plan) before running several instances.

Behind Render the socket peer is always the platform proxy, so the real client
address must come from a header the edge sets. Set CLIENT_IP_HEADER to a
comma-separated list of header names to trust (for example
``true-client-ip,cf-connecting-ip``). ``X-Forwarded-For`` is deliberately never
read: Render appends to a client-supplied value, so it can be spoofed.
"""

import ipaddress
import os
import threading
import time
from collections import defaultdict, deque

from fastapi import HTTPException, Request, status

_MAX_KEYS = 20_000


def client_ip(request: Request) -> str:
    for name in os.getenv("CLIENT_IP_HEADER", "").split(","):
        name = name.strip()
        if not name:
            continue
        value = request.headers.get(name, "").strip()
        try:
            return str(ipaddress.ip_address(value))
        except ValueError:
            continue
    return request.client.host if request.client else "unknown"


class RateLimiter:
    def __init__(self, name: str, limit: int, window_seconds: int) -> None:
        self.name = name
        self.limit = limit
        self.window = window_seconds
        self._hits: dict[str, deque[float]] = defaultdict(deque)
        self._lock = threading.Lock()

    def reset(self) -> None:
        with self._lock:
            self._hits.clear()

    def check(self, key: str) -> None:
        if os.getenv("RATE_LIMIT_ENABLED", "true").lower() != "true":
            return
        now = time.monotonic()
        with self._lock:
            if len(self._hits) > _MAX_KEYS:
                self._prune(now)
            hits = self._hits[key]
            while hits and now - hits[0] >= self.window:
                hits.popleft()
            if len(hits) >= self.limit:
                retry_after = max(1, int(self.window - (now - hits[0])) + 1)
                raise HTTPException(
                    status_code=status.HTTP_429_TOO_MANY_REQUESTS,
                    detail={
                        "code": "rate_limited",
                        "message": "Too many requests. Please wait and try again.",
                    },
                    headers={"Retry-After": str(retry_after)},
                )
            hits.append(now)

    def _prune(self, now: float) -> None:
        for key in [k for k, v in self._hits.items() if not v or now - v[-1] >= self.window]:
            del self._hits[key]

    def __call__(self, request: Request) -> None:
        self.check(client_ip(request))


login_limiter = RateLimiter("login", limit=20, window_seconds=60)
register_limiter = RateLimiter("register", limit=10, window_seconds=3600)
refresh_limiter = RateLimiter("refresh", limit=60, window_seconds=60)
report_limiter = RateLimiter("report", limit=20, window_seconds=3600)
verification_limiter = RateLimiter("verification", limit=5, window_seconds=3600)
place_submission_limiter = RateLimiter("place_submission", limit=10, window_seconds=3600)
city_person_limiter = RateLimiter("city_person", limit=10, window_seconds=3600)
spot_photo_limiter = RateLimiter("spot_photo", limit=20, window_seconds=3600)
vault_limiter = RateLimiter("vault", limit=30, window_seconds=3600)
salon_booking_limiter = RateLimiter("salon_booking", limit=15, window_seconds=3600)
salon_edit_limiter = RateLimiter("salon_edit", limit=40, window_seconds=3600)
push_limiter = RateLimiter("push", limit=30, window_seconds=3600)
# Many phones can share one address on a mobile network.
phone_limiter = RateLimiter("phone", limit=300, window_seconds=3600)
problem_limiter = RateLimiter("problem", limit=10, window_seconds=3600)
problem_comment_limiter = RateLimiter("problem_comment", limit=40, window_seconds=3600)
event_limiter = RateLimiter("event", limit=10, window_seconds=3600)
board_limiter = RateLimiter("board", limit=10, window_seconds=3600)
board_reply_limiter = RateLimiter("board_reply", limit=20, window_seconds=3600)
listing_limiter = RateLimiter("listing", limit=10, window_seconds=3600)
reset_limiter = RateLimiter("reset", limit=10, window_seconds=3600)
twofactor_limiter = RateLimiter("two_factor", limit=10, window_seconds=300)
ALL_LIMITERS = [twofactor_limiter, reset_limiter, listing_limiter, phone_limiter, board_limiter, board_reply_limiter, event_limiter, problem_limiter, problem_comment_limiter, push_limiter, salon_booking_limiter, salon_edit_limiter, vault_limiter, spot_photo_limiter, city_person_limiter, place_submission_limiter, login_limiter, register_limiter, refresh_limiter, report_limiter, verification_limiter]
