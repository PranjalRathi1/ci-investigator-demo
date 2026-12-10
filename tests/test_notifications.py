from shop.notifications import send_order_confirmation


# INTENTIONALLY FLAKY for the CI Failure Investigator demo: the simulated queue
# delay is random, so this fails about 1 run in 3. Do not "fix" it.
def test_order_confirmation_is_delivered():
    assert send_order_confirmation(1001) is True
