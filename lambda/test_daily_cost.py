"""
Unit tests for the daily cost Lambda function, with fake AWS clients.
Author: Andrew Jarombek
Date: 12/26/2026
"""

import importlib
import pathlib
import sys
import unittest
from datetime import datetime
from unittest import mock

# The function's file is named lambda.py, so it's imported by name.
sys.path.insert(0, str(pathlib.Path(__file__).with_name("daily-cost")))
daily_cost = importlib.import_module("lambda")


class FakeDatetime(datetime):
    @classmethod
    def now(cls, tz=None):
        return cls(2026, 12, 26, 6, 30)


class TestHandler(unittest.TestCase):
    def setUp(self) -> None:
        self.cost_explorer = mock.Mock()
        self.cost_explorer.get_cost_and_usage.return_value = {
            "ResultsByTime": [
                {"Total": {"AmortizedCost": {"Amount": "3.14159", "Unit": "USD"}}}
            ]
        }
        self.sns = mock.Mock()
        self.sts = mock.Mock()
        self.sts.get_caller_identity.return_value = {"Account": "123456789012"}
        clients = {"ce": self.cost_explorer, "sns": self.sns, "sts": self.sts}

        patches = [
            mock.patch.object(
                daily_cost.boto3, "client", side_effect=lambda name: clients[name]
            ),
            mock.patch.object(daily_cost, "datetime", FakeDatetime),
        ]
        for patch in patches:
            patch.start()
            self.addCleanup(patch.stop)

    def test_asks_for_the_amortized_cost_of_one_day(self) -> None:
        daily_cost.handler(None, None)

        # Cost Explorer's end date is exclusive, so on 12/26 this is the cost of 12/24.
        self.cost_explorer.get_cost_and_usage.assert_called_once_with(
            TimePeriod={"Start": "2026-12-24", "End": "2026-12-25"},
            Granularity="DAILY",
            Metrics=["AmortizedCost"],
        )

    def test_emails_the_cost_rounded_to_cents(self) -> None:
        message = daily_cost.handler(None, None)

        self.assertEqual("AWS Costs Yesterday: 3.14", message)
        self.sns.publish.assert_called_once_with(
            TopicArn="arn:aws:sns:us-east-1:123456789012:alert-email-topic",
            Message="AWS Costs Yesterday: 3.14",
        )

    def test_a_failed_cost_request_sends_no_email(self) -> None:
        self.cost_explorer.get_cost_and_usage.side_effect = RuntimeError(
            "Cost Explorer is down"
        )

        with self.assertRaises(RuntimeError):
            daily_cost.handler(None, None)
        self.sns.publish.assert_not_called()


if __name__ == "__main__":
    unittest.main()
