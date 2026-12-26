"""
Functions which represent Unit tests for the route53 DNS configuration
Author: Andrew Jarombek
Date: 4/27/2019
"""

from __future__ import annotations

import unittest
from typing import TYPE_CHECKING, List

import boto3

from aws_test_functions.Route53 import Route53

if TYPE_CHECKING:
    from mypy_boto3_route53 import Route53Client
    from mypy_boto3_cloudwatch import CloudWatchClient as CloudwatchClient

HEALTH_CHECKS = [
    # domain, name of the CloudWatch alarm
    ("jarombek.com", "jarombek-com-health-check-alarm"),
    ("saintsxctf.com", "saints-xctf-com-health-check-alarm"),
    ("api.saintsxctf.com", "saints-xctf-com-api-health-check-alarm"),
]


class TestRoute53(unittest.TestCase):
    def setUp(self) -> None:
        """
        Perform set-up logic before executing any unit tests
        """
        self.route53: Route53Client = boto3.client("route53")
        self.cloudwatch: CloudwatchClient = boto3.client("cloudwatch")

    def test_jarombek_io_zone_exists(self) -> None:
        """
        Determine if the jarombek.io Route53 zone exists.
        """
        zones = self.route53.list_hosted_zones_by_name(
            DNSName="jarombek.io.", MaxItems="1"
        ).get("HostedZones")
        self.assertTrue(len(zones) == 1)

    def test_jarombek_io_zone_public(self) -> None:
        """
        Determine if the jarombek.io Route53 zone is public.
        """
        zones = self.route53.list_hosted_zones_by_name(
            DNSName="jarombek.io.", MaxItems="1"
        ).get("HostedZones")
        self.assertTrue(zones[0].get("Config").get("PrivateZone") is False)

    def test_jarombek_io_ns_record_exists(self) -> None:
        """
        Determine if the 'NS' record exists for 'jarombek.io.' in Route53
        """
        try:
            a_record = Route53.get_record("jarombek.io.", "jarombek.io.", "NS")
        except IndexError:
            self.assertTrue(False)
            return

        self.assertTrue(
            a_record.get("Name") == "jarombek.io." and a_record.get("Type") == "NS"
        )

    @unittest.skip("'jarombek.io' A record currently unimplemented")
    def test_jarombek_io_a_record_exists(self) -> None:
        """
        Determine if the 'A' record exists for 'jarombek.io.' in Route53
        """
        try:
            a_record = Route53.get_record("jarombek.io.", "jarombek.io.", "A")
        except IndexError:
            self.assertTrue(False)
            return

        self.assertTrue(
            a_record.get("Name") == "jarombek.io." and a_record.get("Type") == "A"
        )

    @unittest.skip("'www.jarombek.io' A record currently unimplemented")
    def test_www_jarombek_io_a_record_exists(self) -> None:
        """
        Determine if the 'A' record exists for 'www.jarombek.io.' in Route53
        """
        try:
            a_record = Route53.get_record("jarombek.io.", "www.jarombek.io.", "A")
        except IndexError:
            self.assertTrue(False)
            return

        self.assertTrue(
            a_record.get("Name") == "www.jarombek.io." and a_record.get("Type") == "A"
        )

    def test_health_checks_exist(self) -> None:
        """
        Determine if a Route53 Health Check exists for each domain
        """
        health_checks: List[dict] = self.route53.list_health_checks().get(
            "HealthChecks"
        )

        for domain, _ in HEALTH_CHECKS:
            with self.subTest(domain):
                configs = [
                    health_check.get("HealthCheckConfig")
                    for health_check in health_checks
                    if health_check.get("HealthCheckConfig").get(
                        "FullyQualifiedDomainName"
                    )
                    == domain
                ]

                self.assertEqual(1, len(configs))

                self.assertEqual(443, configs[0].get("Port"))
                self.assertEqual("HTTPS", configs[0].get("Type"))
                self.assertEqual("/", configs[0].get("ResourcePath"))
                self.assertEqual(30, configs[0].get("RequestInterval"))
                self.assertEqual(3, configs[0].get("FailureThreshold"))

    """
    Everyone has different ways of self-healing and finding things that are therapeutic for them in times of great 
    emotional stress.  First, I need to say that no matter your therapy, I think just as highly and lovingly of you as 
    a person.  Second, know there are so many people who love you and are always here for you.  Lastly, don't give up 
    on the life and love that you truly desire in your heart.
    """

    def test_health_check_alarms_exist(self) -> None:
        """
        Determine if the Route53 Health Check for each domain has a Cloudwatch alarm.
        """
        for domain, alarm_name in HEALTH_CHECKS:
            with self.subTest(domain):
                alarms: List[dict] = self.cloudwatch.describe_alarms(
                    AlarmNames=[alarm_name]
                ).get("MetricAlarms")

                self.assertEqual(1, len(alarms))

                alarm = alarms[0]
                self.assertEqual(
                    f"Determine if {domain} is down.", alarm.get("AlarmDescription")
                )
                self.assertEqual("OK", alarm.get("StateValue"))
                self.assertEqual("AWS/Route53", alarm.get("Namespace"))
                self.assertEqual("HealthCheckStatus", alarm.get("MetricName"))
                self.assertEqual("Minimum", alarm.get("Statistic"))
                self.assertEqual(
                    "LessThanOrEqualToThreshold", alarm.get("ComparisonOperator")
                )
                self.assertEqual(60, alarm.get("Period"))
                self.assertEqual(2, alarm.get("EvaluationPeriods"))
                self.assertEqual(0, alarm.get("Threshold"))
