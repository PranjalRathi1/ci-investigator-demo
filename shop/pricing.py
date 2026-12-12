"""Pricing rules: subtotal, discounts and tax. All money values are Decimal."""

from decimal import Decimal, ROUND_HALF_UP


def subtotal(items):
    """Return the order subtotal: the sum of price * qty over all items.

    ``items`` is an iterable of ``(price, qty)`` pairs.
    """
    return sum((price * qty for price, qty in items), Decimal("0"))


def apply_discount(amount, percent):
    """Return ``amount`` reduced by ``percent`` (0-100)."""
    percent = Decimal(percent)
    if percent < 0 or percent > 100:
        raise ValueError(f"discount percent must be between 0 and 100, got {percent}")
    return amount * (Decimal("100") - percent) / Decimal("100")


def calculate_tax(amount, rate):
    """Return the tax on ``amount`` at ``rate``, rounded half-up to cents."""
    return (amount * rate).quantize(Decimal("0.01"), rounding=ROUND_HALF_UP)


def calculate_total(items, discount_percent, tax_rate):
    """Return the order total. The discount is applied before tax."""
    discounted = apply_discount(subtotal(items), discount_percent)
    discounted = discounted.quantize(Decimal("0.01"), rounding=ROUND_HALF_UP)
    return discounted + calculate_tax(discounted, tax_rate)
