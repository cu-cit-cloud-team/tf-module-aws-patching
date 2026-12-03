output "patching_log_group_name" {
  value = var.patching_log_group_name
}

output "scanning_log_group_name" {
  value = var.scanning_log_group_name
}

output "chatbot_sns_topic_arns" {
  description = "Map of task name (cleanup, patching, scanning) to the sorted list of SNS topics receiving its Chatbot notifications. Empty when disabled."
  value = {
    for task in distinct([for n in local.chatbot_notifications : n.task]) :
    task => sort(distinct([for n in local.chatbot_notifications : n.topic_arn if n.task == task]))
  }
}
