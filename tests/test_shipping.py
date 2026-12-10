from decimal import Decimal

from shop.shipping import FLAT_FEE, shipping_cost


def test_flat_fee_below_threshold():
    assert shipping_cost(Decimal("120.00")) == FLAT_FEE


def test_free_at_threshold():
    assert shipping_cost(Decimal("500.00")) == Decimal("0.00")


def test_free_above_threshold():
    assert shipping_cost(Decimal("750.00")) == Decimal("0.00")


def test_flat_fee_just_below_threshold():
    assert shipping_cost(Decimal("499.99")) == FLAT_FEE
