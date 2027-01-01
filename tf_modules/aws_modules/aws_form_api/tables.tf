# These hold personal details, so they can't be deleted by accident and can be restored to any point in the last 35 days.
resource "aws_dynamodb_table" "submissions" {
  name                        = "${var.name}-submissions"
  billing_mode                = "PAY_PER_REQUEST"
  hash_key                    = "id"
  deletion_protection_enabled = true

  attribute {
    name = "id"
    type = "S"
  }
  point_in_time_recovery {
    enabled = true
  }
}

resource "aws_dynamodb_table" "subscribers" {
  name                        = "${var.name}-subscribers"
  billing_mode                = "PAY_PER_REQUEST"
  hash_key                    = "email"
  deletion_protection_enabled = true

  attribute {
    name = "email"
    type = "S"
  }
  point_in_time_recovery {
    enabled = true
  }
}
