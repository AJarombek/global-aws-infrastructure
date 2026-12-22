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


class TestLambdaLayers(unittest.TestCase):
    def setUp(self) -> None:
        """
        Perform set-up logic before executing any unit tests
        """
        self.lambda_: LambdaClient = boto3.client("lambda")

    def test_upload_picture_layer_exists(self) -> None:
        """
        Test that the 'upload-picture-layer' AWS Lambda layer exists as expected.
        """
        layers_response: dict = self.lambda_.list_layers(CompatibleRuntime="nodejs24.x")
        layers: List[dict] = layers_response.get("Layers")
        matching_layers = [
            layer
            for layer in layers
            if layer.get("LayerName") == "upload-picture-layer"
        ]

        self.assertEqual(1, len(matching_layers))

        runtimes: List[str] = (
            matching_layers[0].get("LatestMatchingVersion").get("CompatibleRuntimes")
        )
        self.assertEqual(["nodejs24.x"], runtimes)

    def test_aws_lambda_emails_layer_exists(self) -> None:
        """
        Test that the 'aws-lambda-emails-layer' AWS Lambda layer exists as expected.
        """
        layers_response: dict = self.lambda_.list_layers(CompatibleRuntime="nodejs24.x")
        layers: List[dict] = layers_response.get("Layers")
        matching_layers = [
            layer
            for layer in layers
            if layer.get("LayerName") == "aws-lambda-emails-layer"
        ]

        self.assertEqual(1, len(matching_layers))

        runtimes: List[str] = (
            matching_layers[0].get("LatestMatchingVersion").get("CompatibleRuntimes")
        )
        self.assertEqual(["nodejs24.x"], runtimes)
