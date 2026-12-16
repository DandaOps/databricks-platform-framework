output "rest_vpc_endpoint_id" {
  value = aws_vpc_endpoint.this["rest"].id
}
output "relay_vpc_endpoint_id" {
  value = aws_vpc_endpoint.this["relay"].id
}
output "security_group_id" {
  value = aws_security_group.endpoints.id
}
