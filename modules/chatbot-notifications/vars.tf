variable "base_name" {
  description = "Base name used in the rule name and notification title."
  type        = string
}

variable "name_suffix" {
  description = "Optional suffix appended to the rule name to keep it unique when one window has several notification rules."
  type        = string
  default     = ""
}

variable "notification_statuses" {
  description = "Task execution statuses to notify on. Valid values: CANCELLED, CANCELLING, FAILED, IN_PROGRESS, SUCCESS, TIMED_OUT."
  type        = list(string)
  default     = ["FAILED", "TIMED_OUT", "CANCELLED"]
}

variable "task_name" {
  description = "Short name of the task (for example cleanup, patching or scanning) used in the rule name and notification title."
  type        = string
}

variable "sns_topic_arn" {
  description = "ARN of a standard SNS topic that Chatbot is subscribed to. The topic policy must allow events.amazonaws.com to sns:Publish."
  type        = string
  nullable    = false
}

variable "window_id" {
  description = "ID of the SSM maintenance window to report on."
  type        = string
}
