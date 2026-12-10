"""
Secrets for ${{ values.fullName }}
"""

import base64
import labels

config = labels.config

# Redis password, rendered only when set
secretRedis = {
    apiVersion: "v1"
    kind: "Secret"
    metadata: {
        name: "{}-redis".format(config.name)
        namespace: config.namespace
        labels: labels.commonLabels
    }
    type: "Opaque"
    data: {
        password: base64.encode(config.redisPassword)
    }
} if config.redisPassword else None
{%- if values.serviceType == "pitcher" %}

# Auth token for POST /pitch, rendered only when set; otherwise the
# <name>-token Secret is expected in the namespace.
secretToken = {
    apiVersion: "v1"
    kind: "Secret"
    metadata: {
        name: "{}-token".format(config.name)
        namespace: config.namespace
        labels: labels.commonLabels
    }
    type: "Opaque"
    data: {
        "auth-token": base64.encode(config.authToken)
    }
} if config.authToken else None
{%- else %}

# A catcher has no auth token.
secretToken = None
{%- endif %}
