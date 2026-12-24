"""
Functions which represent Unit tests for the saints-xctf-com vpc infrastructure
Author: Andrew Jarombek
Date: 4/27/2019
"""

import unittest

import boto3

from aws_test_functions.VPC import VPC
from aws_test_functions.SecurityGroup import SecurityGroup

SUBNETS = [
    # name, availability zone, CIDR block, public
    ("saints-xctf-com-lisag-public-subnet", "us-east-1b", "10.0.1.0/24", True),
    ("saints-xctf-com-megank-public-subnet", "us-east-1d", "10.0.2.0/24", True),
    ("saints-xctf-com-cassiah-private-subnet", "us-east-1e", "10.0.3.0/24", False),
    ("saints-xctf-com-carolined-private-subnet", "us-east-1c", "10.0.4.0/24", False),
    ("kubernetes-dotty-public-subnet", "us-east-1b", "10.0.6.0/24", True),
    ("kubernetes-grandmas-blanket-public-subnet", "us-east-1a", "10.0.5.0/24", True),
]


class TestSaintsxctfComApp(unittest.TestCase):
    def setUp(self) -> None:
        """
        Perform set-up logic before executing any unit tests
        """
        self.ec2 = boto3.resource("ec2")

    def test_application_vpc_exists(self) -> None:
        """
        Determine if the application-vpc exists
        """
        self.assertTrue(len(VPC.get_vpcs("application-vpc")) == 1)

    def test_application_vpc_configured(self) -> None:
        """
        Determine if the application-vpc is configured and available as expected.
        """
        self.assertTrue(VPC.vpc_configured("application-vpc"))

    def test_application_internet_gateway_exists(self) -> None:
        """
        Determine if the application-vpc-internet-gateway exists
        """
        self.assertTrue(
            len(VPC.get_internet_gateways("application-vpc-internet-gateway")) == 1
        )

    def test_application_network_acl_exists(self) -> None:
        """
        Determine if the application-acl exists
        """
        self.assertTrue(len(VPC.get_network_acls("application-acl")) == 1)

    def test_application_dns_resolver_exists(self) -> None:
        """
        Determine if the application-dhcp-options exists
        """
        self.assertTrue(len(VPC.get_dns_resolvers("application-dhcp-options")) == 1)

    def test_application_sg_valid(self) -> None:
        """
        Ensure that the security group attached to the application-vpc is as expected
        """
        sg = SecurityGroup.get_security_groups("application-vpc-security")[0]

        self.assertTrue(sg.get("GroupName") == "application-vpc-security")
        self.validate_application_sg_rules(
            sg.get("IpPermissions"), sg.get("IpPermissionsEgress")
        )

    def test_subnets_exist(self) -> None:
        """
        Determine if each subnet in the application-vpc exists
        """
        for name, _, _, _ in SUBNETS:
            with self.subTest(name):
                self.assertEqual(len(VPC.get_subnets(name)), 1)

    def test_subnets_configured(self) -> None:
        """
        Determine if each subnet in the application-vpc is configured and available as expected.
        """
        vpc = VPC.get_vpcs("application-vpc")[0]

        for name, zone, cidr, _ in SUBNETS:
            with self.subTest(name):
                subnet = VPC.get_subnets(name)[0]
                self.assertTrue(VPC.subnet_configured(vpc, subnet, zone, cidr))

    def test_public_subnets_rt_configured(self) -> None:
        """
        Determine if each public subnet uses the public subnet routing table, which is configured and available as
        expected.
        """
        vpc = VPC.get_vpcs("application-vpc")[0]
        route_table = VPC.get_route_table("application-vpc-public-subnet-rt")[0]
        internet_gateway = VPC.get_internet_gateways(
            "application-vpc-internet-gateway"
        )[0]

        for name, _, _, public in SUBNETS:
            if not public:
                continue
            with self.subTest(name):
                subnet = VPC.get_subnets(name)[0]
                self.assertTrue(
                    VPC.route_table_configured(
                        route_table=route_table,
                        vpc_id=vpc.get("VpcId"),
                        subnet_id=subnet.get("SubnetId"),
                        igw_id=internet_gateway.get("InternetGatewayId"),
                        cidr="10.0.0.0/16",
                    )
                )

    """
    Helper methods for the application VPC
    """

    def validate_application_sg_rules(self, ingress: list, egress: list):
        """
        Ensure that the application-vpc security group rules are as expected
        :param ingress: Ingress rules for the security group
        :param egress: Egress rules for the security group
        :return: True if the security group rules exist as expected, False otherwise
        """

        def rule_exists(rules: list, protocol: str, port: int) -> bool:
            # AWS doesn't guarantee the order of the rules, so look for a match anywhere in the list
            return any(
                SecurityGroup.validate_sg_rule_cidr(
                    rule, protocol, port, port, "0.0.0.0/0"
                )
                for rule in rules
            )

        # Only HTTP, HTTPS, and ping are open to the internet
        self.assertTrue(len(ingress) == 3)
        self.assertTrue(rule_exists(ingress, "tcp", 80))
        self.assertTrue(rule_exists(ingress, "tcp", 443))
        self.assertTrue(rule_exists(ingress, "icmp", -1))

        self.assertTrue(len(egress) == 3)
        self.assertTrue(rule_exists(egress, "tcp", 80))
        self.assertTrue(rule_exists(egress, "-1", 0))
        self.assertTrue(rule_exists(egress, "tcp", 443))
