# frozen_string_literal: true

# Mission Control - Jobs Configuration
# See: https://github.com/rails/mission_control-jobs

MissionControl::Jobs.http_basic_auth_enabled = false

# For production, enable authentication with environment variables:
# MissionControl::Jobs.http_basic_auth_enabled = true
# MissionControl::Jobs.username = ENV.fetch("MISSION_CONTROL_USER", "admin")
# MissionControl::Jobs.password = ENV.fetch("MISSION_CONTROL_PASSWORD", "change_me")
