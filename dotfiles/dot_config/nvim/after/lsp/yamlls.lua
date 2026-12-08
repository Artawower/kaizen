-- YAML with schemas for GitHub workflows, kustomize and Kubernetes manifests.
return {
  settings = {
    yaml = {
      schemas = {
        ["https://json.schemastore.org/github-workflow"] = ".github/workflows/*",
        ["https://json.schemastore.org/kustomization"] = "kustomization.{yml,yaml}",
        ["https://raw.githubusercontent.com/kubernetes/kubernetes/master/api/openapi-spec/swagger.json"] =
        "*.k8s.{yml,yaml}",
      },
    },
  },
}
