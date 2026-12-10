from decimal import Decimal

import pytest

from shop.pricing import apply_discount, calculate_tax, subtotal


def test_subtotal_sums_price_times_qty():
    items = [(Decimal("10.00"), 2), (Decimal("4.25"), 3)]
    assert subtotal(items) == Decimal("32.75")


def test_subtotal_of_empty_items_is_zero():
    assert subtotal([]) == Decimal("0")


def test_apply_discount_percent():
    assert apply_discount(Decimal("200.00"), 15) == Decimal("170.00")


def test_apply_discount_zero_and_full():
    assert apply_discount(Decimal("80.00"), 0) == Decimal("80.00")
    assert apply_discount(Decimal("80.00"), 100) == Decimal("0")


@pytest.mark.parametrize("percent", [-1, 101, 150])
def test_apply_discount_rejects_out_of_range(percent):
    with pytest.raises(ValueError):
        apply_discount(Decimal("100.00"), percent)


def test_calculate_tax_exact_cents():
    assert calculate_tax(Decimal("100.00"), Decimal("0.08")) == Decimal("8.00")


def test_calculate_tax_rounds_up_above_half():
    # 19.99 * 0.0825 = 1.649175 -> 1.65
    assert calculate_tax(Decimal("19.99"), Decimal("0.0825")) == Decimal("1.65")


def test_calculate_tax_rounds_down_below_half():
    # 12.34 * 0.07 = 0.8638 -> 0.86
    assert calculate_tax(Decimal("12.34"), Decimal("0.07")) == Decimal("0.86")
