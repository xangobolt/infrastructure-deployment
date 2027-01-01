data "archive_file" "function" {
  type        = "zip"
  output_path = "${path.module}/function.zip"

  dynamic "source" {
    for_each = ["index.mjs", "forms.mjs"]
    content {
      filename = source.value
      content  = file("${path.module}/function/${source.value}")
    }
  }
}

data "aws_iam_policy_document" "trust" {
  statement {
    actions = ["sts:AssumeRole"]
    principals {
      type        = "Service"
      identifiers = ["lambda.amazonaws.com"]
    }
  }
}

# The function can add entries but never read them back.
data "aws_iam_policy_document" "function" {
  statement {
    actions   = ["dynamodb:PutItem"]
    resources = [aws_dynamodb_table.submissions.arn, aws_dynamodb_table.subscribers.arn]
  }
  statement {
    actions   = ["logs:CreateLogStream", "logs:PutLogEvents"]
    resources = ["${aws_cloudwatch_log_group.function.arn}:*"]
  }
  dynamic "statement" {
    for_each = aws_sesv2_email_identity.domain
    content {
      actions = ["ses:SendEmail"]
      # In the SES sandbox the recipient's identity is checked as well as the sender's.
      resources = [statement.value.arn, replace(statement.value.arn, "identity/${var.domain_name}", "identity/${var.notify_email}")]
    }
  }
}

resource "aws_iam_role" "function" {
  name                 = "${var.name}-forms"
  description          = "Saves and emails website form posts"
  assume_role_policy   = data.aws_iam_policy_document.trust.json
  permissions_boundary = var.role_permissions_boundary_arn
}

resource "aws_iam_role_policy" "function" {
  name   = "save-and-notify"
  role   = aws_iam_role.function.id
  policy = data.aws_iam_policy_document.function.json
}

resource "aws_cloudwatch_log_group" "function" {
  name              = "/aws/lambda/${var.name}-forms"
  retention_in_days = 90
}

resource "aws_lambda_function" "forms" {
  function_name    = "${var.name}-forms"
  role             = aws_iam_role.function.arn
  runtime          = "nodejs24.x"
  architectures    = ["arm64"]
  handler          = "index.handler"
  memory_size      = 256
  timeout          = 10
  filename         = data.archive_file.function.output_path
  source_code_hash = data.archive_file.function.output_base64sha256

  environment {
    variables = {
      SUBMISSIONS_TABLE = aws_dynamodb_table.submissions.name
      SUBSCRIBERS_TABLE = aws_dynamodb_table.subscribers.name
      FROM_EMAIL        = var.enable_email ? "XMG website <forms@${var.domain_name}>" : ""
      NOTIFY_EMAIL      = var.notify_email
    }
  }

  depends_on = [aws_iam_role_policy.function, aws_cloudwatch_log_group.function]
}
