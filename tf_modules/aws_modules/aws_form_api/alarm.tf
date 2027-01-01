# Alerts go through SNS, not SES, so they still arrive when SES is what broke.
resource "aws_sns_topic" "alerts" {
  name = "${var.name}-forms-alerts"
}

# AWS emails a confirmation link to this inbox after the first apply. Alerts start once it's clicked.
resource "aws_sns_topic_subscription" "alerts" {
  topic_arn = aws_sns_topic.alerts.arn
  protocol  = "email"
  endpoint  = var.notify_email
}

resource "aws_cloudwatch_log_metric_filter" "errors" {
  name           = "${var.name}-forms-errors"
  log_group_name = aws_cloudwatch_log_group.function.name
  # FORM_ERROR is a failed save or email. The others are crashes and timeouts.
  pattern = "?FORM_ERROR ?\"Invoke Error\" ?\"Uncaught Exception\" ?\"Task timed out\" ?\"Runtime.\""

  metric_transformation {
    name      = "${var.name}-forms-errors"
    namespace = "XMG"
    value     = "1"
  }
}

resource "aws_cloudwatch_metric_alarm" "errors" {
  alarm_name          = "${var.name}-forms-errors"
  alarm_description   = "A website form failed to save or email. Check the ${var.name}-submissions table for entries that were not emailed."
  namespace           = "XMG"
  metric_name         = aws_cloudwatch_log_metric_filter.errors.metric_transformation[0].name
  statistic           = "Sum"
  period              = 300
  evaluation_periods  = 1
  threshold           = 1
  comparison_operator = "GreaterThanOrEqualToThreshold"
  treat_missing_data  = "notBreaching"
  alarm_actions       = [aws_sns_topic.alerts.arn]
}
