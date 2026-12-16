output "vpc_id" {
  value = aws_vpc.this.id
}
output "private_subnet_ids" {
  value = aws_subnet.private[*].id
}
output "private_route_table_id" {
  value = aws_route_table.private.id
}
output "security_group_id" {
  value = aws_security_group.databricks.id
}
output "endpoint_subnet_ids" {
  value = aws_subnet.endpoints[*].id
}
