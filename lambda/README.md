### Overview

This directory contains infrastructure and source code for AWS Lambda functions.

### Commands

**Create Lambda Zip Files**

```bash
cd daily-cost
zip -r9 AWSDailyCost.zip .
mv AWSDailyCost.zip ../AWSDailyCost.zip
cd -
```

**Get Cost Statistics from the AWS CLI**

The `daily-cost` function makes the same request each day.

```bash
# Get the daily cost for the past three days.
aws ce get-cost-and-usage --time-period Start=2020-07-01,End=2020-07-04 --granularity DAILY --metrics AmortizedCost
```

### Files

| Filename            | Description                                                                       |
|---------------------|-----------------------------------------------------------------------------------|
| `daily-cost`        | Python source code for the `daily-cost` AWS Lambda function.                      |
| `main.tf`           | Main Terraform module for creating AWS Lambda infrastructure.                     |