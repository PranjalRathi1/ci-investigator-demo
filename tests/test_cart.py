from decimal import Decimal

import pytest

from shop.cart import Cart


def test_empty_cart_total_is_zero():
    assert Cart().total() == Decimal("0.00")


def test_add_item_accumulates_qty():
    cart = Cart()
    cart.add_item("mug", Decimal("8.00"), 1)
    cart.add_item("mug", Decimal("8.00"), 2)
    assert cart.items() == [(Decimal("8.00"), 3)]


def test_remove_item():
    cart = Cart()
    cart.add_item("mug", Decimal("8.00"), 1)
    cart.add_item("pen", Decimal("1.50"), 4)
    cart.remove_item("mug")
    assert cart.items() == [(Decimal("1.50"), 4)]


def test_remove_missing_item_raises():
    with pytest.raises(KeyError):
        Cart().remove_item("nope")


def test_total_with_tax_on_half_cent_boundary():
    # Subtotal 32.50 at 9% tax: 2.925 must round half-up to 2.93 (not 2.92).
    cart = Cart()
    cart.add_item("notebook", Decimal("12.50"), 2)
    cart.add_item("pen", Decimal("7.50"), 1)
    assert cart.total(tax_rate=Decimal("0.09")) == Decimal("35.43")


def test_total_applies_discount_before_tax():
    # 120.00 - 25% = 90.00, tax 10% on 90.00 = 9.00
    cart = Cart()
    cart.add_item("lamp", Decimal("60.00"), 2)
    assert cart.total(discount_percent=25, tax_rate=Decimal("0.10")) == Decimal("99.00")
