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

    def test_aws_access_secrets_exists(self):
        """
        Test that the AWS CLI & SDK access secrets exist as expected in Secrets Manager.
        """
        self.assertTrue(
            SecretsManager.validate_secret(
                secret_id="aws-access-secrets",
                description="AWS access secrets for using the AWS CLI and SDKs",
            )
        )

    def test_dockerhub_secret_exists(self):
        """
        Test that the DockerHub credentials exist as expected in Secrets Manager.
        """
        self.assertTrue(
            SecretsManager.validate_secret(
                secret_id="dockerhub-secret",
                description="DockerHub key for cloning and pushing to repositories",
            )
        )

    def test_github_secret_exists(self):
        """
        Test that the GitHub credentials exist as expected in Secrets Manager.
        """
        self.assertTrue(
            SecretsManager.validate_secret(
                secret_id="github-secret",
                description="GitHub key for cloning and pushing to repositories",
            )
        )

    def test_github_access_token_secret_exists(self):
        """
        Test that the GitHub credentials exist as expected in Secrets Manager.
        """
        self.assertTrue(
            SecretsManager.validate_secret(
                secret_id="github-access-token",
                description="GitHub access token for using the GitHub API",
            )
        )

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

    def test_saints_xctf_password_exists(self):
        """
        Test that a SaintsXCTF password exists as expected in Secrets Manager.
        """
        self.assertTrue(
            SecretsManager.validate_secret(
                secret_id="saints-xctf-andy-password", description="SaintsXCTF Password"
            )
        )
