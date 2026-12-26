"""
Functions which represent Unit tests for the global.jarombek.io S3 bucket infrastructure
Author: Andrew Jarombek
Date: 4/27/2019
"""

from __future__ import annotations

from typing import TYPE_CHECKING
import unittest

import boto3

if TYPE_CHECKING:
    from mypy_boto3_sts import STSClient
    from mypy_boto3_s3 import S3Client
    from mypy_boto3_s3control import S3ControlClient
    from mypy_boto3_cloudfront import CloudFrontClient as CloudfrontClient

OBJECT_KEYS = [
    "aws-key-gen.sh",
    "fonts.css",
    "fonts/Allura-Regular.otf",
    "fonts/ElegantIcons.eot",
    "fonts/ElegantIcons.ttf",
    "fonts/ElegantIcons.woff",
    "fonts/FantasqueSansMono-Bold.eot",
    "fonts/FantasqueSansMono-Bold.otf",
    "fonts/FantasqueSansMono-Bold.ttf",
    "fonts/FantasqueSansMono-Bold.woff",
    "fonts/FantasqueSansMono-Bold.woff2",
    "fonts/Longway-Regular.otf",
    "fonts/Roboto-Bold.ttf",
    "fonts/Roboto-Regular.ttf",
    "fonts/Roboto-Thin.ttf",
    "fonts/RobotoSlab-Bold.ttf",
    "fonts/RobotoSlab-Light.ttf",
    "fonts/RobotoSlab-Regular.ttf",
    "fonts/RobotoSlab-Thin.ttf",
    "fonts/SylexiadSansThin-Bold.otf",
    "fonts/SylexiadSansThin-Bold.ttf",
    "fonts/SylexiadSansThin.otf",
    "fonts/SylexiadSansThin.ttf",
    "fonts/dyslexie-bold.ttf",
    "index.json",
]


class TestS3(unittest.TestCase):
    def setUp(self) -> None:
        """
        Perform set-up logic before executing any unit tests
        """
        self.sts: STSClient = boto3.client("sts")
        self.s3: S3Client = boto3.client("s3")
        self.s3_control: S3ControlClient = boto3.client("s3control")
        self.cloudfront: CloudfrontClient = boto3.client("cloudfront")

    def test_s3_account_public_access_block(self) -> None:
        """
        Test if the AWS account has the proper S3 public access settings
        """
        account_id = self.sts.get_caller_identity().get("Account")
        public_access_block = self.s3_control.get_public_access_block(
            AccountId=account_id
        )

        config = public_access_block.get("PublicAccessBlockConfiguration")
        self.assertTrue(config.get("BlockPublicAcls"))
        self.assertTrue(config.get("IgnorePublicAcls"))
        self.assertTrue(config.get("BlockPublicPolicy"))
        self.assertTrue(config.get("RestrictPublicBuckets"))

    def test_s3_bucket_exists(self) -> None:
        """
        Test if an S3 bucket for global.jarombek.io exists
        """
        s3_bucket = self.s3.list_objects(Bucket="global.jarombek.io")
        self.assertEqual("global.jarombek.io", s3_bucket.get("Name"))

    def test_s3_bucket_public_access(self) -> None:
        """
        Test whether the public access configuration for a global.jarombek.io S3 bucket is correct
        """
        public_access_block = self.s3.get_public_access_block(
            Bucket="global.jarombek.io"
        )
        config = public_access_block.get("PublicAccessBlockConfiguration")
        self.assertTrue(config.get("BlockPublicAcls"))
        self.assertTrue(config.get("IgnorePublicAcls"))
        self.assertTrue(config.get("BlockPublicPolicy"))
        self.assertTrue(config.get("RestrictPublicBuckets"))

    def test_s3_bucket_objects_correct(self) -> None:
        """
        Test if the S3 bucket for global.jarombek.io contains the proper objects
        """
        contents = self.s3.list_objects(Bucket="global.jarombek.io").get("Contents")
        self.assertEqual(OBJECT_KEYS, [item.get("Key") for item in contents])

    def test_s3_bucket_cloudfront_distributed(self) -> None:
        """
        Ensure that the S3 bucket is distributed with CloudFront as expected
        """
        distributions = self.cloudfront.list_distributions()
        dist_list = distributions.get("DistributionList").get("Items")
        dist = [
            item
            for item in dist_list
            if item.get("Aliases").get("Items")[0] == "global.jarombek.io"
        ][0]

        methods = {"Quantity": 3, "Items": ["HEAD", "GET", "OPTIONS"]}
        self.assertEqual("Deployed", dist.get("Status"))
        self.assertEqual(
            {**methods, "CachedMethods": methods},
            dist.get("DefaultCacheBehavior").get("AllowedMethods"),
        )
        self.assertEqual(
            "none",
            dist.get("Restrictions").get("GeoRestriction").get("RestrictionType"),
        )
        self.assertEqual("HTTP2", dist.get("HttpVersion"))
