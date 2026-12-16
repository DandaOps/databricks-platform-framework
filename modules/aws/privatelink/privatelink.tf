# Back-end PrivateLink (classic compute plane → control plane): workspace REST API + SCC relay.
# Registered with Databricks in 3-registration (databricks_mws_vpc_endpoint, account API).
locals {
  # Ports from the workspace security group to the endpoints (docs: customer-managed-vpc).
  ports = {
    https    = [443, 443]
    fips     = [2443, 2443]
    relay    = [6666, 6666]
    internal = [8443, 8451]
  }
}

resource "aws_security_group" "endpoints" {
  name        = "${var.name}-databricks-privatelink" # AWS: a name must not start with "sg-"
  description = "Databricks PrivateLink endpoints"
  vpc_id      = var.vpc_id
  tags        = var.tags
}

# Inbound from the workspace security group; outbound rules are not required on this group.
resource "aws_vpc_security_group_ingress_rule" "from_workspace" {
  for_each                     = local.ports
  security_group_id            = aws_security_group.endpoints.id
  referenced_security_group_id = var.workspace_security_group_id
  ip_protocol                  = "tcp"
  from_port                    = each.value[0]
  to_port                      = each.value[1]
}

resource "aws_vpc_security_group_egress_rule" "to_endpoints" {
  for_each                     = local.ports
  security_group_id            = var.workspace_security_group_id
  referenced_security_group_id = aws_security_group.endpoints.id
  ip_protocol                  = "tcp"
  from_port                    = each.value[0]
  to_port                      = each.value[1]
}

resource "aws_vpc_endpoint" "this" {
  for_each            = { rest = var.service_names.rest, relay = var.service_names.relay }
  vpc_id              = var.vpc_id
  service_name        = each.value
  vpc_endpoint_type   = "Interface"
  subnet_ids          = var.subnet_ids
  security_group_ids  = [aws_security_group.endpoints.id]
  private_dns_enabled = true
  tags                = merge(var.tags, { Name = "vpce-${var.name}-databricks-${each.key}" })
}
