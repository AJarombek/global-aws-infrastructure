"""
Functions which represent Unit tests for AWS Systems Manager Parameter Store.
Author: Andrew Jarombek
Date: 12/31/2021
"""

from __future__ import annotations

import unittest
from typing import TYPE_CHECKING, Dict, Any

import boto3

if TYPE_CHECKING:
    from mypy_boto3_ssm import SSMClient

PARAMETERS = [
    "/external/AAPL",
    "/external/ALLY",
    "/external/COIN",
    "/external/DBRX",
    "/external/FIDE",
    "/external/FNRA",
    "/external/GEMI",
    "/external/JBRN",
    "/external/SHWB",
    "/external/TDAM",
    "/external/VANG",
]


class TestLambda(unittest.TestCase):
    def setUp(self) -> None:
        """
        Perform set-up logic before executing any unit tests
        """
        self.ssm: SSMClient = boto3.client("ssm")

    def test_parameters_exist(self) -> None:
        """
        Test that each parameter exists in AWS Systems Manager Parameter Store.
        """
        for name in PARAMETERS:
            with self.subTest(name):
                response = self.ssm.get_parameter(Name=name, WithDecryption=False)
                parameter: Dict[str, Any] = response.get("Parameter")

                self.assertEqual(name, parameter.get("Name"))
                self.assertEqual("SecureString", parameter.get("Type"))
                self.assertEqual("text", parameter.get("DataType"))
