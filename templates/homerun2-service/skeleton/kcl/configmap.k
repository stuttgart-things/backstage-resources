"""
ConfigMap for ${{ values.fullName }}: the non-secret settings (envFrom)
"""

import labels

config = labels.config

configMap = {
    apiVersion: "v1"
    kind: "ConfigMap"
    metadata: {
        name: "{}-config".format(config.name)
        namespace: config.namespace
        labels: labels.commonLabels
    }
    data: {
        LOG_FORMAT: config.logFormat
        LOG_LEVEL: config.logLevel
        REDIS_ADDR: config.redisAddr
        REDIS_PORT: str(config.redisPort)
        REDIS_STREAM: config.redisStream
{%- if values.serviceType == "pitcher" %}
        PORT: str(config.containerPort)
        PITCHER_MODE: config.pitcherMode
{%- endif %}
{%- if values.serviceType == "catcher" %}
        CONSUMER_GROUP: config.consumerGroup
{%- endif %}
        **config.extraEnvVars
    }
}
