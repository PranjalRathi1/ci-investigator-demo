"""Order notifications sent through a (simulated) message queue."""

import random
import time

DELIVERY_BUDGET_SECONDS = 0.10


def send_order_confirmation(order_id):
    """Send an order confirmation and return True if it was delivered in budget.

    The queue latency is simulated with a random delay between 0 and 0.15 s,
    so roughly one call in three misses the 0.10 s budget.
    """
    delay = random.uniform(0, 0.15)
    time.sleep(delay)
    return delay <= DELIVERY_BUDGET_SECONDS
