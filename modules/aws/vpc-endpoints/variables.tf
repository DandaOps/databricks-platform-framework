variable "name" {
  type = string
}
variable "region" {
  type = string
}
variable "vpc_id" {
  type = string
}
variable "subnet_ids" {
  type = list(string)
}
variable "route_table_ids" {
  type = list(string)
}
variable "security_group_id" {
  type = string
}
variable "interface_services" {
  type    = list(string)
  default = ["sts", "kinesis-streams"]
}
variable "tags" {
  type    = map(string)
  default = {}
}
