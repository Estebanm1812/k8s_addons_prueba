data "aws_ecrpublic_authorization_token" "token" {
  provider = aws.us_east_1
}

data "http" "karpenter_crd_nodepools" {
  url = "https://raw.githubusercontent.com/aws/karpenter-provider-aws/v${var.karpenter_version}/pkg/apis/crds/karpenter.sh_nodepools.yaml"
}

data "http" "karpenter_crd_ec2nodeclasses" {
  url = "https://raw.githubusercontent.com/aws/karpenter-provider-aws/v${var.karpenter_version}/pkg/apis/crds/karpenter.k8s.aws_ec2nodeclasses.yaml"
}

locals {
  karpenter_crd_manifests = concat(
    [
      for manifest in split("---", data.http.karpenter_crd_nodepools.response_body) :
      yamldecode(manifest)
      if try(yamldecode(manifest), null) != null
    ],
    [
      for manifest in split("---", data.http.karpenter_crd_ec2nodeclasses.response_body) :
      yamldecode(manifest)
      if try(yamldecode(manifest), null) != null
    ]
  )
}

resource "kubernetes_manifest" "karpenter_crds" {
  for_each = {
    for m in local.karpenter_crd_manifests :
    "${m.apiVersion}-${m.kind}-${m.metadata.name}" => m
  }

  manifest = each.value
}

resource "time_sleep" "wait_for_karpenter_crds" {
  depends_on = [kubernetes_manifest.karpenter_crds]

  create_duration = "15s"
}

resource "helm_release" "karpenter" {
  depends_on = [time_sleep.wait_for_karpenter_crds]

  namespace  = "kube-system"
  name       = "karpenter"
  repository = "oci://public.ecr.aws/karpenter"

  repository_username = data.aws_ecrpublic_authorization_token.token.user_name
  repository_password = data.aws_ecrpublic_authorization_token.token.password

  chart   = "karpenter"
  version = var.karpenter_version
  wait    = false

  values = [
    <<-EOT
    nodeSelector:
      karpenter.sh/controller: 'true'
    dnsPolicy: Default
    settings:
      clusterName: ${var.cluster_name}
      clusterEndpoint: ${var.cluster_endpoint}
      interruptionQueue: ${var.karpenter_queue_name}
    webhook:
      enabled: false
    EOT
  ]
}

resource "helm_release" "karpenter_resources" {
  depends_on = [helm_release.karpenter]

  name       = "karpenter-resources"
  chart      = "${path.module}/karpenter-resources"
  namespace  = "kube-system"
  wait       = false

  set {
    name  = "fullName"
    value = local.full_name
  }

  set {
    name  = "karpenterRole"
    value = var.karpenter_role_name
  }

  set {
    name  = "cpuLimit"
    value = var.nodepool_cpu_limit
  }

  set {
    name  = "memoryLimit"
    value = var.nodepool_memory_limit
  }
}
