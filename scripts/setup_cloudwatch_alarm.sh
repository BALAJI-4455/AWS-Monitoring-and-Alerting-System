#!/bin/bash
set -euo pipefail

# AWS EC2 and CloudWatch configuration
INSTANCE_ID="i-0905c6e624ad46ce8"
REGION="ap-southeast-2"
EMAIL="abalaji721@gmail.com"
SNS_TOPIC_ARN="arn:aws:sns:ap-southeast-2:244669245261:EC2-CPU-Alerts"
ALARM_NAME="stop-ec2"

# CPU alarm threshold
CPU_THRESHOLD=80
PERIOD=300
EVALUATION_PERIODS=1

echo "Creating CloudWatch CPU alarm..."

aws cloudwatch put-metric-alarm \
  --alarm-name "$ALARM_NAME" \
  --alarm-description "EC2 CPU utilization reached 80 percent" \
  --namespace AWS/EC2 \
  --metric-name CPUUtilization \
  --dimensions "Name=InstanceId,Value=$INSTANCE_ID" \
  --statistic Average \
  --period "$PERIOD" \
  --evaluation-periods "$EVALUATION_PERIODS" \
  --threshold "$CPU_THRESHOLD" \
  --comparison-operator GreaterThanOrEqualToThreshold \
  --alarm-actions "$SNS_TOPIC_ARN" \
  --region "$REGION"

echo "CloudWatch alarm created successfully."

echo "Checking alarm status..."

aws cloudwatch describe-alarms \
  --alarm-names "$ALARM_NAME" \
  --region "$REGION"
