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


class TestLambda(unittest.TestCase):
    def setUp(self) -> None:
        """
        Perform set-up logic before executing any unit tests
        """
        self.ssm: SSMClient = boto3.client("ssm")

    def test_aapl_parameter_exists(self) -> None:
        """
        Test that a parameter with codename AAPL exists in AWS Systems Manager Parameter Store.
        """
        self.parameter_exists_as_expected("/external/AAPL")

    def test_ally_parameter_exists(self) -> None:
        """
        Test that a parameter with codename ALLY exists in AWS Systems Manager Parameter Store.
        """
        self.parameter_exists_as_expected("/external/ALLY")

    def test_coin_parameter_exists(self) -> None:
        """
        Test that a parameter with codename COIN exists in AWS Systems Manager Parameter Store.
        """
        self.parameter_exists_as_expected("/external/COIN")

    def test_dbrx_parameter_exists(self) -> None:
        """
        Test that a parameter with codename DBRX exists in AWS Systems Manager Parameter Store.
        """
        self.parameter_exists_as_expected("/external/DBRX")

    def test_fide_parameter_exists(self) -> None:
        """
        Test that a parameter with codename FIDE exists in AWS Systems Manager Parameter Store.
        """
        self.parameter_exists_as_expected("/external/FIDE")

    def test_fnra_parameter_exists(self) -> None:
        """
        Test that a parameter with codename FNRA exists in AWS Systems Manager Parameter Store.
        """
        self.parameter_exists_as_expected("/external/FNRA")

    def test_gemi_parameter_exists(self) -> None:
        """
        Test that a parameter with codename GEMI exists in AWS Systems Manager Parameter Store.
        """
        self.parameter_exists_as_expected("/external/GEMI")

    def test_jbrn_parameter_exists(self) -> None:
        """
        Test that a parameter with codename JBRN exists in AWS Systems Manager Parameter Store.
        """
        self.parameter_exists_as_expected("/external/JBRN")

    def test_shwb_parameter_exists(self) -> None:
        """
        Test that a parameter with codename SHWB exists in AWS Systems Manager Parameter Store.
        """
        self.parameter_exists_as_expected("/external/SHWB")

    def test_tdam_parameter_exists(self) -> None:
        """
        Test that a parameter with codename TDAM exists in AWS Systems Manager Parameter Store.
        """
        self.parameter_exists_as_expected("/external/TDAM")

    def test_vang_parameter_exists(self) -> None:
        """
        Test that a parameter with codename VANG exists in AWS Systems Manager Parameter Store.
        """
        self.parameter_exists_as_expected("/external/VANG")

    def parameter_exists_as_expected(self, name: str) -> None:
        """
        Test that a parameter with a certain name exists in AWS Systems Manager Parameter Store.
        :param name: Name of the parameter in Parameter Store.
        """
        response = self.ssm.get_parameter(Name=name, WithDecryption=False)
        parameter: Dict[str, Any] = response.get("Parameter")

        self.assertEqual(name, parameter.get("Name"))
        self.assertEqual("SecureString", parameter.get("Type"))
        self.assertEqual("text", parameter.get("DataType"))
