# ci-investigator-demo (API check 20261210-192817)

This repository is a controlled demo target for the CI Failure Investigator: a small Python shop app (pricing, cart, shipping and notifications) whose GitHub Actions CI is deliberately broken in known ways by the scripts in `scripts/` (a real regression, an intentionally flaky test, and an environment failure) so the investigator can be demonstrated against realistic failures.

Run the tests locally with `pytest -rA -v`.

Pricing rules (discounts, tax rounding) live in `shop/pricing.py`.

Pricing rules (discounts, tax rounding) live in `shop/pricing.py`.
