resource "aws_eks_access_entry" "admin" {
  for_each = toset(var.admin_role_arns)

  cluster_name      = var.cluster_name
  principal_arn     = each.key
  kubernetes_groups = ["${local.full_name}-admin"]
  type              = "STANDARD"
}

resource "aws_eks_access_policy_association" "admin" {
  for_each = aws_eks_access_entry.admin

  cluster_name  = var.cluster_name
  principal_arn = each.value.principal_arn
  policy_arn    = "arn:aws:eks::aws:cluster-access-policy/AmazonEKSClusterAdminPolicy"

  access_scope {
    type = "cluster"
  }
}

resource "aws_eks_access_entry" "readonly" {
  for_each = toset(var.readonly_role_arns)

  cluster_name      = var.cluster_name
  principal_arn     = each.key
  kubernetes_groups = ["${local.full_name}-readonly"]
  type              = "STANDARD"
}

resource "aws_eks_access_policy_association" "readonly" {
  for_each = aws_eks_access_entry.readonly

  cluster_name  = var.cluster_name
  principal_arn = each.value.principal_arn
  policy_arn    = "arn:aws:eks::aws:cluster-access-policy/AmazonEKSViewPolicy"

  access_scope {
    type       = "namespace"
    namespaces = var.readonly_only_namespaces
  }
}
