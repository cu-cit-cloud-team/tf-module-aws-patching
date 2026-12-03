variable "base_name" {
  description = "The base name for the resources"
  type        = string
  default     = "generic"
}

variable "cleanup_commands" {
  default = [
    "apt-get --yes autoremove"
  ]
}

variable "cleanup_cron" {
  default = "cron(30 7 ? * TUE *)"
}

variable "cleanup_enabled" {
  default = false
}

variable "cleanup_log_group_create" {
  default = true
}

variable "cleanup_log_group_name" {
  default = "/ssm/patching-cleanup"
}

variable "cleanup_log_retention_days" {
  default = 90
}

variable "cleanup_target_group_tag_key" {
  default = "Patch Group"
}

variable "cleanup_target_group_tag_values" {
  type    = list(string)
  default = ["default"]
}

variable "patching_cron" {
  default = "cron(0 7 ? * TUE *)"
}

variable "patching_enabled" {
  default = true
}

variable "patching_log_group_create" {
  default = true
}

variable "patching_log_group_name" {
  default = "/ssm/patching"
}

variable "patching_log_retention_days" {
  default = 90
}

variable "patching_allow_reboot" {
  default = true
}

variable "patching_target_group_tag_key" {
  default = "Patch Group"
}

variable "patching_target_group_tag_values" {
  type    = list(string)
  default = ["default"]
}

variable "scanning_cron" {
  default = "cron(0 8 ? * * *)"
}

variable "scanning_enabled" {
  default = true
}

variable "scanning_target_group_tag_key" {
  default = "Patch Group"
}

variable "scanning_target_group_tag_values" {
  type    = list(string)
  default = ["default"]
}

variable "scanning_log_group_create" {
  default = true
}

variable "scanning_log_group_name" {
  default = "/ssm/scanning"
}

variable "scanning_log_retention_days" {
  default = 60
}

variable "maintenance_window_timezone" {
  default = "America/New_York"
}

variable "maintenance_window_duration" {
  default = 2
}

variable "maintenance_window_cutoff" {
  default = 1
}

variable "cleanup_notification_config" {
  description = "Optional SSM notification_config for the cleanup maintenance window task. Null disables notifications."
  type = object({
    notification_arn    = optional(string)
    notification_events = optional(list(string))
    notification_type   = optional(string)
  })
  default = null
}

variable "patching_notification_config" {
  description = "Optional SSM notification_config for the patching maintenance window task. Null disables notifications."
  type = object({
    notification_arn    = optional(string)
    notification_events = optional(list(string))
    notification_type   = optional(string)
  })
  default = null
}

variable "scanning_notification_config" {
  description = "Optional SSM notification_config for the scanning maintenance window task. Null disables notifications."
  type = object({
    notification_arn    = optional(string)
    notification_events = optional(list(string))
    notification_type   = optional(string)
  })
  default = null
}

variable "chatbot_notification_config" {
  description = <<-EOT
    Optional EventBridge notifications for Amazon Q Developer in chat applications (AWS Chatbot). Each entry converts SSM "Maintenance Window Task Execution State-change Notification" events of one task into Chatbot custom notifications published to an SNS topic. Several entries may target the same task, for example to send FAILED events to one topic and SUCCESS events to another. Null disables notifications.
    - target_task: "patching", "cleanup" or "scanning". The task's maintenance window must exist.
    - chatbot_sns_topic_arn: standard SNS topic that Chatbot is subscribed to. Its policy must allow events.amazonaws.com to sns:Publish.
    - notification_events: task execution statuses to notify on. Valid values: CANCELLED, CANCELLING, FAILED, IN_PROGRESS, SUCCESS, TIMED_OUT. Null means FAILED, TIMED_OUT and CANCELLED.
  EOT
  type = set(object({
    target_task           = string
    chatbot_sns_topic_arn = string
    notification_events   = optional(list(string))
  }))
  default = null

  validation {
    condition = var.chatbot_notification_config == null ? true : alltrue([
      for c in var.chatbot_notification_config :
      contains(["patching", "cleanup", "scanning"], c.target_task)
    ])
    error_message = "Each target_task must be one of: patching, cleanup, scanning."
  }

  validation {
    condition = var.chatbot_notification_config == null ? true : alltrue(flatten([
      for c in var.chatbot_notification_config : [
        for e in coalesce(c.notification_events, ["FAILED"]) :
        contains(["CANCELLED", "CANCELLING", "FAILED", "IN_PROGRESS", "SUCCESS", "TIMED_OUT"], e)
      ]
    ]))
    error_message = "Each notification_events value must be one of: CANCELLED, CANCELLING, FAILED, IN_PROGRESS, SUCCESS, TIMED_OUT."
  }
}
