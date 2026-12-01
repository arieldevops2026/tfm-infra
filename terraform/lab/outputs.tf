output "availability_zone" {
  description = "Zona donde se crearon las instancias"
  value       = local.az
}

output "k3s_instance_id" {
  value = aws_instance.k3s.id
}

output "k3s_private_ip" {
  description = "IP privada del clúster: el generador de carga envía las peticiones aquí"
  value       = aws_instance.k3s.private_ip
}

output "loadgen_instance_id" {
  value = aws_instance.loadgen.id
}

output "ssm_shell_k3s" {
  description = "Abrir una terminal en la instancia del clúster"
  value       = "aws ssm start-session --profile ${var.aws_profile} --region ${var.region} --target ${aws_instance.k3s.id}"
}

output "ssm_shell_loadgen" {
  description = "Abrir una terminal en el generador de carga"
  value       = "aws ssm start-session --profile ${var.aws_profile} --region ${var.region} --target ${aws_instance.loadgen.id}"
}

output "ssm_tunnel_traefik" {
  description = "Túnel a Traefik: Grafana queda en http://localhost:8080/grafana"
  value       = "aws ssm start-session --profile ${var.aws_profile} --region ${var.region} --target ${aws_instance.k3s.id} --document-name AWS-StartPortForwardingSession --parameters portNumber=80,localPortNumber=8080"
}
