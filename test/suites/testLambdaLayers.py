"""
Functions which represent Unit tests for AWS Lambda layers.
Author: Andrew Jarombek
Date: 1/30/2021
"""

from __future__ import annotations

import unittest
from typing import TYPE_CHECKING, List

import boto3

if TYPE_CHECKING:
    from mypy_boto3_lambda import LambdaClient

LAYERS = ["upload-picture-layer", "aws-lambda-emails-layer"]


class TestLambdaLayers(unittest.TestCase):
    def setUp(self) -> None:
        """
        Perform set-up logic before executing any unit tests
        """
        self.lambda_: LambdaClient = boto3.client("lambda")

    def test_layers_exist(self) -> None:
        """
        Test that each AWS Lambda layer exists as expected.
        """
        layers_response: dict = self.lambda_.list_layers(CompatibleRuntime="nodejs24.x")
        layers: List[dict] = layers_response.get("Layers")

        for name in LAYERS:
            with self.subTest(name):
                matching_layers = [
                    layer for layer in layers if layer.get("LayerName") == name
                ]

                self.assertEqual(1, len(matching_layers))

                runtimes: List[str] = (
                    matching_layers[0]
                    .get("LatestMatchingVersion")
                    .get("CompatibleRuntimes")
                )
                self.assertEqual(["nodejs24.x"], runtimes)
