"""
Functions which represent unit tests for Secrets Manager.
Author: Andrew Jarombek
Date: 7/1/2020
"""

from __future__ import annotations

from typing import TYPE_CHECKING
import unittest

import boto3

from aws_test_functions.SecretsManager import SecretsManager

if TYPE_CHECKING:
    from mypy_boto3_secretsmanager import SecretsManagerClient


class TestSecretsManager(unittest.TestCase):
    def setUp(self) -> None:
        """
        Perform set-up logic before executing any unit tests
        """
        self.secrets_manager: SecretsManagerClient = boto3.client("secretsmanager")

    def test_google_account_secret_exists(self):
        """
        Test that the GitHub credentials exist as expected in Secrets Manager.
        """
        self.assertTrue(
            SecretsManager.validate_secret(
                secret_id="google-account-secret",
                description="Google Account Credentials",
            )
        )
