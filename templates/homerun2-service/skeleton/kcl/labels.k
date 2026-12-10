"""
Common labels and the config instance for ${{ values.fullName }} resources
"""

import schema

_truthy = [True, "True", "true"]

# Get command-line options (kcl run -D / -Y, Dagger KCL module parameters)
_image = option("config.image")
_namespace = option("config.namespace")
_replicas = option("config.replicas")
_redisAddr = option("config.redisAddr")
_redisPort = option("config.redisPort")
_redisStream = option("config.redisStream")
_redisPassword = option("config.redisPassword")
{%- if values.serviceType == "pitcher" %}
_pitcherMode = option("config.pitcherMode")
_authToken = option("config.authToken")
_httpRouteEnabled = option("config.httpRouteEnabled")
_httpRouteParentRefName = option("config.httpRouteParentRefName")
_httpRouteParentRefNamespace = option("config.httpRouteParentRefNamespace")
_httpRouteHostname = option("config.httpRouteHostname")
_httpRouteAnnotations = option("config.httpRouteAnnotations") or {}
{%- endif %}
{%- if values.serviceType == "catcher" %}
_consumerGroup = option("config.consumerGroup")
{%- endif %}
_logFormat = option("config.logFormat")
_logLevel = option("config.logLevel")
_extraEnvVars = option("config.extraEnvVars") or {}
_labels = option("config.labels") or {}
_annotations = option("config.annotations") or {}

# Config instance with command-line overrides
config: schema.Homerun2Service = schema.Homerun2Service {
    if _image:
        image = _image
    if _namespace:
        namespace = _namespace
    if _replicas != None:
        replicas = int(_replicas)
    if _redisAddr:
        redisAddr = _redisAddr
    if _redisPort:
        redisPort = _redisPort
    if _redisStream:
        redisStream = _redisStream
    if _redisPassword:
        redisPassword = _redisPassword
{%- if values.serviceType == "pitcher" %}
    if _pitcherMode:
        pitcherMode = _pitcherMode
    if _authToken:
        authToken = _authToken
    if _httpRouteEnabled != None:
        httpRouteEnabled = _httpRouteEnabled in _truthy
    if _httpRouteParentRefName:
        httpRouteParentRefName = _httpRouteParentRefName
    if _httpRouteParentRefNamespace:
        httpRouteParentRefNamespace = _httpRouteParentRefNamespace
    if _httpRouteHostname:
        httpRouteHostname = _httpRouteHostname
    if _httpRouteAnnotations:
        httpRouteAnnotations = _httpRouteAnnotations
{%- endif %}
{%- if values.serviceType == "catcher" %}
    if _consumerGroup:
        consumerGroup = _consumerGroup
{%- endif %}
    if _logFormat:
        logFormat = _logFormat
    if _logLevel:
        logLevel = _logLevel
    if _extraEnvVars:
        extraEnvVars = _extraEnvVars
    if _labels:
        labels = _labels
    if _annotations:
        annotations = _annotations
}

# Common labels applied to all resources
commonLabels = {
    "app.kubernetes.io/name": config.name
    "app.kubernetes.io/instance": config.name
{%- if values.serviceType == "pitcher" %}
    "app.kubernetes.io/component": "api"
{%- endif %}
{%- if values.serviceType == "catcher" %}
    "app.kubernetes.io/component": "consumer"
{%- endif %}
    "app.kubernetes.io/part-of": "homerun2"
    **config.labels
}

# Selector labels for pods
selectorLabels = {
    "app.kubernetes.io/name": config.name
    "app.kubernetes.io/instance": config.name
}
