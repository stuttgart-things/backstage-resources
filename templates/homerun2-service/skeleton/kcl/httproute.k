"""
HTTPRoute (Gateway API) for ${{ values.fullName }}
"""
{%- if values.serviceType == "pitcher" %}

import labels

config = labels.config

httproute = {
    apiVersion: "gateway.networking.k8s.io/v1"
    kind: "HTTPRoute"
    metadata: {
        name: config.name
        namespace: config.namespace
        labels: labels.commonLabels
        if config.annotations or config.httpRouteAnnotations:
            annotations: {
                **config.annotations
                **config.httpRouteAnnotations
            }
    }
    spec: {
        # group + kind are admission defaults on parentRefs; rendering them
        # avoids drift between the rendered and the live object.
        parentRefs: [
            {
                group: "gateway.networking.k8s.io"
                kind: "Gateway"
                name: config.httpRouteParentRefName
                if config.httpRouteParentRefNamespace:
                    namespace: config.httpRouteParentRefNamespace
            }
        ]
        if config.httpRouteHostname:
            hostnames: [config.httpRouteHostname]
        rules: [
            {
                matches: [
                    {
                        path: {
                            type: "PathPrefix"
                            value: "/"
                        }
                    }
                ]
                # group + kind + weight are admission defaults on backendRefs.
                backendRefs: [
                    {
                        group: ""
                        kind: "Service"
                        name: config.name
                        port: config.servicePort
                        weight: 1
                    }
                ]
            }
        ]
    }
} if config.httpRouteEnabled else None
{%- else %}

# A catcher serves no HTTP port, so there is no HTTPRoute.
httproute = None
{%- endif %}
