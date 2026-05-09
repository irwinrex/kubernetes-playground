output "release_name" {
  value = helm_release.this.name
}

output "release_namespace" {
  value = helm_release.this.namespace
}

output "release_version" {
  value = helm_release.this.version
}
