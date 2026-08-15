data "aws_caller_identity" "current" {}

data "aws_partition" "current" {}

locals {
  identity_arns = [
    for identity in var.ses_identities :
    "arn:${data.aws_partition.current.partition}:ses:${var.aws_region}:${data.aws_caller_identity.current.account_id}:identity/${identity}"
  ]

  notification_bindings = merge(
    {
      for identity in var.ses_identities : "${identity}:Bounce" => {
        identity          = identity
        notification_type = "Bounce"
      }
    },
    {
      for identity in var.ses_identities : "${identity}:Complaint" => {
        identity          = identity
        notification_type = "Complaint"
      }
    },
  )
}

data "aws_iam_policy_document" "feedback_kms" {
  statement {
    sid       = "EnableAccountAdministration"
    effect    = "Allow"
    actions   = ["kms:*"]
    resources = ["*"]

    principals {
      type        = "AWS"
      identifiers = ["arn:${data.aws_partition.current.partition}:iam::${data.aws_caller_identity.current.account_id}:root"]
    }
  }

  statement {
    sid    = "AllowSesFeedbackEncryption"
    effect = "Allow"
    actions = [
      "kms:Decrypt",
      "kms:GenerateDataKey*",
    ]
    resources = ["*"]

    principals {
      type        = "Service"
      identifiers = ["ses.amazonaws.com"]
    }
  }
}

resource "aws_kms_key" "feedback" {
  description             = "Encrypts SES bounce and complaint notifications for Listmonk"
  deletion_window_in_days = 30
  enable_key_rotation     = true
  policy                  = data.aws_iam_policy_document.feedback_kms.json
}

resource "aws_kms_alias" "feedback" {
  name          = "alias/lucid-listmonk-ses-feedback"
  target_key_id = aws_kms_key.feedback.key_id
}

resource "aws_sns_topic" "feedback" {
  name              = var.topic_name
  kms_master_key_id = aws_kms_key.feedback.arn
}

data "aws_iam_policy_document" "feedback_topic" {
  statement {
    sid       = "AllowAccountAdministration"
    effect    = "Allow"
    actions   = ["sns:*"]
    resources = [aws_sns_topic.feedback.arn]

    principals {
      type        = "AWS"
      identifiers = ["arn:${data.aws_partition.current.partition}:iam::${data.aws_caller_identity.current.account_id}:root"]
    }
  }

  statement {
    sid       = "AllowSesIdentityFeedback"
    effect    = "Allow"
    actions   = ["sns:Publish"]
    resources = [aws_sns_topic.feedback.arn]

    principals {
      type        = "Service"
      identifiers = ["ses.amazonaws.com"]
    }

    condition {
      test     = "StringEquals"
      variable = "AWS:SourceAccount"
      values   = [data.aws_caller_identity.current.account_id]
    }

    condition {
      test     = "ArnLike"
      variable = "AWS:SourceArn"
      values   = local.identity_arns
    }
  }
}

resource "aws_sns_topic_policy" "feedback" {
  arn    = aws_sns_topic.feedback.arn
  policy = data.aws_iam_policy_document.feedback_topic.json
}

resource "aws_sns_topic_subscription" "listmonk" {
  topic_arn                       = aws_sns_topic.feedback.arn
  protocol                        = "https"
  endpoint                        = "${trimsuffix(var.listmonk_base_url, "/")}/webhooks/service/ses"
  endpoint_auto_confirms          = true
  confirmation_timeout_in_minutes = 5

  depends_on = [aws_sns_topic_policy.feedback]
}

resource "aws_ses_identity_notification_topic" "feedback" {
  for_each = local.notification_bindings

  identity                 = each.value.identity
  notification_type        = each.value.notification_type
  topic_arn                = aws_sns_topic.feedback.arn
  include_original_headers = true

  depends_on = [aws_sns_topic_policy.feedback]
}
