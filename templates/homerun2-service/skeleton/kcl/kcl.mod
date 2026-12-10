[package]
name = "deploy-${{ values.fullName }}"
version = "0.1.0"
description = "KCL module for deploying ${{ values.fullName }} on Kubernetes"

[profile]
entries = [
    "main.k"
]
