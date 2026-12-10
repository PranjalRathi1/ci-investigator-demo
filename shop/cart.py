"""Shopping cart."""

from decimal import Decimal

from shop import pricing


class Cart:
    """A shopping cart holding (price, qty) entries keyed by item name."""

    def __init__(self):
        self._items = {}

    def add_item(self, name, price, qty=1):
        """Add ``qty`` units of an item. Adding an existing name increases its qty."""
        price = Decimal(str(price))
        if price < 0:
            raise ValueError("price must not be negative")
        if qty <= 0:
            raise ValueError("qty must be positive")
        if name in self._items:
            existing_price, existing_qty = self._items[name]
            if existing_price != price:
                raise ValueError(f"price mismatch for {name!r}")
            qty += existing_qty
        self._items[name] = (price, qty)

    def remove_item(self, name):
        """Remove an item entirely. Raises KeyError if it is not in the cart."""
        del self._items[name]

    def items(self):
        """Return the cart contents as a list of ``(price, qty)`` pairs."""
        return list(self._items.values())

    def total(self, discount_percent=0, tax_rate=Decimal("0")):
        """Return the cart total after discount and tax."""
        return pricing.calculate_total(self.items(), discount_percent, tax_rate)
