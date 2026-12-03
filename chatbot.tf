###############################################################################
# EVENTBRIDGE -> AWS CHATBOT (Amazon Q Developer in chat applications)
#
# Converts "Maintenance Window Task Execution State-change Notification" events
# into Chatbot custom notifications:
# https://docs.aws.amazon.com/chatbot/latest/adminguide/custom-notifs.html
###############################################################################

locals {
  chatbot_window_ids = {
    cleanup  = one(aws_ssm_maintenance_window.cleanup[*].id)
    patching = one(aws_ssm_maintenance_window.patching[*].id)
    scanning = one(aws_ssm_maintenance_window.scanning[*].id)
  }

  # One entry per chatbot_notification_config element whose maintenance window exists.
  # The hash keeps keys (and rule names) stable and unique when a task has several entries.
  chatbot_notifications = {
    for c in coalesce(var.chatbot_notification_config, []) :
    "${c.target_task}-${substr(md5("${c.chatbot_sns_topic_arn}|${join(",", sort(coalesce(c.notification_events, [])))}"), 0, 8)}" => {
      task      = c.target_task
      window_id = local.chatbot_window_ids[c.target_task]
      topic_arn = c.chatbot_sns_topic_arn
      statuses  = c.notification_events
    }
    if local.chatbot_window_ids[c.target_task] != null
  }
}

module "chatbot_notifications" {
  source   = "./modules/chatbot-notifications"
  for_each = local.chatbot_notifications

  base_name             = var.base_name
  task_name             = each.value.task
  name_suffix           = substr(each.key, length(each.value.task) + 1, -1)
  window_id             = each.value.window_id
  sns_topic_arn         = each.value.topic_arn
  notification_statuses = each.value.statuses != null ? each.value.statuses : ["FAILED", "TIMED_OUT", "CANCELLED"]
}
