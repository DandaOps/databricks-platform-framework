# Inbound PrivateLink through the account-level (custom) URL: interface endpoint to the regional
# Databricks "General Access (including REST API)" endpoint service, registered with the account in
# 3-registration (databricks_endpoint). Users reach it from this VPC or connected networks on 443.
resource "aws_security_group" "this" {
  name        = "${var.name}-databricks-general-access" # AWS: a name must not start with "sg-"
  description = "Databricks General Access endpoint"
  vpc_id      = var.vpc_id
  tags        = var.tags
}

resource "aws_vpc_security_group_ingress_rule" "https" {
  for_each          = toset(var.allowed_cidrs)
  security_group_id = aws_security_group.this.id
  cidr_ipv4         = each.value
  ip_protocol       = "tcp"
  from_port         = 443
  to_port           = 443
}

resource "aws_vpc_endpoint" "this" {
  vpc_id              = var.vpc_id
  service_name        = var.service_name
  vpc_endpoint_type   = "Interface"
  subnet_ids          = var.subnet_ids
  security_group_ids  = [aws_security_group.this.id]
  private_dns_enabled = false # the account-level URL gets its own private hosted zone below
  tags                = merge(var.tags, { Name = "vpce-${var.name}-databricks-general-access" })
}

# The account-level URL resolves to this endpoint inside the VPC. A failover environment in another
# region keeps its own endpoint and zone; after a full region outage, point clients' DNS at the surviving
# endpoint (or use Route 53 health checks in your central DNS).
resource "aws_route53_zone" "account" {
  count   = var.account_host == null ? 0 : 1
  name    = var.account_host
  comment = "Databricks account-level URL through General Access PrivateLink (${var.name})"
  tags    = var.tags
  vpc {
    vpc_id = var.vpc_id
  }
}

resource "aws_route53_record" "account" {
  count   = var.account_host == null ? 0 : 1
  zone_id = aws_route53_zone.account[0].zone_id
  name    = var.account_host
  type    = "A"
  alias {
    name                   = aws_vpc_endpoint.this.dns_entry[0].dns_name
    zone_id                = aws_vpc_endpoint.this.dns_entry[0].hosted_zone_id
    evaluate_target_health = true
  }
}
