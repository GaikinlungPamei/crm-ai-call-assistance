from redis import Redis
from rq import Queue

from ..config import settings

queue = Queue("calls", connection=Redis.from_url(settings.redis_url))
# TODO: "Call next 20" -> enqueue one job per lead.
# Note: RQ worker needs WSL or Docker on Windows.
