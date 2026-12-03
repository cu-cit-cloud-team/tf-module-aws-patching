# tf-module-aws-patching

Simple scanning and patching for EC2 instances using AWS System Manager

## Change Log

### 1.1.0
- Add support for `notification_config` in the `aws_ssm_maintenance_window_task` resources.
  - New optional input variables, one per task: `cleanup_notification_config`, `patching_notification_config` and `scanning_notification_config`.
  - Each is an object with optional `notification_arn`, `notification_events` (list) and `notification_type` attributes, applied to the task's `run_command_parameters`.
  - All default to `null`, in which case no `notification_config` block is created, so existing usage is unaffected.
  - Requires Terraform 1.3 or later (uses `optional()` object attributes).
  - Example:
    ```hcl
    patching_notification_config = {
      notification_arn    = aws_sns_topic.patching.arn
      notification_events = ["Failed", "TimedOut"]
      notification_type   = "Invocation"
    }
    ```
- Add optional EventBridge notifications for AWS Chatbot (Amazon Q Developer in chat applications), since Chatbot doesn't support the SNS messages sent by `notification_config`.
  - Set `chatbot_notification_config` (default `null`, disabled) to a set of objects. Each object creates an EventBridge rule matching "Maintenance Window Task Execution State-change Notification" events for one task's window, plus a target that converts them to Chatbot custom notifications. A task can have several objects, so different events can go to different topics.
    - `target_task`: `cleanup`, `patching` or `scanning`. Entries for a task whose window doesn't exist are ignored.
    - `chatbot_sns_topic_arn`: an existing SNS topic that Chatbot is subscribed to and whose policy allows `events.amazonaws.com` to publish. The module does not create the topic.
    - `notification_events`: statuses to report (default `FAILED`, `TIMED_OUT`, `CANCELLED`).
    ```hcl
    chatbot_notification_config = [
      { target_task = "patching", chatbot_sns_topic_arn = aws_sns_topic.alerts.arn },
      { target_task = "patching", chatbot_sns_topic_arn = aws_sns_topic.info.arn, notification_events = ["SUCCESS"] },
    ]
    ```
  - This replaces the unreleased `chatbot_notifications_enabled`, `chatbot_sns_topic_arn`, `chatbot_notification_statuses` and `<task>_chatbot_*` variables.
  - New output `chatbot_sns_topic_arns` (map of task name to list of topic ARNs).
  - The EventBridge rule and target live in the sub-module `modules/chatbot-notifications`, which can also be used on its own with any maintenance window:
    ```hcl
    module "patching_chatbot" {
      source = "git::https://github.com/cu-cit-cloud-team/tf-module-aws-patching.git//modules/chatbot-notifications"

      base_name     = "myapp"
      task_name     = "patching"
      window_id     = aws_ssm_maintenance_window.mine.id
      sns_topic_arn = aws_sns_topic.ops.arn
    }
    ```
- Add the `modules/chatbot-notifications` sub-module.
  - Creates one EventBridge rule and SNS target for a single maintenance window task. Inputs: `base_name`, `task_name`, `window_id`, `sns_topic_arn`, plus optional `notification_statuses` and `name_suffix`.
  - Outputs `rule_name` and `rule_arn`.
  - The root module uses it to implement `chatbot_notification_config`.
- Update auto-release workflow to use specific commit hashes for actions instead of latest versions and to use `softprops/action-gh-release` instead of `marvinpinto/action-automatic-releases`

### 2024-11-07
- Moved repository from https://github.com/CU-CommunityApps/tf-module-aws-patching to https://github.com/cu-cit-cloud-team/tf-module-aws-patching as part of Cornell Github Organization restructuring.

### 1.0.0
- Add `base_name` variable to use in naming resources to avoid name clashes.
- Create maintenance window resources only if the task they implement is enabled.
- Fix bug where scanning maintenance window was incorrectly enabled if patching was enabled.

### 0.3.0
- Add optional maintenance window to run patching cleanup commands. By default this is not enabled. By default, this runs `apt-get --yes autoremove` the the set of commands can be customized.
- add auto-release Github workflow

### 0.2.0
- add CloudWatch Log Insights query definitions for errors in stdout and stderr, for both patching and scanning

### 0.1.0
- Initial release

## Using the Module

```
module "scanning_patching" {
  source = "git@github.com:cu-cit-cloud-team/tf-module-aws-patching.git?ref=v0.1.0"
}
```

Using the module defaults:
- patching and scanning will be targeted to EC2 instances tagged with `"Patch Group" = "default"`
- patching will occur on Tuesdays at 7am in the `America/New_York` time zone
- patching allows reboot, if needed. To change this behavior, set `patching_allow_reboot` to `false`.
- scanning will occur daily at 8am in the `America/New_York` time zone

## Auto-Release

This repository is configured with a Github workflow to automatically created releases.
```
$ git add .
$ git commit -m "blah, blah"
$ git tag -a v1.0.0 -m "v1.0.0"
$ git push origin --follow-tags

# OR, if you have set the global push.followTags settings to true
$ git push origin
```

## Limitations

This module uses the default AWS patch baseline for all operating systems.
