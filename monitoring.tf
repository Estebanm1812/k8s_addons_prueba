resource "helm_release" "prometheus" {
  namespace        = "monitoring"
  create_namespace = true
  name             = "prometheus"
  repository       = "https://prometheus-community.github.io/helm-charts"
  chart            = "prometheus"
  version          = var.prometheus_version
  wait             = false

  values = [
    <<-EOT
    server:
      retention: 15d

      persistentVolume:
        enabled: true
        size: 20Gi
        storageClass: gp2

      resources:
        requests:
          cpu: 200m
          memory: 512Mi
        limits:
          cpu: 500m
          memory: 1Gi

      service:
        type: ClusterIP
        port: 9090

    extraFlags:
      - web.enable-lifecycle
      - web.enable-remote-write-receiver

    alertmanager:
      enabled: false
    prometheus-node-exporter:
      enabled: false
    prometheus-pushgateway:
      enabled: false
    kube-state-metrics:
      enabled: false
    EOT
  ]
}

resource "helm_release" "grafana_alloy" {
  namespace        = "grafana-alloy"
  create_namespace = true
  name             = "alloy"
  repository       = "https://grafana.github.io/helm-charts"
  chart            = "alloy"
  version          = var.alloy_version
  wait             = false

  values = [
    <<-EOT
    alloy:
      configMap:
        create: true
        content: |
          discovery.kubernetes "nodes" {
            role = "node"
          }

          prometheus.scrape "kubelet" {
            targets    = discovery.kubernetes.nodes.targets
            job_name   = "kubelet"
            scheme     = "https"
            tls_config {
              ca_file              = "/var/run/secrets/kubernetes.io/serviceaccount/ca.crt"
              insecure_skip_verify = true
            }
            bearer_token_file = "/var/run/secrets/kubernetes.io/serviceaccount/token"
            metrics_path      = "/metrics"

            forward_to = [prometheus.remote_write.prometheus.receiver]
          }

          prometheus.scrape "cadvisor" {
            targets    = discovery.kubernetes.nodes.targets
            job_name   = "cadvisor"
            scheme     = "https"
            tls_config {
              ca_file              = "/var/run/secrets/kubernetes.io/serviceaccount/ca.crt"
              insecure_skip_verify = true
            }
            bearer_token_file = "/var/run/secrets/kubernetes.io/serviceaccount/token"
            metrics_path      = "/metrics/cadvisor"

            forward_to = [prometheus.remote_write.prometheus.receiver]
          }

          discovery.kubernetes "pods" {
            role = "pod"
          }

          discovery.relabel "pods" {
            targets = discovery.kubernetes.pods.targets

            rule {
              source_labels = ["__meta_kubernetes_pod_annotation_prometheus_io_scrape"]
              action        = "keep"
              regex         = "true"
            }

            rule {
              source_labels = ["__meta_kubernetes_pod_annotation_prometheus_io_port"]
              action        = "replace"
              target_label  = "__address__"
              regex         = "(.+)"
              replacement   = "${1}"
            }

            rule {
              source_labels = ["__meta_kubernetes_namespace"]
              target_label  = "namespace"
            }

            rule {
              source_labels = ["__meta_kubernetes_pod_name"]
              target_label  = "pod"
            }

            rule {
              source_labels = ["__meta_kubernetes_pod_node_name"]
              target_label  = "node"
            }
          }

          prometheus.scrape "pods" {
            targets    = discovery.relabel.pods.output
            job_name   = "kubernetes-pods"
            forward_to = [prometheus.remote_write.prometheus.receiver]
          }

          prometheus.remote_write "prometheus" {
            endpoint {
              url = "http://prometheus-server.monitoring.svc.cluster.local:9090/api/v1/write"
            }
          }

    serviceAccount:
      create: true
      name: grafana-alloy

    rbac:
      create: true
      clusterRole: true

    controller:
      type: daemonset
      tolerations:
        - operator: Exists
    EOT
  ]

  depends_on = [helm_release.prometheus]
}
