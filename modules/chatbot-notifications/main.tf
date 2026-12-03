###############################################################################
# EVENTBRIDGE -> AWS CHATBOT (Amazon Q Developer in chat applications)
#
# Converts "Maintenance Window Task Execution State-change Notification" events
# for one maintenance window into Chatbot custom notifications:
# https://docs.aws.amazon.com/chatbot/latest/adminguide/custom-notifs.html
###############################################################################

resource "aws_cloudwatch_event_rule" "this" {
  name        = "${var.base_name}-patching-${var.task_name}-task-state-change${var.name_suffix == "" ? "" : "-${var.name_suffix}"}"
  description = "SSM maintenance window task state changes for the ${var.task_name} window of ${var.base_name}"

  event_pattern = jsonencode({
    source        = ["aws.ssm"]
    "detail-type" = ["Maintenance Window Task Execution State-change Notification"]
    detail = {
      "window-id" = [var.window_id]
      status      = var.notification_statuses
    }
  })
}

resource "aws_cloudwatch_event_target" "this" {
  rule = aws_cloudwatch_event_rule.this.name
  arn  = var.sns_topic_arn

  input_transformer {
    input_paths = {
      status      = "$.detail.status"
      windowId    = "$.detail.window-id"
      executionId = "$.detail.window-execution-id"
      taskId      = "$.detail.task-execution-id"
      startTime   = "$.detail.start-time"
      endTime     = "$.detail.end-time"
      account     = "$.account"
      region      = "$.region"
    }

    # Literal template (not jsonencode) so the <placeholders> are not escaped
    input_template = <<-EOT
      {
        "version": "1.0",
        "source": "custom",
        "content": {
          "textType": "client-markdown",
          "title": "SSM ${var.base_name} patching (${var.task_name}) task <status>",
          "description": "*Window:* <windowId>\n*Window execution:* <executionId>\n*Task execution:* <taskId>\n*Status:* <status>\n*Started:* <startTime>\n*Ended:* <endTime>\n*Account/Region:* <account> / <region>",
          "nextSteps": [
            "Review the execution at https://<region>.console.aws.amazon.com/systems-manager/maintenance-windows/<windowId>/executions/<executionId>/tasks/<taskId>"
          ],
          "keywords": ["ssm", "patching", "${var.task_name}", "<status>"]
        }
      }
    EOT
  }
}
