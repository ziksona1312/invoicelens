output "url" {
  description = "SQLAlchemy URL the app uses, with the network alias as host."
  value       = "postgresql+psycopg://${var.user}:${var.password}@postgres:5432/${var.db_name}"
  sensitive   = true
}
