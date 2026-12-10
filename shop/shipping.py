"""Shipping cost rules for shop orders."""

from decimal import Decimal

FREE_SHIPPING_THRESHOLD = Decimal("500.00")
FLAT_FEE = Decimal("49.00")


def shipping_cost(order_total):
    """Return the shipping cost for an order total (free at or above the threshold)."""
    if order_total >= FREE_SHIPPING_THRESHOLD:
        return Decimal("0.00")
    return FLAT_FEE
