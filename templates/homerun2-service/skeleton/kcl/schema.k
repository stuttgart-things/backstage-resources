"""
Schema definition for ${{ values.fullName }} deployment configuration
"""

schema Homerun2Service:
    """Configuration for ${{ values.fullName }} Kubernetes deployment"""

    # Metadata
    name: str = "${{ values.fullName }}"
    namespace: str = "homerun2"

    # Image
    # Placeholder for local renders only: the Release workflow replaces it
    # with the released version (kustomize-image-key: config.image), so the
    # published kustomize base pins a real tag.
    image: str = "ghcr.io/${{ values.orgName }}/${{ values.fullName }}:main"
    imagePullPolicy: str = "IfNotPresent"

    # Replicas and resources
    replicas: int = 1
    cpuRequest: str = "50m"
    cpuLimit: str = "200m"
    memoryRequest: str = "64Mi"
    memoryLimit: str = "256Mi"

    # Redis (REDIS_ADDR, REDIS_PORT, REDIS_STREAM; REDIS_PASSWORD from the
    # <name>-redis Secret, rendered when redisPassword is set)
    redisAddr: str = "redis-stack.homerun2.svc.cluster.local"
    redisPort: int | str = "6379"
    redisStream: str = "${{ values.redisStream }}"
    redisPassword: str = ""
{%- if values.serviceType == "pitcher" %}

    # Pitcher backend (PITCHER_MODE): redis or file
    pitcherMode: str = "redis"

    # Bearer token for POST /pitch (AUTH_TOKEN). Set, it is rendered into the
    # <name>-token Secret (key auth-token); empty, that Secret has to exist
    # in the namespace already.
    authToken: str = ""

    # Service (the HTTP server listens on containerPort, env PORT)
    serviceType: str = "ClusterIP"
    servicePort: int = 80
    containerPort: int = 8080

    # HTTPRoute (Gateway API)
    httpRouteEnabled: bool = False
    httpRouteParentRefName: str = ""
    httpRouteParentRefNamespace: str = ""
    httpRouteHostname: str = ""
    httpRouteAnnotations: {str:str} = {}
{%- endif %}
{%- if values.serviceType == "catcher" %}

    # Consumer group (CONSUMER_GROUP). More replicas share the group; each
    # pod is its own consumer (CONSUMER_NAME is the pod name).
    consumerGroup: str = "${{ values.consumerGroup }}"
{%- endif %}

    # Logging (LOG_FORMAT: json or text, LOG_LEVEL: debug, info, warn, error)
    logFormat: str = "json"
    logLevel: str = "info"

    # Extra environment variables, added to the ConfigMap
    extraEnvVars: {str:str} = {}

    # Labels and annotations
    labels: {str:str} = {}
    annotations: {str:str} = {}

    check:
        name != "", "name must not be empty"
        namespace != "", "namespace must not be empty"
        replicas >= 0, "replicas must be >= 0"
        logFormat in ["json", "text"], "logFormat must be json or text"
{%- if values.serviceType == "pitcher" %}
        pitcherMode in ["redis", "file"], "pitcherMode must be redis or file"
        servicePort >= 1 and servicePort <= 65535, "servicePort must be valid"
        containerPort >= 1 and containerPort <= 65535, "containerPort must be valid"
        not httpRouteEnabled or httpRouteParentRefName != "", "httpRouteParentRefName is required with httpRouteEnabled"
{%- endif %}
{%- if values.serviceType == "catcher" %}
        consumerGroup != "", "consumerGroup must not be empty"
{%- endif %}
